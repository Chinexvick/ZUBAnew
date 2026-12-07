import { bad, body, handler, HttpError, json, limit, open, requireUser, sql, str } from './_lib/server.js';
import { CATEGORIES, DELIVERY, LANGS, SCOPES, VOICES, lang } from './_lib/catalog.js';
import { cloneVoice, deleteVoice, keepGeneration, publicLangs, record, speak, transcribe, translate } from './_lib/engine.js';

const MAX_B64 = 4_000_000;  // about 3 MB of audio
const audioIn = (v: unknown): Buffer => {
  const s = typeof v === 'string' ? v.replace(/^data:[^,]*,/, '') : '';
  if (!s) throw bad('Add an audio file.');
  if (s.length > MAX_B64) throw bad('That audio is too large. Keep it under 3 MB.');
  return Buffer.from(s, 'base64');
};

export default handler(async (req, res) => {
  const action = String(req.query.action || '');
  const { user } = await requireUser(req);

  if (action === 'catalog') {
    const clones = await sql`select id, name, provider_voice_id, created_at from cloned_voices where user_id = ${user.id} order by created_at desc`;
    return json(res, 200, { languages: publicLangs(), voices: VOICES, clones, categories: CATEGORIES, scopes: SCOPES, delivery: Object.keys(DELIVERY) });
  }
  const b = body(req);

  if (action === 'speak') {
    const code = str(b.language, 8, 'Language');
    const text = str(b.text, 1500, 'Text');
    await limit(`speak:${user.id}`, 12, 60);
    await limit(`speak:d:${user.id}`, 300, 86400);
    const voice = typeof b.voice === 'string' && b.voice ? b.voice : undefined;
    if (voice) {
      const mine = await sql`select 1 from cloned_voices where user_id = ${user.id} and provider_voice_id = ${voice}`;
      if (!VOICES.some((v) => v.id === voice) && !(mine as any[]).length) throw bad('Unknown voice.');
    }
    const t0 = Date.now();
    try {
      const a = await speak(code, text, voice, typeof b.delivery === 'string' ? b.delivery : 'natural');
      const id = await keepGeneration(user.id, 'tts', code, a, text);
      await record(user.id, 'tts', code, a.engine, text.length, Date.now() - t0, true);
      return json(res, 200, { id, mime: a.mime, audio: a.audio.toString('base64'), engine: a.engine, experimental: a.experimental, ms: Date.now() - t0 });
    } catch (e) { await record(user.id, 'tts', code, 'none', text.length, Date.now() - t0, false); throw e; }
  }

  if (action === 'transcribe') {
    const code = str(b.language, 8, 'Language');
    await limit(`asr:${user.id}`, 8, 60);
    const t0 = Date.now();
    try {
      const r = await transcribe(code, audioIn(b.audio), typeof b.filename === 'string' ? b.filename.slice(0, 80) : 'audio');
      const id = await keepGeneration(user.id, 'asr', code, { ...r, mime: 'text/plain', audio: null }, `[audio] ${b.filename ?? ''}`, r.text);
      await record(user.id, 'asr', code, r.engine, r.text.length, Date.now() - t0, true);
      return json(res, 200, { id, text: r.text, engine: r.engine, experimental: r.experimental, ms: Date.now() - t0 });
    } catch (e) { await record(user.id, 'asr', code, 'none', 0, Date.now() - t0, false); throw e; }
  }

  if (action === 'translate') {
    const source = str(b.source, 8, 'Source language'), target = str(b.target, 8, 'Target language');
    if (source === target) throw bad('Choose two different languages.');
    await limit(`tr:${user.id}`, 6, 60);
    const t0 = Date.now();
    try {
      const r = await translate(source, target, audioIn(b.audio));
      const id = await keepGeneration(user.id, 'translate', `${source}>${target}`, { engine: 'Awarri', experimental: r.experimental, mime: r.mime, audio: r.audio }, r.source, r.translated);
      await record(user.id, 'translate', `${source}>${target}`, 'Awarri', r.translated.length, Date.now() - t0, true);
      return json(res, 200, { id, source: r.source, translated: r.translated, audio: r.audio?.toString('base64') ?? null, mime: r.mime, experimental: r.experimental, ms: Date.now() - t0 });
    } catch (e) { await record(user.id, 'translate', `${source}>${target}`, 'none', 0, Date.now() - t0, false); throw e; }
  }

  if (action === 'clone') {
    if (b.consent !== true) throw bad('Confirm that this is your own voice, or that the owner gave you clear permission.');
    const name = str(b.name, 40, 'Voice name');
    await limit(`clone:${user.id}`, 3, 3600);
    const [{ n }] = (await sql`select count(*)::int as n from cloned_voices where user_id = ${user.id}`) as { n: number }[];
    if (n >= 5) throw bad('You can keep up to 5 cloned voices. Delete one first.');
    const t0 = Date.now();
    const voiceId = await cloneVoice(name, audioIn(b.audio));
    await sql`insert into cloned_voices (user_id, name, provider, provider_voice_id) values (${user.id}, ${name}, 'elevenlabs', ${voiceId})`;
    await record(user.id, 'clone', null, 'ElevenLabs', 0, Date.now() - t0, true);
    return json(res, 200, { ok: true });
  }
  if (action === 'clone_delete') {
    const id = str(b.id, 40, 'Voice');
    const [v] = (await sql`delete from cloned_voices where id = ${id} and user_id = ${user.id} returning provider_voice_id`) as any[];
    if (v) await deleteVoice(v.provider_voice_id);
    return json(res, 200, { ok: true });
  }
  throw new HttpError(404, 'unknown', 'Unknown action.');
});
void open; void lang; void LANGS;
