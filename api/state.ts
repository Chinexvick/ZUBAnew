// GET /api/state: everything the dashboard shows (catalogue + live switches, key status, tokens).
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { sql, send, handle, requireAdmin } from './_lib/server.js';
import { loadState, decide, catalogue, LEVELS } from './_lib/state.js';

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  if (req.method !== 'GET') return send(res, 405, { error: 'Method not allowed' });
  const me = await requireAdmin(req, res);
  if (!me) return;
  const st = await loadState();

  const sources = catalogue.sources.map((s) => ({
    ...s, ...decide(st, s.name, s.licence, [s.name]), manual: !!st.src[s.name],
    reason: st.src[s.name]?.reason ?? null, updated_by: st.src[s.name]?.updated_by ?? null, updated_at: st.src[s.name]?.updated_at ?? null,
  }));
  const items = catalogue.items.map((i) => ({
    ...i, ...decide(st, i.name, i.licence, [i.source]), manual: !!st.itm[i.name], reason: st.itm[i.name]?.reason ?? null,
  }));
  const keys = await sql`select provider, last4, set_at, set_by from provider_keys`;
  const kmap = Object.fromEntries(keys.map((k) => [k.provider, k]));
  const providers = catalogue.providers.map((p) => {
    const k = kmap[p.id];
    const sw = p.id === '9jalingo' ? decide(st, '9jalingo', 'yes', ['9jalingo']) : { enabled: true, why: '' };
    return { ...p, configured: !!k, last4: k?.last4 ?? null, set_at: k?.set_at ?? null, set_by: k?.set_by ?? null, enabled: sw.enabled };
  });
  const tokens = await sql`select id, label, prefix, scope, created_at, created_by, last_used, revoked_at
                           from engine_tokens order by revoked_at nulls first, created_at desc`;
  const sessions = await sql`select created_at, last_seen, ip, ua, (id_hash = ${me.sid}) as current
                             from sessions where user_id = ${me.id} and expires_at > now() order by last_seen desc`;
  const recent = await sql`select id, at, actor, action, target from audit order by id desc limit 8`;

  send(res, 200, {
    me: { email: me.email }, policy: st.policy, levels: LEVELS, sources, items, providers,
    languages: catalogue.languages, models: catalogue.models, tokens, sessions, recent, generated: catalogue.generated,
  });
});
