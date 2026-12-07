// Lesson delivery for Zualingo and other Nuru clients (spec §4.2 step 8, §6, §8). Read-only for content; it NEVER
// generates audio. Learners only see published lessons; a factory token can preview drafts for review.
// Progress writes need a Nuru API key (the Zualingo backend calls this server to server).
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { lessonAudio } from './_lib/audio.js';
import { LANGS, LESSON_VOICES, VOICE_SLOTS, lang } from './_lib/catalog.js';
import { HttpError, body, hmac, json, limit, safeEqual, sql, str, ipHash } from './_lib/server.js';

const preview = (req: VercelRequest) => {
  const want = process.env.NURU_FACTORY_TOKEN || '';
  const got = String(req.headers.authorization || '').replace(/^Bearer /, '');
  return want.length >= 32 && !!got && safeEqual(got, want);
};
const visible = (p: boolean) => (p ? ['draft', 'in_review', 'approved', 'published'] : ['published']);

async function apiKey(req: VercelRequest) {
  const secret = String(req.headers['x-api-key'] || '');
  if (!secret.startsWith('nrk_')) throw new HttpError(401, 'invalid_api_key', 'Missing or invalid API key.');
  const [k] = (await sql`select id, user_id, enabled, revoked_at from api_keys where key_hash = ${hmac('k:' + secret)}`) as any[];
  if (!k || !k.enabled || k.revoked_at) throw new HttpError(401, 'invalid_api_key', 'Missing or invalid API key.');
  return k;
}

export default async function learn(req: VercelRequest, res: VercelResponse) {
  try {
    await limit(`learn:${ipHash(req)}`, 240, 60);
    const op = String(req.query.op || '');
    const p = preview(req);
    const language = String(req.query.language || '');

    if (req.method === 'GET' && op === 'languages') {
      const rows = (await sql`select id, name, language_code, script, enabled, stt_supported, tts_supported, live_supported, approved_voice_ids, dialect_variants, quality_status, last_tested_at, notes from languages order by name`) as any[];
      return json(res, 200, { languages: p ? rows : rows.filter((r) => r.enabled) });
    }
    if (req.method === 'GET' && op === 'voices') {
      const rows = (await sql`select id, display_name, gender_presentation, status, native_speaker, sample_asset_id from voices where language_id = ${language} order by id`) as any[];
      // Never show unsupported voices as available (spec §12): candidates appear only in preview.
      const shown = rows.filter((r) => r.status === 'approved' || (p && r.status === 'candidate'));
      const missing = VOICE_SLOTS.filter((s) => !rows.some((r) => r.id === s));
      return json(res, 200, { voices: shown, missing_slots: missing, fallback: 'A missing or unapproved slot plays the same-gender primary voice.' });
    }
    if (req.method === 'GET' && op === 'courses') {
      if (!lang(language)) throw new HttpError(400, 'bad_language', 'Unknown language.');
      const st = visible(p);
      const rows = (await sql`select c.id as course_id, c.level, c.title as course_title, c.description, c.outcomes, c.prerequisites, c.estimated_hours,
          u.id as unit_id, u.order_index as unit_order, u.title as unit_title, le.id as lesson_id, le.order_index, le.title, le.objectives, le.publish_status, le.audio_ready,
          (le.content_json->>'type') as type, (le.content_json->>'status') as authoring
        from courses c join units u on u.course_id = c.id join lessons le on le.unit_id = u.id
        where c.language_id = ${language} and le.publish_status = any(${st}) order by c.level, u.order_index, le.order_index`) as any[];
      const courses: any[] = [];
      for (const r of rows) {
        let c = courses.find((x) => x.id === r.course_id);
        if (!c) courses.push((c = { id: r.course_id, level: r.level, title: r.course_title, description: r.description, outcomes: r.outcomes, prerequisites: r.prerequisites, estimated_hours: r.estimated_hours, units: [] }));
        let u = c.units.find((x: any) => x.id === r.unit_id);
        if (!u) c.units.push((u = { id: r.unit_id, order: r.unit_order, title: r.unit_title, lessons: [] }));
        u.lessons.push({ id: r.lesson_id, order: r.order_index, title: r.title, objectives: r.objectives, type: r.type, status: r.publish_status, audio_ready: r.audio_ready, authored: r.authoring !== 'awaiting_authoring' });
      }
      return json(res, 200, { language, courses, can_choose_any_level: true });
    }
    if (req.method === 'GET' && op === 'lesson') {
      const id = String(req.query.id || '');
      const [le] = (await sql`select le.*, c.language_id from lessons le join units u on u.id = le.unit_id join courses c on c.id = u.course_id where le.id = ${id} and le.publish_status = any(${visible(p)})`) as any[];
      if (!le) throw new HttpError(404, 'not_found', 'Lesson not found.');
      const segments = (await sql`select id, order_index, segment_type, source_text, translation, literal, pronunciation_note, speaker from lesson_segments where lesson_id = ${id} order by order_index`) as any[];
      const exercises = (await sql`select id, order_index, type, prompt_json as prompt, answer_key, explanation from exercises where lesson_id = ${id} order by order_index`) as any[];
      const slot = String(req.query.voice || 'nuru_female_01');
      const audio = await lessonAudio(id, le.language_id, slot);
      return json(res, 200, { id, version: le.version, title: le.title, objectives: le.objectives, content: le.content_json, segments, exercises, audio, audio_ready: le.audio_ready, status: le.publish_status });
    }
    if (req.method === 'GET' && op === 'placement') {
      const [a] = (await sql`select assessment_json, scoring_rules from assessments where id = ${language + '.placement'}`) as any[];
      if (!a) throw new HttpError(404, 'not_found', 'No placement test for this language yet. Learners can choose any level.');
      // Answers stay server-side; the client posts choices to op=placement_score.
      return json(res, 200, { items: (a.assessment_json as any[]).map(({ answer, ...q }, i) => ({ i, ...q })), optional: true });
    }
    if (req.method === 'POST' && op === 'placement_score') {
      const [a] = (await sql`select assessment_json from assessments where id = ${language + '.placement'}`) as any[];
      if (!a) throw new HttpError(404, 'not_found', 'No placement test for this language yet.');
      const answers: number[] = Array.isArray(body(req).answers) ? body(req).answers : [];
      const items = a.assessment_json as any[];
      const byLevel: Record<string, [number, number]> = {};
      items.forEach((q, i) => { const s = (byLevel[q.level] ||= [0, 0]); s[1]++; if (answers[i] === q.answer) s[0]++; });
      const order = ['A0', 'A1', 'A2'];
      let rec = 'A0';
      for (const lv of order) { const [ok, n] = byLevel[lv] || [0, 1]; if (ok / n >= 0.75) rec = order[order.indexOf(lv) + 1] || 'B1'; else break; }
      const score = items.reduce((n, q, i) => n + (answers[i] === q.answer ? 1 : 0), 0) / items.length;
      return json(res, 200, { recommended_level: rec, score: Number(score.toFixed(2)), by_level: byLevel, note: 'A recommendation only; the learner can choose any level.' });
    }
    if (req.method === 'POST' && op === 'progress') {
      await apiKey(req);
      const b = body(req);
      const user = str(b.user_id, 80, 'user_id');
      if (!lang(String(b.language || ''))) throw new HttpError(400, 'bad_language', 'Unknown language.');
      await sql`insert into user_language_progress (user_id, language_id, selected_level, placement_score, current_course, progress)
        values (${user}, ${b.language}, ${b.selected_level ?? null}, ${b.placement_score ?? null}, ${b.current_course ?? null}, ${JSON.stringify(b.progress || {})})
        on conflict (user_id, language_id) do update set selected_level = coalesce(excluded.selected_level, user_language_progress.selected_level),
          placement_score = coalesce(excluded.placement_score, user_language_progress.placement_score),
          current_course = coalesce(excluded.current_course, user_language_progress.current_course),
          progress = user_language_progress.progress || excluded.progress, updated_at = now()`;
      return json(res, 200, { ok: true });
    }
    if (req.method === 'POST' && op === 'attempt') {
      await apiKey(req);
      const b = body(req);
      const user = str(b.user_id, 80, 'user_id');
      const lessonId = str(b.lesson_id, 80, 'lesson_id');
      const score = Math.max(0, Math.min(1, Number(b.score) || 0));
      // Spaced review: weaker scores come back sooner.
      const days = score >= 0.9 ? 7 : score >= 0.7 ? 3 : 1;
      await sql`insert into lesson_attempts (user_id, lesson_id, scores, review_due_at) values (${user}, ${lessonId}, ${JSON.stringify({ score, ...(b.scores || {}) })}, now() + make_interval(days => ${days}))`;
      return json(res, 200, { ok: true, review_in_days: days });
    }
    throw new HttpError(404, 'not_found', 'Unknown operation.');
  } catch (e) {
    if (e instanceof HttpError) return json(res, e.status, { error: e.code, message: e.message });
    console.error('learn error', (e as Error).message);
    return json(res, 500, { error: 'server_error', message: 'Something went wrong. Please try again.' });
  }
}
void LANGS; void LESSON_VOICES;
