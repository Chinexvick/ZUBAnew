import { audit, bad, body, handler, hmac, HttpError, json, limit, newToken, open, requireUser, sql, str } from './_lib/server.js';
import { SCOPES } from './_lib/catalog.js';

export default handler(async (req, res) => {
  const action = String(req.query.action || '');
  const { user } = await requireUser(req);

  if (action === 'overview') {
    const [totals] = (await sql`select
      count(*) filter (where tool = 'tts')::int as tts, count(*) filter (where tool = 'asr')::int as asr,
      count(*) filter (where tool = 'translate')::int as translate, count(*) filter (where tool = 'clone')::int as clone
      from usage where user_id = ${user.id} and ok`) as any[];
    const [v] = (await sql`select count(*)::int as n from cloned_voices where user_id = ${user.id}`) as any[];
    const recent = await sql`select id, tool, language, provider, experimental, created_at from generations where user_id = ${user.id} order by created_at desc limit 6`;
    return json(res, 200, { totals: { ...totals, voices: v.n }, recent });
  }

  if (action === 'history') {
    const rows = (await sql`select id, tool, language, provider, experimental, mime, created_at, input_enc, output_enc, (audio_enc is not null) as has_audio
                            from generations where user_id = ${user.id} order by created_at desc limit 40`) as any[];
    const items = rows.map((r) => ({
      id: r.id, tool: r.tool, language: r.language, provider: r.provider, experimental: r.experimental, created_at: r.created_at, has_audio: r.has_audio,
      input: open(r.input_enc, `g:${r.id}`).toString().slice(0, 400), output: r.output_enc ? open(r.output_enc, `g:${r.id}`).toString().slice(0, 1200) : null,
    }));
    return json(res, 200, { items });
  }
  if (action === 'audio') {
    const id = String(req.query.id || '');
    const [r] = (await sql`select audio_enc, mime from generations where id = ${id} and user_id = ${user.id}`) as any[];
    if (!r?.audio_enc) throw new HttpError(404, 'not_found', 'Audio not found.');
    return json(res, 200, { mime: r.mime, audio: open(r.audio_enc, `g:${id}`).toString('base64') });
  }
  const b = body(req);
  if (action === 'history_delete') {
    await sql`delete from generations where id = ${str(b.id, 40, 'Item')} and user_id = ${user.id}`;
    return json(res, 200, { ok: true });
  }

  if (action === 'monitoring') {
    const days = await sql`select to_char(d::date, 'YYYY-MM-DD') as day,
        coalesce(count(u.id), 0)::int as calls, coalesce(count(u.id) filter (where not u.ok), 0)::int as failed
      from generate_series(now()::date - 13, now()::date, interval '1 day') d
      left join usage u on u.user_id = ${user.id} and u.created_at::date = d::date group by 1 order by 1`;
    const [s] = (await sql`select count(*)::int as calls, count(*) filter (where ok)::int as ok,
        coalesce(percentile_cont(0.5) within group (order by latency_ms), 0)::int as p50,
        coalesce(percentile_cont(0.95) within group (order by latency_ms), 0)::int as p95
      from usage where user_id = ${user.id} and created_at > now() - interval '30 days'`) as any[];
    const langs = await sql`select language, count(*)::int as calls from usage where user_id = ${user.id} and language is not null and created_at > now() - interval '30 days' group by 1 order by 2 desc limit 6`;
    const tools = await sql`select tool, count(*)::int as calls from usage where user_id = ${user.id} and created_at > now() - interval '30 days' group by 1 order by 2 desc`;
    return json(res, 200, { days, summary: s, langs, tools });
  }

  if (action === 'keys') {
    const rows = await sql`select id, name, prefix, scopes, enabled, created_at, last_used_at, revoked_at from api_keys where user_id = ${user.id} order by created_at desc`;
    return json(res, 200, { keys: rows });
  }
  if (action === 'key_create') {
    const name = str(b.name, 60, 'Key name');
    const scopes = (Array.isArray(b.scopes) ? b.scopes : []).filter((s: unknown) => (SCOPES as readonly string[]).includes(s as string));
    if (!scopes.length) throw bad('Choose at least one scope.');
    await limit(`key:${user.id}`, 10, 3600);
    const secret = 'nrk_' + newToken(32);
    await sql`insert into api_keys (user_id, name, prefix, key_hash, scopes) values (${user.id}, ${name}, ${secret.slice(0, 10)}, ${hmac('k:' + secret)}, ${scopes})`;
    await audit(user.id, 'key.created', `user:${user.id}`, { name, scopes });
    return json(res, 200, { secret });   // shown once; only an HMAC is stored
  }
  if (action === 'key_toggle') {
    await sql`update api_keys set enabled = ${b.enabled === true} where id = ${str(b.id, 40, 'Key')} and user_id = ${user.id} and revoked_at is null`;
    return json(res, 200, { ok: true });
  }
  if (action === 'key_revoke') {
    await sql`update api_keys set revoked_at = now(), enabled = false where id = ${str(b.id, 40, 'Key')} and user_id = ${user.id}`;
    await audit(user.id, 'key.revoked', `user:${user.id}`, {});
    return json(res, 200, { ok: true });
  }

  if (action === 'feedback') {
    const kind = ['idea', 'problem', 'language', 'other'].includes(b.kind) ? b.kind : 'other';
    await limit(`fb:${user.id}`, 5, 3600);
    await sql`insert into feedback (user_id, kind, message) values (${user.id}, ${kind}, ${str(b.message, 2000, 'Message')})`;
    return json(res, 200, { ok: true });
  }
  throw new HttpError(404, 'unknown', 'Unknown action.');
});
