// The only two providers: ElevenLabs and Awarri Studio. Keys never leave the server.
import crypto from 'node:crypto';
import { LANGS, lang, DEFAULT_VOICE, FALLBACK_VOICE, DELIVERY, type Lang } from './catalog.js';
import { HttpError, bad, seal, sql } from './server.js';

const EL = 'https://api.elevenlabs.io';
const AW = 'https://api.studio.awarri.com';
const EL_MODEL = process.env.ELEVENLABS_MODEL || 'eleven_v4';
const EL_STT = process.env.ELEVENLABS_STT_MODEL || 'scribe_v1';

const needKey = (name: string) => {
  const v = process.env[name];
  if (!v) throw new HttpError(503, 'provider_unavailable', 'This voice engine is not connected yet.');
  return v;
};
const uuid = () => crypto.randomUUID();

async function call(url: string, init: RequestInit, ms = 45_000): Promise<Response> {
  const r = await fetch(url, { ...init, signal: AbortSignal.timeout(ms) });
  if (r.status === 429) throw new HttpError(429, 'provider_busy', 'The voice engine is busy. Try again in a moment.');
  if (r.status === 400 || r.status === 402) {
    const t = await r.text().catch(() => '');
    if (/INSUFFICIENT_CREDITS|credit/i.test(t)) throw new HttpError(503, 'provider_credits', 'This engine has run out of credits for now.');
    throw bad('The engine could not process that request.');
  }
  if (!r.ok) throw new HttpError(502, 'provider_error', 'The voice engine did not answer. Please try again.');
  return r;
}

export type Audio = { audio: Buffer; mime: string; engine: string; experimental: boolean };

// ---- text to speech ------------------------------------------------------------------------------
async function elevenSpeak(l: Lang, text: string, voice: string | undefined, delivery: string): Promise<Audio> {
  const key = needKey('ELEVENLABS_API_KEY');
  const v = voice || DEFAULT_VOICE[l.code] || FALLBACK_VOICE;
  const tag = EL_MODEL.includes('v4') ? DELIVERY[delivery] ?? '' : '';
  const r = await call(`${EL}/v1/text-to-speech/${encodeURIComponent(v)}?output_format=mp3_44100_128`, {
    method: 'POST', headers: { 'xi-api-key': key, 'content-type': 'application/json' },
    body: JSON.stringify({ text: tag + text, model_id: EL_MODEL, language_code: l.el }),
  });
  return { audio: Buffer.from(await r.arrayBuffer()), mime: 'audio/mpeg', engine: 'ElevenLabs v4', experimental: false };
}

async function awarriSpeak(l: Lang, text: string): Promise<Audio> {
  const key = needKey('AWARRI_API_KEY');
  const r = await call(`${AW}/v1/voice/tts/synthesize`, {
    method: 'POST', headers: { 'X-API-Key': key, 'X-Idempotency-Key': uuid(), 'content-type': 'application/json' },
    body: JSON.stringify({ text, language: l.aw }),
  });
  const meta = (await r.json()) as { audioUrl: string; audioFormat?: string };
  const a = await call(meta.audioUrl, { method: 'GET' }, 30_000);
  const fmt = meta.audioFormat || 'wav';
  return { audio: Buffer.from(await a.arrayBuffer()), mime: fmt === 'wav' ? 'audio/wav' : `audio/${fmt}`, engine: 'Awarri', experimental: !!l.experimental };
}

export async function speak(code: string, text: string, voice?: string, delivery = 'natural'): Promise<Audio> {
  const l = lang(code);
  if (!l) throw bad('That language is not available.');
  const order = l.primary === 'awarri' ? ['awarri', 'elevenlabs'] : ['elevenlabs', 'awarri'];
  let last: unknown;
  for (const p of order) {
    try {
      if (p === 'awarri' && l.aw) return await awarriSpeak(l, text);
      if (p === 'elevenlabs' && l.el) return await elevenSpeak(l, text, voice, delivery);
    } catch (e) {
      last = e;
      if (e instanceof HttpError && e.status === 400) throw e;   // our input was bad: do not retry elsewhere
    }
  }
  throw last instanceof Error ? last : new HttpError(503, 'no_engine', 'No voice engine is available for this language yet.');
}

// ---- speech to text ------------------------------------------------------------------------------
export async function transcribe(code: string, audio: Buffer, filename = 'audio'): Promise<{ text: string; engine: string; experimental: boolean }> {
  const l = lang(code);
  if (!l) throw bad('That language is not available.');
  const order = l.primary === 'awarri' ? ['awarri', 'elevenlabs'] : ['elevenlabs', 'awarri'];
  let last: unknown;
  for (const p of order) {
    try {
      if (p === 'awarri' && l.aw) {
        const f = new FormData();
        f.append('audio', new Blob([new Uint8Array(audio)]), filename);
        f.append('language', l.aw);
        const r = await call(`${AW}/v1/voice/stt/transcribe`, { method: 'POST', headers: { 'X-API-Key': needKey('AWARRI_API_KEY'), 'X-Idempotency-Key': uuid() }, body: f }, 90_000);
        return { text: ((await r.json()) as any).text ?? '', engine: 'Awarri', experimental: !!l.experimental };
      }
      if (p === 'elevenlabs' && l.el) {
        const f = new FormData();
        f.append('file', new Blob([new Uint8Array(audio)]), filename);
        f.append('model_id', EL_STT);
        f.append('language_code', l.el);
        const r = await call(`${EL}/v1/speech-to-text`, { method: 'POST', headers: { 'xi-api-key': needKey('ELEVENLABS_API_KEY') }, body: f }, 90_000);
        return { text: ((await r.json()) as any).text ?? '', engine: 'ElevenLabs Scribe', experimental: false };
      }
    } catch (e) { last = e; if (e instanceof HttpError && e.status === 400) throw e; }
  }
  throw last instanceof Error ? last : new HttpError(503, 'no_engine', 'No engine is available for this language yet.');
}

// ---- speech translation (Awarri: Yoruba, Hausa, Igbo, Pidgin, English) ---------------------------
export async function translate(source: string, target: string, audio: Buffer) {
  const s = lang(source), t = lang(target);
  if (!s?.aw || !t?.aw) throw bad('Translation currently covers Yoruba, Hausa, Igbo, Nigerian Pidgin and English.');
  const f = new FormData();
  f.append('audio', new Blob([new Uint8Array(audio)]), 'audio.wav');
  f.append('sourceLanguage', s.aw);
  f.append('targetLanguage', t.aw);
  const r = await call(`${AW}/v1/voice/translation/translate`, { method: 'POST', headers: { 'X-API-Key': needKey('AWARRI_API_KEY'), 'X-Idempotency-Key': uuid() }, body: f }, 120_000);
  const d = (await r.json()) as { sourceTranscript?: string; translatedText?: string; audioUrl?: string };
  let out: Buffer | null = null;
  if (d.audioUrl) out = Buffer.from(await (await call(d.audioUrl, { method: 'GET' }, 30_000)).arrayBuffer());
  return { source: d.sourceTranscript ?? '', translated: d.translatedText ?? '', audio: out, mime: 'audio/wav', experimental: !!(s.experimental || t.experimental) };
}

// ---- voice cloning (ElevenLabs instant clone, works across the 14 languages) ---------------------
export async function cloneVoice(name: string, audio: Buffer): Promise<string> {
  const f = new FormData();
  f.append('name', name);
  f.append('files', new Blob([new Uint8Array(audio)]), 'sample.wav');
  f.append('remove_background_noise', 'true');
  const r = await call(`${EL}/v1/voices/add`, { method: 'POST', headers: { 'xi-api-key': needKey('ELEVENLABS_API_KEY') }, body: f }, 90_000);
  return ((await r.json()) as { voice_id: string }).voice_id;
}
export async function deleteVoice(voiceId: string) {
  await fetch(`${EL}/v1/voices/${encodeURIComponent(voiceId)}`, { method: 'DELETE', headers: { 'xi-api-key': needKey('ELEVENLABS_API_KEY') }, signal: AbortSignal.timeout(20_000) }).catch(() => undefined);
}

// ---- bookkeeping ---------------------------------------------------------------------------------
export async function record(userId: string, tool: string, code: string | null, engine: string, chars: number, ms: number, ok: boolean, source = 'console') {
  await sql`insert into usage (user_id, tool, language, provider, chars, ok, latency_ms, source)
            values (${userId}, ${tool}, ${code}, ${engine}, ${chars}, ${ok}, ${ms}, ${source})`;
}

export async function keepGeneration(userId: string, tool: string, code: string, a: { engine: string; experimental: boolean; mime: string; audio: Buffer | null }, input: string, output?: string) {
  const [g] = (await sql`insert into generations (user_id, tool, language, provider, experimental, mime) values (${userId}, ${tool}, ${code}, ${a.engine}, ${a.experimental}, ${a.mime}) returning id`) as { id: string }[];
  const aad = `g:${g.id}`;
  await sql`update generations set input_enc = ${seal(input, aad)}, output_enc = ${output ? seal(output, aad) : null}, audio_enc = ${a.audio ? seal(a.audio, aad) : null} where id = ${g.id}`;
  // keep the newest 40 per user
  await sql`delete from generations where user_id = ${userId} and id not in (select id from generations where user_id = ${userId} order by created_at desc limit 40)`;
  return g.id;
}

export const publicLangs = () => LANGS.map((l) => ({ code: l.code, name: l.name, native: l.native, region: l.region, experimental: !!l.experimental, tts: !!(l.el || l.aw), asr: !!(l.el || l.aw), translate: !!l.aw }));
