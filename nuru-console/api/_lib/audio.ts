// Audio asset service (spec §4.2, §4.3, §10). Lesson audio is generated ONLY here, in background jobs driven by the
// factory endpoint, never by signup or lesson playback. Steps: manifest -> batch jobs -> validate -> object storage ->
// metadata -> atomic publish -> delivery by signed URL.
//
// Provider adapters keep ElevenLabs and Vercel Blob replaceable: swap `tts`, `stt` or `storage` without touching jobs.
import crypto from 'node:crypto';
import { put, issueSignedToken, presignUrl } from '@vercel/blob';
import { lang, VOICE_SLOTS } from './catalog.js';
import { normalise } from './curriculum.js';
import { HttpError, sql } from './server.js';

const EL = 'https://api.elevenlabs.io';
export const FORMAT = 'mp3_44100_128';
const KBPS = 128;
const MAX_ATTEMPTS = 5;
const SETTINGS = { stability: 0.6, similarity_boost: 0.8, style: 0, speed: 0.9 }; // a little slower for learners

const elKey = () => {
  const k = process.env.ELEVENLABS_API_KEY;
  if (!k) throw new HttpError(503, 'provider_unavailable', 'ElevenLabs is not connected.');
  return k;
};

// ---- provider adapters -----------------------------------------------------------------------------
export const tts = {
  async synth(text: string, providerVoice: string, model: string, languageCode: string): Promise<Buffer> {
    const r = await fetch(`${EL}/v1/text-to-speech/${encodeURIComponent(providerVoice)}?output_format=${FORMAT}`, {
      method: 'POST', headers: { 'xi-api-key': elKey(), 'content-type': 'application/json', accept: 'audio/mpeg' },
      // Eleven v3 rejects language_code for some languages it speaks (e.g. Yoruba), so v3 detects the language itself.
      body: JSON.stringify({ text, model_id: model, ...(model === 'eleven_v3' ? {} : { language_code: languageCode }), voice_settings: SETTINGS }),
      signal: AbortSignal.timeout(45_000),
    });
    if (!r.ok) {
      const body = (await r.text().catch(() => '')).slice(0, 300);
      const e = new Error(`tts ${r.status}: ${body.replace(/[A-Za-z0-9_-]{32,}/g, '…')}`) as Error & { status?: number; quota?: boolean };
      e.status = r.status;
      e.quota = /quota_exceeded|insufficient|credits/i.test(body);
      throw e;
    }
    return Buffer.from(await r.arrayBuffer());
  },
  /** Adds a public library voice to our workspace so the API can use it (official shared-voices endpoints). */
  async addLibraryVoice(voiceId: string, name: string): Promise<{ ok: boolean; status: number; detail?: string }> {
    const s = await fetch(`${EL}/v1/shared-voices?page_size=100&search=${encodeURIComponent(name)}`, { headers: { 'xi-api-key': elKey() }, signal: AbortSignal.timeout(20_000) });
    if (!s.ok) return { ok: false, status: s.status, detail: 'search failed' };
    const hit = (((await s.json()) as any).voices || []).find((v: any) => v.voice_id === voiceId);
    if (!hit) return { ok: false, status: 404, detail: 'not found in the shared library' };
    const r = await fetch(`${EL}/v1/voices/add/${encodeURIComponent(hit.public_owner_id)}/${encodeURIComponent(voiceId)}`, {
      method: 'POST', headers: { 'xi-api-key': elKey(), 'content-type': 'application/json' }, body: JSON.stringify({ new_name: `Nuru ${name}` }), signal: AbortSignal.timeout(20_000),
    });
    return { ok: r.ok, status: r.status, detail: r.ok ? 'added' : (await r.text().catch(() => '')).slice(0, 200) };
  },
  /** Plan, character credits and voice slots for the server's ElevenLabs account. */
  async account() {
    const r = await fetch(`${EL}/v1/user/subscription`, { headers: { 'xi-api-key': elKey() }, signal: AbortSignal.timeout(15_000) });
    if (!r.ok) throw new Error(`subscription ${r.status}`);
    const j = (await r.json()) as any;
    return { tier: j.tier, characters_used: j.character_count, characters_limit: j.character_limit, characters_left: j.character_limit - j.character_count,
             resets_at: j.next_character_count_reset_unix ? new Date(j.next_character_count_reset_unix * 1000).toISOString() : null,
             voice_slots_used: j.voice_slots_used ?? j.voice_count, voice_slots_limit: j.voice_limit, can_extend: !!j.can_extend_character_limit };
  },
  /** Public library voices for one language and gender, most used first. */
  async searchLibrary(languageCode: string, gender: 'female' | 'male') {
    const r = await fetch(`${EL}/v1/shared-voices?page_size=30&language=${encodeURIComponent(languageCode)}&gender=${gender}&sort=usage_character_count_1y`, { headers: { 'xi-api-key': elKey() }, signal: AbortSignal.timeout(20_000) });
    if (!r.ok) return [];
    return (((await r.json()) as any).voices || []).map((v: any) => ({ id: v.voice_id, owner: v.public_owner_id, name: String(v.name || '').split(/[-–|]/)[0].trim().slice(0, 30), accent: v.accent, language: v.language, usage: v.usage_character_count_1y || 0 }));
  },
  async addShared(owner: string, voiceId: string, name: string) {
    const r = await fetch(`${EL}/v1/voices/add/${encodeURIComponent(owner)}/${encodeURIComponent(voiceId)}`, {
      method: 'POST', headers: { 'xi-api-key': elKey(), 'content-type': 'application/json' }, body: JSON.stringify({ new_name: `Nuru ${name}` }), signal: AbortSignal.timeout(20_000),
    });
    return { ok: r.ok, status: r.status, id: r.ok ? (((await r.json()) as any).voice_id as string) || voiceId : null };
  },
  async voiceExists(providerVoice: string): Promise<{ ok: boolean; status: number }> {
    const r = await fetch(`${EL}/v1/voices/${encodeURIComponent(providerVoice)}`, { headers: { 'xi-api-key': elKey() }, signal: AbortSignal.timeout(15_000) });
    return { ok: r.ok, status: r.status };
  },
};
export const stt = {
  async transcribe(audio: Buffer, languageCode: string): Promise<string> {
    const f = new FormData();
    f.append('file', new Blob([new Uint8Array(audio)], { type: 'audio/mpeg' }), 'a.mp3');
    f.append('model_id', process.env.ELEVENLABS_STT_MODEL || 'scribe_v3');
    f.append('language_code', languageCode);
    const r = await fetch(`${EL}/v1/speech-to-text`, { method: 'POST', headers: { 'xi-api-key': elKey() }, body: f, signal: AbortSignal.timeout(60_000) });
    if (!r.ok) throw new Error(`stt ${r.status}`);
    return String(((await r.json()) as any).text || '');
  },
};
export const storage = {
  async put(key: string, data: Buffer) {
    await put(key, data, { access: 'private', contentType: 'audio/mpeg', allowOverwrite: true, addRandomSuffix: false, cacheControlMaxAge: 31536000 });
  },
  /** Short-lived signed URLs for private files (spec §4.2 step 5). One delegation per request, many URLs. */
  async signer(ttlMs = 3600_000) {
    const validUntil = Date.now() + ttlMs;
    const tok = await issueSignedToken({ pathname: '*', operations: ['get'], validUntil });
    return async (key: string) => (await presignUrl(tok, { operation: 'get', pathname: key, validUntil, access: 'private' })).presignedUrl;
  },
};

// ---- validation (spec §4.2 step 4) -----------------------------------------------------------------
const stripMarks = (s: string) => normalise(s).normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().replace(/[^\p{L}\p{N} ]/gu, '').trim();
export function similarity(a: string, b: string): number {
  const x = stripMarks(a), y = stripMarks(b);
  if (!x && !y) return 1;
  const d: number[] = Array.from({ length: y.length + 1 }, (_, i) => i);
  for (let i = 1; i <= x.length; i++) {
    let prev = d[0]; d[0] = i;
    for (let j = 1; j <= y.length; j++) { const t = d[j]; d[j] = Math.min(d[j] + 1, d[j - 1] + 1, prev + (x[i - 1] === y[j - 1] ? 0 : 1)); prev = t; }
  }
  return 1 - d[y.length] / Math.max(x.length, y.length);
}
export function looksLikeMp3(b: Buffer) {
  return b.length > 512 && (b.subarray(0, 3).toString() === 'ID3' || (b[0] === 0xff && (b[1] & 0xe0) === 0xe0));
}
export function validate(text: string, audio: Buffer, transcript: string | null) {
  const duration_ms = Math.round((audio.length * 8) / KBPS);
  const chars = normalise(text).length;
  const minMs = 250, maxMs = Math.round((chars / 4.5 + 2.5) * 1000 / SETTINGS.speed);
  const checks = {
    format: looksLikeMp3(audio),
    duration_in_range: duration_ms >= minMs && duration_ms <= maxMs,
    transcript_similarity: transcript === null ? null : Number(similarity(text, transcript).toFixed(3)),
  };
  // Short single words are often misheard by STT without context, so they get a lower bar.
  const bar = chars <= 8 ? 0.5 : 0.7;
  const flags: string[] = [];
  if (!checks.format) flags.push('not_mp3');
  if (!checks.duration_in_range) flags.push(duration_ms < minMs ? 'too_short_or_silent' : 'too_long_extra_speech');
  if (checks.transcript_similarity !== null && checks.transcript_similarity < bar) flags.push('round_trip_mismatch');
  if (transcript !== null && !transcript.trim()) flags.push('no_speech_detected');
  return { duration_ms, checks, flags, bar, transcript, note: 'Clipping and tone accuracy need human listening; sampled native review is required.' };
}

// ---- manifest + estimate (spec §4.2 step 2, §4.3) ----------------------------------------------------
export const assetId = (contentHash: string, voice: string, model: string) => crypto.createHash('sha256').update(`${contentHash}|${voice}|${model}|${FORMAT}|${JSON.stringify(SETTINGS)}`).digest('hex').slice(0, 40);
export const storageKey = (language: string, model: string, voice: string, contentHash: string) => `lessons/${language}/${model}/${voice}/${contentHash}.mp3`;

/** Checks each mapped voice with the provider before anything is queued. Unavailable voices are excluded, not faked. */
export async function checkVoices(language: string) {
  const out: any[] = [];
  const vs = (await sql`select id, display_name, provider_voice_id from voices where language_id = ${language} order by id`) as any[];
  for (const v of vs) {
    const r = await tts.voiceExists(v.provider_voice_id).catch(() => ({ ok: false, status: 0 }));
    const status = r.ok ? 'candidate' : 'unavailable';
    await sql`update voices set status = case when status in ('approved','disabled') and ${r.ok} then status else ${status} end where id = ${v.id} and language_id = ${language}`;
    out.push({ slot: v.id, name: v.display_name, provider_status: r.status, usable: r.ok });
  }
  return out;
}

export async function buildManifest(language: string, courseIds: string[], dryRun: boolean) {
  const l = lang(language);
  if (!l) throw new HttpError(400, 'bad_language', 'Unknown language.');
  if (!l.tts || !l.ttsModel) throw new HttpError(409, 'no_tts', `${l.name} has no approved speech model. Lessons stay text only.`);
  const model = l.ttsModel;
  const voices = (await sql`select id, provider_voice_id from voices where language_id = ${language} and status in ('candidate','approved') order by id`) as any[];
  if (!voices.length) throw new HttpError(409, 'no_voices', 'No usable voices for this language. Run check_voices first.');
  const segs = (await sql`select s.content_hash, s.source_text from lesson_segments s join lessons le on le.id = s.lesson_id join units u on u.id = le.unit_id
                          where u.course_id = any(${courseIds}) and s.spoken`) as any[];
  const unique = new Map<string, string>();
  for (const s of segs) unique.set(s.content_hash, s.source_text);
  const chars = [...unique.values()].reduce((n, t) => n + t.length, 0);
  const existing = (await sql`select count(*)::int as n from audio_assets where language_id = ${language} and provider_model = ${model}
                              and status in ('generated','flagged','approved') and content_hash = any(${[...unique.keys()]}) and voice_id = any(${voices.map((v) => v.id)})`) as any[];
  const estimate = {
    segments: segs.length, unique_texts: unique.size, voices: voices.map((v) => v.id), items: segs.length * voices.length,
    unique_items: unique.size * voices.length, already_generated: existing[0].n, to_generate: unique.size * voices.length - existing[0].n,
    tts_characters: chars * voices.length, stt_check_seconds_estimate: Math.round(unique.size * voices.length * 1.5),
    credits_note: 'ElevenLabs bills TTS by character on your plan (check the plan rate for the model). Validation also uses Scribe transcription minutes.',
    model,
  };
  if (dryRun) return { manifest: null, estimate };
  const id = `${courseIds.join('+')}@${model}:${new Date().toISOString().slice(0, 10)}`;
  await sql`insert into audio_manifests (id, scope, items, unique_items, characters, cost_estimate) values (${id}, ${JSON.stringify({ language, courseIds, voices: estimate.voices, model })},
            ${estimate.items}, ${estimate.unique_items}, ${estimate.tts_characters}, ${JSON.stringify(estimate)}) on conflict (id) do update set cost_estimate = excluded.cost_estimate`;
  let queued = 0;
  for (const [hash, text] of unique) {
    for (const v of voices) {
      const aid = assetId(hash, v.id, model);
      await sql`insert into audio_assets (id, content_hash, voice_id, language_id, provider, provider_model, settings, storage_key, format, status, provenance)
        values (${aid}, ${hash}, ${v.id}, ${language}, 'elevenlabs', ${model}, ${JSON.stringify(SETTINGS)}, ${storageKey(language, model, v.id, hash)}, ${FORMAT}, 'pending',
                ${JSON.stringify({ provider_voice_id: v.provider_voice_id, text })}) on conflict (content_hash, voice_id, provider_model) do nothing`;
      const r = (await sql`insert into audio_generation_jobs (manifest_id, asset_id, cost_estimate) select ${id}, ${aid}, ${text.length}
        where exists (select 1 from audio_assets where id = ${aid} and status in ('pending','failed')) on conflict (manifest_id, asset_id) do nothing returning id`) as any[];
      queued += r.length;
    }
  }
  return { manifest: id, estimate, queued };
}

// ---- batch worker (spec §4.2 step 3, §10: bounded concurrency, backoff, dead-letter) ------------------
export async function work(maxJobs: number, deadlineMs: number, concurrency = 3) {
  const t0 = Date.now();
  const claimed = (await sql`update audio_generation_jobs set status = 'running', attempts = attempts + 1, updated_at = now()
     where id in (select id from audio_generation_jobs where status in ('queued','failed') and next_attempt_at <= now() order by id limit ${maxJobs} for update skip locked)
     returning id, asset_id, attempts`) as any[];
  const results = { claimed: claimed.length, generated: 0, flagged: 0, failed: 0, dead: 0, skipped: 0 };
  let i = 0;
  const run = async () => {
    while (i < claimed.length) {
      const j = claimed[i++];
      if (Date.now() - t0 > deadlineMs) { await sql`update audio_generation_jobs set status = 'queued', attempts = attempts - 1 where id = ${j.id}`; continue; }
      try {
        const r = await generateOne(j.asset_id);
        if (r === 'skipped') results.skipped++; else if (r === 'flagged') results.flagged++; else results.generated++;
        await sql`update audio_generation_jobs set status = 'done', error = null, updated_at = now() where id = ${j.id}`;
      } catch (e) {
        const msg = String((e as Error).message || e).slice(0, 400);
        const status = (e as any).status;
        if ((e as any).quota) {
          await sql`update audio_generation_jobs set status = 'queued', attempts = attempts - 1 where id = ${j.id}`;
          await setState('paused', true); await setState('pause_reason', 'ElevenLabs character credits are used up. Upgrade or wait for the monthly reset, then resume.');
          i = claimed.length; results.failed++; continue;
        }
        const permanent = status === 404 || status === 422;
        const dead = permanent || j.attempts >= MAX_ATTEMPTS;
        const backoffS = Math.min(3600, 30 * 2 ** (j.attempts - 1)) + (status === 429 ? 60 : 0);
        await sql`update audio_generation_jobs set status = ${dead ? 'dead' : 'failed'}, error = ${msg}, next_attempt_at = now() + make_interval(secs => ${backoffS}), updated_at = now() where id = ${j.id}`;
        await sql`update audio_assets set status = 'failed', updated_at = now() where id = ${j.asset_id} and status <> 'approved'`;
        if (dead) results.dead++; else results.failed++;
      }
    }
  };
  await Promise.all(Array.from({ length: Math.min(concurrency, claimed.length) }, run));
  return { ...results, ms: Date.now() - t0 };
}

/** Idempotent: an asset that already has a stored, validated file is never generated (or charged) twice. */
async function generateOne(id: string): Promise<'generated' | 'flagged' | 'skipped'> {
  const [a] = (await sql`select a.*, l.language_code from audio_assets a join languages l on l.id = a.language_id where a.id = ${id}`) as any[];
  if (!a) throw new Error('asset missing');
  if (['generated', 'flagged', 'approved'].includes(a.status) && a.checksum) return 'skipped';
  await sql`update audio_assets set status = 'generating', updated_at = now() where id = ${id}`;
  const text = a.provenance.text as string;
  const audio = await tts.synth(text, a.provenance.provider_voice_id, a.provider_model, a.language_code);
  // Round-trip transcription on a deterministic sample (default 1 in 4) keeps validation honest without
  // spending transcription minutes on every file. Flagged and sampled files get human listening priority.
  const sample = Number(process.env.STT_SAMPLE ?? 0.25);
  const checkIt = parseInt(String(a.content_hash).slice(0, 4), 16) / 0xffff < sample;
  const transcript = checkIt ? await stt.transcribe(audio, a.language_code).catch(() => null) : null;
  const v = validate(text, audio, transcript);
  if (!v.checks.format) throw new Error('provider returned something that is not mp3');
  await storage.put(a.storage_key, audio);
  const checksum = crypto.createHash('sha256').update(audio).digest('hex');
  const status = v.flags.length ? 'flagged' : 'generated';
  await sql`update audio_assets set status = ${status}, duration_ms = ${v.duration_ms}, bytes = ${audio.length}, checksum = ${checksum},
            validation = ${JSON.stringify(v)}, provenance = ${JSON.stringify({ ...a.provenance, generated_at: new Date().toISOString(), provider: 'elevenlabs', model: a.provider_model, format: FORMAT })},
            updated_at = now() where id = ${id}`;
  return status;
}

// ---- publish (spec §4.2 step 7) ----------------------------------------------------------------------
/** A lesson's audio is ready only when every spoken segment has an APPROVED asset for every approved voice of the
 *  language. `complete` reports the weaker state (generated and validated, waiting for review). */
export async function audioStatus(lessonIds: string[]) {
  const rows = (await sql`
    with v as (select l.id as language_id, vo.id as voice_id, vo.status as voice_status from languages l join voices vo on vo.language_id = l.id where vo.status in ('candidate','approved')),
    need as (select le.id as lesson_id, s.content_hash, v.voice_id, v.voice_status, c.language_id
             from lessons le join units u on u.id = le.unit_id join courses c on c.id = u.course_id
             join lesson_segments s on s.lesson_id = le.id and s.spoken
             join v on v.language_id = c.language_id
             where le.id = any(${lessonIds}))
    select n.lesson_id,
      count(*)::int as required,
      count(a.id) filter (where a.status in ('generated','flagged','approved'))::int as generated,
      count(a.id) filter (where a.status = 'flagged')::int as flagged,
      count(a.id) filter (where a.status = 'approved' and n.voice_status = 'approved')::int as approved,
      count(*) filter (where n.voice_status = 'approved')::int as required_approved_voices
    from need n join languages l on l.id = n.language_id
    left join audio_assets a on a.content_hash = n.content_hash and a.voice_id = n.voice_id and a.provider_model = l.tts_model
    group by n.lesson_id`) as any[];
  return rows.map((r) => ({ ...r, complete: r.generated === r.required, ready: r.required_approved_voices > 0 && r.approved === r.required_approved_voices }));
}

export async function publishAudio(lessonIds: string[]) {
  const st = await audioStatus(lessonIds);
  for (const s of st) await sql`update lessons set audio_ready = ${s.ready} where id = ${s.lesson_id}`;
  return st;
}

/** Delivery manifest for one lesson and the learner's chosen voice (spec §4.2 step 8). Never generates. */
export async function lessonAudio(lessonId: string, language: string, slot: string) {
  const l = lang(language);
  if (!l?.tts || !l.ttsModel) return { voice: null, fallback: false, items: [] as any[], note: 'Text only: no approved speech model for this language yet.' };
  const chosen = await slotFor(language, slot);
  const segs = (await sql`select s.id, s.content_hash from lesson_segments s where s.lesson_id = ${lessonId} and s.spoken order by s.order_index`) as any[];
  if (!chosen || !segs.length) return { voice: null, fallback: false, items: [] as any[] };
  const assets = (await sql`select content_hash, storage_key, duration_ms, status from audio_assets
    where voice_id = ${chosen.slot} and provider_model = ${l.ttsModel} and content_hash = any(${segs.map((s) => s.content_hash)}) and status in ('generated','flagged','approved')`) as any[];
  const by = new Map(assets.map((a) => [a.content_hash, a]));
  const sign = assets.length ? await storage.signer() : null;
  const items = [];
  for (const s of segs) {
    const a = by.get(s.content_hash);
    items.push({ segment_id: s.id, url: a && sign ? await sign(a.storage_key) : null, duration_ms: a?.duration_ms ?? null, reviewed: a?.status === 'approved' });
  }
  return { voice: chosen.slot, requested: slot, fallback: chosen.slot !== slot, items, expires_in_s: 3600 };
}

// ---- factory switches ---------------------------------------------------------------------------------
export async function getState<T = unknown>(key: string): Promise<T> {
  const [r] = (await sql`select value from factory_state where key = ${key}`) as any[];
  return r?.value as T;
}
export async function setState(key: string, value: unknown) {
  await sql`insert into factory_state (key, value, updated_at) values (${key}, ${JSON.stringify(value)}, now()) on conflict (key) do update set value = excluded.value, updated_at = now()`;
}

// ---- voices per language (spec §4.1) --------------------------------------------------------------------
/** Same-gender primary when a slot is missing or not approved; learners never wait for new audio. */
export async function slotFor(language: string, slot: string): Promise<{ slot: string } | undefined> {
  const vs = (await sql`select id, gender_presentation as gender from voices where language_id = ${language} and status in ('approved','candidate') order by id`) as any[];
  const exact = vs.find((v) => v.id === slot);
  if (exact) return { slot: exact.id };
  const g = slot.includes('female') ? 'female' : 'male';
  const same = vs.find((v) => v.gender === g) || vs[0];
  return same ? { slot: same.id } : undefined;
}

// Default multilingual voices that every ElevenLabs account has (no voice slot needed). Used only where the
// library has no native voice for a slot; they are marked native_speaker = false.
const DEFAULT_VOICES = {
  female: [['EXAVITQu4vr4xnSDxMaL', 'Sarah'], ['FGY2WhTYpPnrIDTdsKH5', 'Laura'], ['Xb7hH8MSUJpSbSDYk0k2', 'Alice'], ['XrExE9yKIg1WjnnlVkGX', 'Matilda']],
  male: [['JBFqnCBsd6RMkjVDRZzb', 'George'], ['nPczCjzI2devNBz1zQrb', 'Brian'], ['onwK4e9ZLuTAKqWW03F9', 'Daniel'], ['CwhRBWXzGAHq8TQ4Fs17', 'Roger']],
} as const;

/** Fills the five slots for a language: keeps existing voices, then native library voices (within the
 *  account's voice-slot limit), then default multilingual voices. Every new mapping starts as a candidate. */
export async function discoverVoices(language: string, maxLibrary = 2) {
  const l = lang(language);
  if (!l?.tts || !l.el) throw new HttpError(409, 'no_tts', 'This language has no speech model.');
  const have = (await sql`select id, provider_voice_id from voices where language_id = ${language} and status <> 'disabled'`) as any[];
  const used = new Set(have.map((h) => h.provider_voice_id));
  const acct = await tts.account().catch(() => null);
  let slotsLeft = acct ? Math.max(0, (acct.voice_slots_limit ?? 0) - (acct.voice_slots_used ?? 0)) : 0;
  let libraryBudget = maxLibrary; // voice slots are shared by every language, so each gets a fair share
  const out: any[] = [];
  for (const slot of VOICE_SLOTS) {
    if (have.some((h) => h.id === slot)) { out.push({ slot, kept: true }); continue; }
    const gender = slot.includes('female') ? 'female' : 'male';
    let pick: { id: string; name: string; native: boolean; how: string } | null = null;
    if (slotsLeft > 0 && libraryBudget > 0) {
      for (const c of await tts.searchLibrary(l.el, gender)) {
        if (used.has(c.id)) continue;
        const added = await tts.addShared(c.owner, c.id, c.name);
        if (added.ok && added.id) { pick = { id: added.id, name: c.name || 'Voice', native: true, how: 'library' }; slotsLeft--; libraryBudget--; break; }
      }
    }
    if (!pick) {
      const d = DEFAULT_VOICES[gender].find(([id]) => !used.has(id));
      if (d) pick = { id: d[0], name: d[1], native: language === 'eng', how: 'default-multilingual' };
    }
    if (!pick) { out.push({ slot, filled: false }); continue; }
    used.add(pick.id);
    await sql`insert into voices (id, display_name, gender_presentation, provider, provider_voice_id, supported_languages, language_id, native_speaker, status)
              values (${slot}, ${pick.name}, ${gender}, 'elevenlabs', ${pick.id}, ${[language]}, ${language}, ${pick.native}, 'candidate')
              on conflict (id, language_id) do update set display_name = excluded.display_name, provider_voice_id = excluded.provider_voice_id, native_speaker = excluded.native_speaker, status = 'candidate'`;
    out.push({ slot, filled: true, ...pick });
  }
  return { language, voices: out, voice_slots_left: slotsLeft };
}

// ---- owner approval -------------------------------------------------------------------------------------
/** Owner-delegated approval: voices, generated assets and lessons of a course, then atomic publish. The
 *  reviewer field records that this was owner approval, not native-speaker review. */
export async function approveCourse(courseId: string, reviewer: string) {
  const [c] = (await sql`select language_id from courses where id = ${courseId}`) as any[];
  if (!c) throw new HttpError(404, 'not_found', 'Unknown course.');
  const language = c.language_id;
  const note = JSON.stringify({ review: { by: reviewer, at: new Date().toISOString(), kind: 'owner_approval' } });
  await sql`update voices set status = 'approved' where language_id = ${language} and status = 'candidate'`;
  await sql`update languages set approved_voice_ids = (select coalesce(array_agg(id order by id), '{}') from voices where language_id = ${language} and status = 'approved'), last_tested_at = now() where id = ${language}`;
  const hashes = ((await sql`select distinct s.content_hash from lesson_segments s join lessons le on le.id = s.lesson_id join units u on u.id = le.unit_id where u.course_id = ${courseId}`) as any[]).map((r) => r.content_hash);
  const assets = (await sql`update audio_assets set status = 'approved', validation = validation || ${note}::jsonb, updated_at = now()
                            where language_id = ${language} and content_hash = any(${hashes}) and status in ('generated','flagged') returning id`) as any[];
  const lessons = ((await sql`select le.id, le.content_json->>'status' as st from lessons le join units u on u.id = le.unit_id where u.course_id = ${courseId}`) as any[]);
  const authored = lessons.filter((x) => x.st !== 'awaiting_authoring').map((x) => x.id);
  const st = await publishAudio(authored);
  const speech = !!lang(language)?.tts;
  const ok = authored.filter((id) => !speech || st.find((x) => x.lesson_id === id)?.ready !== false);
  await sql`update lessons set publish_status = 'published', reviewed_by = ${reviewer}, reviewed_at = now() where id = any(${ok})`;
  const allPublished = ok.length === lessons.length;
  if (allPublished) await sql`update courses set publish_status = 'published' where id = ${courseId}`;
  if (ok.length) await sql`update languages set enabled = true, quality_status = case when quality_status = 'experimental' then 'beta' else quality_status end where id = ${language}`;
  return { course: courseId, assets_approved: assets.length, lessons_published: ok.length, lessons_total: lessons.length, course_published: allPublished, blocked: authored.filter((id) => !ok.includes(id)) };
}
