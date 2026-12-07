// Early-access REST API. Keys are created in the console; only an HMAC of each key is stored.
import { bad, body, handler, hmac, HttpError, json, limit, sql, str } from './_lib/server.js';
import { keepGeneration, publicLangs, record, speak, transcribe } from './_lib/engine.js';

export default handler(async (req, res) => {
  const secret = String(req.headers['x-api-key'] || '');
  if (!secret.startsWith('nrk_')) throw new HttpError(401, 'invalid_api_key', 'Missing or invalid API key.');
  const [k] = (await sql`select id, user_id, scopes, enabled, revoked_at from api_keys where key_hash = ${hmac('k:' + secret)}`) as any[];
  if (!k || !k.enabled || k.revoked_at) throw new HttpError(401, 'invalid_api_key', 'Missing or invalid API key.');
  await limit(`v1:${k.id}`, 30, 60);
  await sql`update api_keys set last_used_at = now() where id = ${k.id}`;
  const path = String(req.query.path || '');
  const need = (s: string) => { if (!k.scopes.includes(s)) throw new HttpError(403, 'scope_missing', `This key needs the ${s} scope.`); };

  if (path === 'languages' && req.method === 'GET') return json(res, 200, { languages: publicLangs() });
  if (req.method !== 'POST') throw new HttpError(405, 'method', 'Use POST.');
  const b = body(req);
  const t0 = Date.now();

  if (path === 'speak') {
    need('tts');
    const code = str(b.language, 8, 'language'), text = str(b.text, 1500, 'text');
    try {
      const a = await speak(code, text, undefined, typeof b.delivery === 'string' ? b.delivery : 'natural');
      await keepGeneration(k.user_id, 'tts', code, a, text);
      await record(k.user_id, 'tts', code, a.engine, text.length, Date.now() - t0, true, 'api');
      return json(res, 200, { mime: a.mime, audio: a.audio.toString('base64'), experimental: a.experimental });
    } catch (e) { await record(k.user_id, 'tts', code, 'none', text.length, Date.now() - t0, false, 'api'); throw e; }
  }
  if (path === 'transcribe') {
    need('asr');
    const code = str(b.language, 8, 'language');
    const s = typeof b.audio === 'string' ? b.audio.replace(/^data:[^,]*,/, '') : '';
    if (!s || s.length > 4_000_000) throw bad('audio must be base64 and under 3 MB.');
    try {
      const r = await transcribe(code, Buffer.from(s, 'base64'));
      await record(k.user_id, 'asr', code, r.engine, r.text.length, Date.now() - t0, true, 'api');
      return json(res, 200, { text: r.text, experimental: r.experimental });
    } catch (e) { await record(k.user_id, 'asr', code, 'none', 0, Date.now() - t0, false, 'api'); throw e; }
  }
  throw new HttpError(404, 'not_found', 'Unknown endpoint.');
});
