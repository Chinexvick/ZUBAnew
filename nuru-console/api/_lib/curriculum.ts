// Learning content service (spec §3, §4.4). Authoring lives in content/*.json; this module imports it into
// Postgres idempotently: stable IDs, content versions, content hashes for audio reuse, generated exercises.
// Importing never publishes: everything lands as draft until native-speaker review (spec §3.3).
import crypto from 'node:crypto';
import { AUTHORED, BLUEPRINT } from '../../content/generated.js';
import { LANGS, LESSON_VOICES, VOICE_SLOTS } from './catalog.js';
import { sql } from './server.js';

export const LEVELS = ['A0', 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'] as const;

export const normalise = (t: string) => t.normalize('NFC').replace(/\s+/g, ' ').trim();
/** Audio is keyed by what is spoken, so an identical phrase is generated once and reused (spec §4.3). */
export const contentHash = (language: string, text: string) => crypto.createHash('sha256').update(`${language}|${normalise(text)}`).digest('hex');
// Key-order-stable JSON, because Postgres jsonb does not keep key order.
const stable = (v: unknown): string => Array.isArray(v) ? `[${v.map(stable).join(',')}]`
  : v && typeof v === 'object' ? `{${Object.keys(v as object).sort().map((k) => `${JSON.stringify(k)}:${stable((v as any)[k])}`).join(',')}}` : JSON.stringify(v);
const h = (v: unknown) => crypto.createHash('sha256').update(stable(v)).digest('hex');

// Deterministic shuffle so re-imports produce the same exercises.
function seeded(seed: string) {
  let x = parseInt(crypto.createHash('sha256').update(seed).digest('hex').slice(0, 8), 16) || 1;
  return () => ((x = (x * 1103515245 + 12345) % 2147483648) / 2147483648);
}
function shuffle<T>(a: T[], seed: string): T[] {
  const r = seeded(seed), b = [...a];
  for (let i = b.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [b[i], b[j]] = [b[j], b[i]]; }
  return b;
}

type Seg = { id: string; order_index: number; segment_type: string; source_text: string; translation: string; literal: string; pronunciation_note: string; speaker: string | null; spoken: boolean; content_hash: string };
type Ex = { id: string; order_index: number; type: string; prompt_json: unknown; answer_key: unknown; explanation: string };

/** Turns authored lesson JSON into ordered segments. */
export function segmentsFor(language: string, lessonId: string, l: any): Seg[] {
  const out: Seg[] = [];
  const add = (type: string, text: string, tr = '', lit = '', pron = '', speaker: string | null = null) =>
    out.push({ id: `${lessonId}.s${String(out.length + 1).padStart(2, '0')}`, order_index: out.length + 1, segment_type: type, source_text: normalise(text), translation: tr, literal: lit, pronunciation_note: pron, speaker, spoken: true, content_hash: contentHash(language, text) });
  for (const [t, en, pron] of l.vocab || []) add('vocab', t, en, '', pron || '');
  for (const [t, en, lit, use] of l.expressions || []) add('expression', t, en, lit || '', use || '');
  for (const [sp, t, en] of l.dialogue || []) add('dialogue', t, en, '', '', sp);
  return out;
}

/** Exercise set built from the lesson's own items (spec §3.3: listen-and-select, listen-and-type, matching, ordering,
 *  fill-in-the-gap, translation, comprehension, speaking). Distractors come from the same lesson or unit. */
export function exercisesFor(lessonId: string, segs: Seg[], pool: Seg[]): Ex[] {
  const ex: Ex[] = [];
  const add = (type: string, prompt: unknown, answer: unknown, explanation = '') =>
    ex.push({ id: `${lessonId}.x${String(ex.length + 1).padStart(2, '0')}`, order_index: ex.length + 1, type, prompt_json: prompt, answer_key: answer, explanation });
  const vocab = segs.filter((s) => s.segment_type === 'vocab');
  const expr = segs.filter((s) => s.segment_type === 'expression');
  const dia = segs.filter((s) => s.segment_type === 'dialogue');
  const others = (s: Seg, from: Seg[], n: number) => shuffle(from.filter((o) => o.id !== s.id && o.translation !== s.translation), s.id).slice(0, n);

  for (const s of shuffle(vocab, lessonId + 'ls').slice(0, 3)) {
    const opts = shuffle([s.translation, ...others(s, vocab.length > 4 ? vocab : pool, 3).map((o) => o.translation)], s.id + 'o');
    add('listen_select', { audio_segment: s.id, question: 'What does this mean?', options: opts }, { index: opts.indexOf(s.translation) }, `${s.source_text} = ${s.translation}`);
  }
  if (vocab.length >= 4) {
    const pairs = shuffle(vocab, lessonId + 'm').slice(0, 5);
    add('match', { left: pairs.map((p) => p.source_text), right: shuffle(pairs.map((p) => p.translation), lessonId + 'mr') }, { pairs: pairs.map((p) => [p.source_text, p.translation]) });
  }
  for (const s of shuffle(vocab, lessonId + 'lt').slice(0, 2)) add('listen_type', { audio_segment: s.id, question: 'Type what you hear.' }, { text: s.source_text, accept_without_marks: true });
  for (const s of expr.filter((e) => e.source_text.split(' ').length >= 3).slice(0, 2)) {
    const words = s.source_text.split(' ');
    const gap = words.reduce((bi, w, i) => (w.replace(/[^\p{L}]/gu, '').length > words[bi].replace(/[^\p{L}]/gu, '').length ? i : bi), 0);
    const answer = words[gap].replace(/[.,!?]/g, '');
    const distract = shuffle(pool.flatMap((p) => p.source_text.split(' ')).map((w) => w.replace(/[.,!?]/g, '')).filter((w) => w && w.toLowerCase() !== answer.toLowerCase()), s.id + 'g');
    const opts = shuffle([answer, ...[...new Set(distract)].slice(0, 3)], s.id + 'go');
    add('fill_gap', { text: words.map((w, i) => (i === gap ? '____' : w)).join(' '), hint: s.translation, options: opts }, { text: answer }, `${s.source_text} = ${s.translation}`);
  }
  const longest = [...dia].sort((a, b) => b.source_text.split(' ').length - a.source_text.split(' ').length)[0];
  if (longest && longest.source_text.split(' ').length >= 3) {
    const tokens = longest.source_text.split(' ');
    add('order', { words: shuffle(tokens, longest.id + 'ord'), hint: longest.translation, audio_segment: longest.id }, { text: longest.source_text });
  }
  for (const s of shuffle(expr, lessonId + 'tr').slice(0, 2)) add('translate', { from: 'en', text: s.translation }, { text: s.source_text, accept_without_marks: true }, s.literal ? `Literally: ${s.literal}` : '');
  if (dia.length >= 2) {
    const s = dia[1];
    const opts = shuffle([s.translation, ...others(s, dia.length >= 4 ? dia : pool, 3).map((o) => o.translation)], s.id + 'c');
    add('comprehension', { dialogue: dia.map((d) => d.id), question: `What does ${s.speaker} mean in line 2?`, options: opts }, { index: opts.indexOf(s.translation) });
  }
  for (const s of expr.slice(0, 2)) add('speak', { audio_segment: s.id, say: s.source_text, meaning: s.translation }, { text: s.source_text, scoring: 'transcribe and compare; pass at 0.8 similarity' });
  return ex;
}

const LESSON_REVIEW = (unitId: string, lessons: string[]) => ({ type: 'review', recycles: lessons, note: 'Unit checkpoint: spaced review of this unit plus earlier units. No new material.' });

/** Seeds the capability registry and the five-voice catalogue. Idempotent. */
export async function importRegistry() {
  for (const l of LANGS) {
    await sql`insert into languages (id, name, language_code, script, enabled, stt_supported, tts_supported, tts_model, live_supported, quality_status, notes)
      values (${l.code}, ${l.name}, ${l.el ?? l.code}, ${l.code === 'amh' ? "Ge'ez" : 'Latin'}, false, ${l.stt}, ${l.tts}, ${l.ttsModel ?? null}, false, ${l.quality}, ${l.notes || ''})
      on conflict (id) do update set name = excluded.name, language_code = excluded.language_code, stt_supported = excluded.stt_supported,
        tts_supported = excluded.tts_supported, tts_model = excluded.tts_model, notes = excluded.notes`;
  }
  let voices = 0;
  for (const [language, vs] of Object.entries(LESSON_VOICES)) {
    for (const v of vs) {
      await sql`insert into voices (id, display_name, gender_presentation, provider, provider_voice_id, supported_languages, language_id, native_speaker)
        values (${v.slot}, ${v.name}, ${v.gender}, 'elevenlabs', ${v.provider_voice_id}, ${[language]}, ${language}, ${v.native})
        on conflict (id, language_id) do update set display_name = excluded.display_name, provider_voice_id = excluded.provider_voice_id, native_speaker = excluded.native_speaker`;
      voices++;
    }
  }
  return { languages: LANGS.length, voices, slots: VOICE_SLOTS.length };
}

/** Imports the blueprint for every language and full authored content where it exists. Never publishes. */
export async function importCurriculum(only?: string, onlyLevel?: string) {
  const bp = BLUEPRINT;
  const report: Record<string, any> = {};
  for (const l of LANGS) {
    if (only && l.code !== only) continue;
    const r = (report[l.code] = { courses: 0, lessons: 0, authored: 0, segments: 0, exercises: 0, changed: 0 });
    // Model-written lessons live in authored_content; hand-written files in content/ take precedence.
    const dbRows = (await sql`select course_id, unit_index, lesson_index, content, model from authored_content where course_id like ${l.code + '.%'}`) as any[];
    const db = new Map(dbRows.map((x) => [`${x.course_id}.${x.unit_index}.${x.lesson_index}`, x]));
    for (const lv of bp.levels) {
      if (onlyLevel && lv.level !== onlyLevel) continue;
      const authored = AUTHORED[`${l.code}.${lv.level}`] ?? null;
      const courseId = `${l.code}.${lv.level}`;
      const title = authored?.course?.title || `${l.name} ${lv.level}: ${lv.title}`;
      const desc = authored?.course?.description || lv.outcome;
      await sql`insert into courses (id, language_id, level, title, description, outcomes, prerequisites, estimated_hours, vocabulary_scope, grammar_scope, assessment_criteria)
        values (${courseId}, ${l.code}, ${lv.level}, ${title}, ${desc}, ${JSON.stringify([lv.outcome])}, ${JSON.stringify(lv.prerequisites)}, ${lv.estimated_hours},
                ${JSON.stringify(lv.vocabulary_scope)}, ${JSON.stringify(lv.grammar_scope)}, ${JSON.stringify(lv.assessment_criteria)})
        on conflict (id) do update set title = excluded.title, description = excluded.description, outcomes = excluded.outcomes,
          vocabulary_scope = excluded.vocabulary_scope, grammar_scope = excluded.grammar_scope, assessment_criteria = excluded.assessment_criteria`;
      r.courses++;
      const coursePool: Seg[] = [];
      for (let ui = 0; ui < lv.units.length; ui++) {
        const u = lv.units[ui];
        const unitId = `${courseId}.u${ui + 1}`;
        await sql`insert into units (id, course_id, order_index, title, outcomes) values (${unitId}, ${courseId}, ${ui + 1}, ${u.title}, ${JSON.stringify(u.outcomes)})
          on conflict (id) do update set title = excluded.title, outcomes = excluded.outcomes`;
        const unitPool: Seg[] = [];
        const lessonIds: string[] = [];
        for (let li = 0; li < u.lessons.length; li++) {
          const [lt, lobj] = u.lessons[li];
          const lessonId = `${unitId}.l${li + 1}`;
          lessonIds.push(lessonId);
          const fromDb = db.get(`${courseId}.${ui}.${li}`);
          const a = authored?.units?.[ui]?.lessons?.[li] ?? fromDb?.content;
          const by = authored?.units?.[ui]?.lessons?.[li] ? (authored.authored_by || 'ai-draft') : fromDb ? `ai:${fromDb.model}` : 'none';
          const content = a
            ? { ...a, type: 'lesson', variant: authored?.variant ?? 'Standard variety', pronunciation_key: authored?.pronunciation_key ?? 'Stressed syllables are shown in capitals.' }
            : { type: 'lesson', status: 'awaiting_authoring', title: lt, objectives: [lobj], template: bp.lesson_template };
          const segs = a ? segmentsFor(l.code, lessonId, a) : [];
          const changed = await upsertLesson(unitId, lessonId, li + 1, a?.title || lt, a?.objectives || [lobj], content, by);
          if (changed) r.changed++;
          r.lessons++;
          if (a) {
            r.authored++;
            await replaceSegments(lessonId, segs);
            r.segments += segs.length;
            unitPool.push(...segs);
          }
        }
        // exercises once the whole unit is known, so distractors can come from the unit
        for (const lessonId of lessonIds) {
          const segs = unitPool.filter((s) => s.id.startsWith(lessonId + '.'));
          if (!segs.length) continue;
          const ex = exercisesFor(lessonId, segs, [...unitPool, ...coursePool]);
          await replaceExercises(lessonId, ex);
          r.exercises += ex.length;
        }
        // unit review checkpoint (order 4): recycles this unit and earlier units, adds no new audio
        const reviewId = `${unitId}.l${u.lessons.length + 1}`;
        await upsertLesson(unitId, reviewId, u.lessons.length + 1, `Review: ${u.title}`, [`Check the outcomes of "${u.title}"`], LESSON_REVIEW(unitId, lessonIds), unitPool.length ? 'generated' : 'none');
        if (unitPool.length) {
          const reviewPool = shuffle([...unitPool, ...shuffle(coursePool, reviewId).slice(0, 6)], reviewId);
          const ex = exercisesFor(reviewId, reviewPool.filter((s) => s.segment_type !== 'dialogue').slice(0, 10), reviewPool).map((e) => ({ ...e, review: true }));
          await replaceExercises(reviewId, ex);
          r.exercises += ex.length;
        }
        r.lessons++;
        coursePool.push(...unitPool);
      }
      if (authored?.placement && lv.level === 'A0') {
        await sql`insert into assessments (id, language_id, course_id, level, kind, assessment_json, scoring_rules)
          values (${`${l.code}.placement`}, ${l.code}, null, null, 'placement', ${JSON.stringify(authored.placement.items)}, ${JSON.stringify(authored.placement.scoring)})
          on conflict (id) do update set assessment_json = excluded.assessment_json, scoring_rules = excluded.scoring_rules`;
      }
    }
  }
  return report;
}

/** Content version bumps only when the lesson really changed; publish status drops back to draft then. */
async function upsertLesson(unitId: string, id: string, order: number, title: string, objectives: unknown, content: unknown, by: string): Promise<boolean> {
  const [cur] = (await sql`select content_json, version from lessons where id = ${id}`) as any[];
  if (!cur) {
    await sql`insert into lessons (id, unit_id, order_index, title, objectives, content_json, authored_by) values (${id}, ${unitId}, ${order}, ${title}, ${JSON.stringify(objectives)}, ${JSON.stringify(content)}, ${by})`;
    return true;
  }
  if (h(cur.content_json) === h(content)) return false;
  await sql`update lessons set title = ${title}, objectives = ${JSON.stringify(objectives)}, content_json = ${JSON.stringify(content)}, version = version + 1,
            publish_status = 'draft', audio_ready = false, reviewed_by = null, reviewed_at = null, authored_by = ${by} where id = ${id}`;
  return true;
}

async function replaceSegments(lessonId: string, segs: Seg[]) {
  const [{ v }] = (await sql`select version as v from lessons where id = ${lessonId}`) as any[];
  await sql`delete from lesson_segments where lesson_id = ${lessonId} and id <> all(${segs.map((s) => s.id)})`;
  for (const s of segs) {
    await sql`insert into lesson_segments (id, lesson_id, order_index, segment_type, source_text, translation, literal, pronunciation_note, speaker, spoken, content_hash, content_version)
      values (${s.id}, ${lessonId}, ${s.order_index}, ${s.segment_type}, ${s.source_text}, ${s.translation}, ${s.literal}, ${s.pronunciation_note}, ${s.speaker}, ${s.spoken}, ${s.content_hash}, ${v})
      on conflict (id) do update set order_index = excluded.order_index, segment_type = excluded.segment_type, source_text = excluded.source_text,
        translation = excluded.translation, literal = excluded.literal, pronunciation_note = excluded.pronunciation_note, speaker = excluded.speaker,
        content_hash = excluded.content_hash, content_version = excluded.content_version`;
  }
}

async function replaceExercises(lessonId: string, ex: Ex[]) {
  await sql`delete from exercises where lesson_id = ${lessonId}`;
  for (const e of ex) {
    await sql`insert into exercises (id, lesson_id, order_index, type, prompt_json, answer_key, explanation)
      values (${e.id}, ${lessonId}, ${e.order_index}, ${e.type}, ${JSON.stringify(e.prompt_json)}, ${JSON.stringify(e.answer_key)}, ${e.explanation})`;
  }
}
