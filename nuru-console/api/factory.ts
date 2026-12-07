// Lesson factory (admin only). Imports content, builds audio manifests, runs generation jobs in the background,
// records review decisions and publishes. Protected by NURU_FACTORY_TOKEN (Vercel Sensitive env). Never called by
// learners, signup or lesson playback (spec §4, §12).
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { waitUntil } from '@vercel/functions';
import { approveCourse, audioStatus, buildManifest, checkVoices, discoverVoices, getState, publishAudio, setState, storage, tts, work } from './_lib/audio.js';
import { LESSON_VOICES } from './_lib/catalog.js';
import { importCurriculum, importRegistry } from './_lib/curriculum.js';
import { HttpError, body, json, safeEqual, sql } from './_lib/server.js';

const arr = (v: unknown, max = 200): string[] => (Array.isArray(v) ? v.filter((x) => typeof x === 'string').slice(0, max) : []);

export default async function factory(req: VercelRequest, res: VercelResponse) {
  try {
    const got = String(req.headers.authorization || '').replace(/^Bearer /, '');
    // Daily safety net: Vercel Cron restarts the pump if a hand-off was ever lost.
    const cron = process.env.CRON_SECRET || '';
    if (req.method === 'GET' && cron.length >= 32 && safeEqual(got, cron)) {
      waitUntil(pumpOnce(0));
      return json(res, 202, { started: true, by: 'cron' });
    }
    const want = process.env.NURU_FACTORY_TOKEN || '';
    if (want.length < 32 || !safeEqual(got, want)) throw new HttpError(404, 'not_found', 'Not found.');
    if (req.method !== 'POST') throw new HttpError(405, 'method', 'Use POST.');
    const b = body(req);
    const language = typeof b.language === 'string' ? b.language : '';

    switch (b.action) {
      case 'registry':
        return json(res, 200, await importRegistry());
      case 'import':
        if (!language) throw new HttpError(400, 'bad_request', 'language is required (one language per call keeps each run short).');
        return json(res, 200, await importCurriculum(language));
      case 'add_library_voices': {
        const out = [];
        for (const v of LESSON_VOICES[language] || []) {
          const ex = await tts.voiceExists(v.provider_voice_id).catch(() => ({ ok: false, status: 0 }));
          out.push(ex.ok ? { slot: v.slot, already: true } : { slot: v.slot, ...(await tts.addLibraryVoice(v.provider_voice_id, v.name)) });
        }
        return json(res, 200, { voices: out });
      }
      case 'account':
        return json(res, 200, { elevenlabs: await tts.account(), paused: await getState('paused'), pause_reason: await getState('pause_reason'), auto_approve: await getState('auto_approve') });
      case 'discover_voices':
        return json(res, 200, await discoverVoices(language, Math.min(5, Math.max(0, Number(b.max_library ?? 2)))));
      case 'set_voice': {
        // Curated mapping for a slot. Library voices are added to the workspace first.
        const slot = String(b.slot || ''), vid = String(b.voice_id || ''), name = String(b.name || 'Voice').slice(0, 40);
        const gender = b.gender === 'male' ? 'male' : 'female';
        if (!language || !/^nuru_(female_0[1-3]|male_0[12])$/.test(slot) || !/^[A-Za-z0-9]{16,32}$/.test(vid)) throw new HttpError(400, 'bad_request', 'language, slot and voice_id are required.');
        let ok = (await tts.voiceExists(vid)).ok;
        if (!ok) ok = (await tts.addLibraryVoice(vid, name)).ok;
        if (!ok) throw new HttpError(409, 'voice_unavailable', 'That voice could not be added to the workspace.');
        await sql`insert into voices (id, display_name, gender_presentation, provider, provider_voice_id, supported_languages, language_id, native_speaker, status)
                  values (${slot}, ${name}, ${gender}, 'elevenlabs', ${vid}, ${[language]}, ${language}, ${!!b.native}, 'candidate')
                  on conflict (id, language_id) do update set display_name = excluded.display_name, gender_presentation = excluded.gender_presentation,
                    provider_voice_id = excluded.provider_voice_id, native_speaker = excluded.native_speaker, status = 'candidate'`;
        return json(res, 200, { ok: true, slot, name });
      }
      case 'approve_course':
        return json(res, 200, await approveCourse(String(b.course || ''), String(b.reviewer || 'owner')));
      case 'pause':
        await setState('paused', true); await setState('pause_reason', String(b.reason || 'Paused by admin.').slice(0, 200));
        return json(res, 200, { paused: true });
      case 'resume':
        await setState('paused', false); await setState('pause_reason', '');
        return json(res, 200, { paused: false });
      case 'enqueue_language': {
        // Manifests for every authored course of a language (courses with no spoken segments are skipped).
        const courses = ((await sql`select distinct u.course_id from lesson_segments s join lessons le on le.id = s.lesson_id join units u on u.id = le.unit_id
                                    join courses c on c.id = u.course_id where c.language_id = ${language} order by 1`) as any[]).map((r) => r.course_id);
        const out = [];
        for (const c of courses) out.push(await buildManifest(language, [c], false).then((m) => ({ course: c, queued: m.queued, chars: m.estimate.tts_characters })).catch((e) => ({ course: c, error: (e as Error).message })));
        return json(res, 200, { courses: out });
      }
      case 'pump':
        // Replies at once and works in the background, so a hand-off never depends on the caller staying connected.
        waitUntil(pumpOnce(Number(b.hop) || 0));
        return json(res, 202, { started: true, hop: Number(b.hop) || 0 });
      case 'check_voices':
        return json(res, 200, { voices: await checkVoices(language) });
      case 'estimate':
      case 'enqueue':
        return json(res, 200, await buildManifest(language, arr(b.courses, 7), b.action === 'estimate'));
      case 'work':
        return json(res, 200, await work(Math.min(60, Number(b.max) || 24), 45_000, Math.min(4, Number(b.concurrency) || 3)));
      case 'status': {
        const jobs = (await sql`select status, count(*)::int as n from audio_generation_jobs group by status`) as any[];
        const assets = (await sql`select language_id, voice_id, status, count(*)::int as n, coalesce(sum(duration_ms),0)::int as ms from audio_assets group by 1,2,3 order by 1,2,3`) as any[];
        const dead = (await sql`select j.asset_id, j.error, a.voice_id from audio_generation_jobs j join audio_assets a on a.id = j.asset_id where j.status = 'dead' limit 20`) as any[];
        const flagged = (await sql`select id, voice_id, provenance->>'text' as text, validation->'flags' as flags, validation->'checks'->'transcript_similarity' as sim, validation->>'transcript' as heard
                                   from audio_assets where status = 'flagged' order by voice_id limit 60`) as any[];
        const courses = (await sql`select c.language_id, c.level, count(le.id)::int as lessons,
                                     count(le.id) filter (where le.content_json->>'status' is distinct from 'awaiting_authoring')::int as authored,
                                     count(le.id) filter (where le.publish_status = 'published')::int as published,
                                     count(le.id) filter (where le.audio_ready)::int as audio_ready
                                   from courses c join units u on u.course_id = c.id join lessons le on le.unit_id = u.id group by 1,2 order by 1,2`) as any[];
        const lessons = language ? await audioStatus(((await sql`select le.id from lessons le join units u on u.id = le.unit_id join courses c on c.id = u.course_id where c.language_id = ${language} order by le.id`) as any[]).map((r) => r.id)) : [];
        return json(res, 200, { jobs, assets, dead, flagged, courses, lessons });
      }
      case 'sample': {
        const rows = (await sql`select id, voice_id, storage_key, provenance->>'text' as text, status from audio_assets where id = any(${arr(b.assets, 50)})`) as any[];
        const sign = await storage.signer(24 * 3600_000);
        return json(res, 200, { samples: await Promise.all(rows.map(async (r) => ({ ...r, url: await sign(r.storage_key) }))) });
      }
      case 'review': {
        // Native-speaker decision on assets: approve or reject (rejected assets are regenerated by a new manifest).
        const decision = b.decision === 'approve' ? 'approved' : b.decision === 'reject' ? 'rejected' : '';
        if (!decision) throw new HttpError(400, 'bad_request', 'decision must be approve or reject.');
        const reviewer = String(b.reviewer || '').slice(0, 80);
        if (!reviewer) throw new HttpError(400, 'bad_request', 'reviewer is required.');
        const r = (await sql`update audio_assets set status = ${decision}, validation = validation || ${JSON.stringify({ review: { by: reviewer, at: new Date().toISOString(), note: String(b.note || '').slice(0, 500) } })}, updated_at = now()
                             where id = any(${arr(b.assets, 500)}) returning id`) as any[];
        return json(res, 200, { updated: r.length });
      }
      case 'review_voice': {
        const status = b.decision === 'approve' ? 'approved' : b.decision === 'disable' ? 'disabled' : '';
        if (!status || !language || !b.slot) throw new HttpError(400, 'bad_request', 'language, slot and decision (approve|disable) are required.');
        await sql`update voices set status = ${status} where id = ${String(b.slot)} and language_id = ${language}`;
        await sql`update languages set approved_voice_ids = (select coalesce(array_agg(id order by id), '{}') from voices where language_id = ${language} and status = 'approved'), last_tested_at = now() where id = ${language}`;
        return json(res, 200, { ok: true });
      }
      case 'review_lesson': {
        // Content review: in_review -> approved -> published. Publishing needs audio_ready when the language has speech.
        const to = String(b.to || '');
        if (!['in_review', 'approved', 'published', 'draft'].includes(to)) throw new HttpError(400, 'bad_request', 'to must be in_review, approved, published or draft.');
        const ids = arr(b.lessons, 200);
        if (to === 'published') {
          const st = await publishAudio(ids);
          const speech = (await sql`select le.id, l.tts_supported from lessons le join units u on u.id = le.unit_id join courses c on c.id = u.course_id join languages l on l.id = c.language_id where le.id = any(${ids})`) as any[];
          // A lesson with spoken segments in a language with speech must have its full approved audio set.
          const blocked = speech.filter((s) => { const a = st.find((x) => x.lesson_id === s.id); return s.tts_supported && a && !a.ready; });
          if (blocked.length) return json(res, 409, { error: 'audio_not_ready', message: 'Every required approved voice asset must exist before publishing.', lessons: blocked.map((x) => x.id) });
        }
        const r = (await sql`update lessons set publish_status = ${to}, reviewed_by = ${String(b.reviewer || '').slice(0, 80) || null}, reviewed_at = now() where id = any(${ids}) returning id`) as any[];
        return json(res, 200, { updated: r.length });
      }
      case 'publish_audio':
        return json(res, 200, { lessons: await publishAudio(arr(b.lessons, 300)) });
      default:
        throw new HttpError(400, 'bad_request', 'Unknown action.');
    }
  } catch (e) {
    if (e instanceof HttpError) return json(res, e.status, { error: e.code, message: e.message });
    console.error('factory error', (e as Error).message);
    return json(res, 500, { error: 'server_error', message: String((e as Error).message).slice(0, 300) });
  }
}

/** One pump step: a batch of audio jobs, auto-approval of finished courses, then a hand-off to a fresh invocation.
 *  Stops when the queue is empty, the factory is paused, or ElevenLabs credits run low. */
async function pumpOnce(hop: number) {
  try {
    if (await getState('paused')) return;
    const acct = await tts.account().catch(() => null);
    if (acct && acct.characters_left < 1500) {
      await setState('paused', true);
      await setState('pause_reason', 'ElevenLabs character credits are used up. Upgrade or wait for the monthly reset, then resume.');
      return;
    }
    await work(30, 40_000, 2);
    if (await getState('auto_approve')) {
      const pending = (await sql`select distinct u.course_id from lessons le join units u on u.id = le.unit_id
                                 where le.publish_status <> 'published' and le.content_json->>'type' = 'lesson'
                                   and le.content_json->>'status' is distinct from 'awaiting_authoring' limit 8`) as any[];
      for (const p of pending) {
        const ids = ((await sql`select le.id from lessons le join units u on u.id = le.unit_id where u.course_id = ${p.course_id} and le.content_json->>'type' = 'lesson'`) as any[]).map((r) => r.id);
        const st = await audioStatus(ids);
        if (st.length && st.every((x) => x.complete)) await approveCourse(p.course_id, 'Victory (owner approval, auto)');
      }
    }
    const [{ n }] = (await sql`select count(*)::int as n from audio_generation_jobs where status in ('queued','failed')`) as any[];
    if (n > 0 && hop < 5000 && !(await getState('paused'))) {
      await fetch(`${process.env.APP_URL || 'https://nuru-console.vercel.app'}/api/factory`, {
        method: 'POST', headers: { authorization: `Bearer ${process.env.NURU_FACTORY_TOKEN}`, 'content-type': 'application/json' },
        body: JSON.stringify({ action: 'pump', hop: hop + 1 }), signal: AbortSignal.timeout(15_000),
      }).catch((e) => console.error('pump hand-off failed', (e as Error).message));
    }
  } catch (e) {
    console.error('pump error', (e as Error).message);
  }
}
