// GET /api/state   Everything the control centre shows. Admins and viewers only (reviewers use /api/review).
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { sql, send, handle, requireRole } from './_lib/server.js';
import { loadState, decide, catalogue, LEVELS } from './_lib/state.js';
import { computeGates, features, releaseRules } from './_lib/gates.js';

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  if (req.method !== 'GET') return send(res, 405, { error: 'Method not allowed' });
  const me = await requireRole(req, res, ['admin', 'viewer']);
  if (!me) return;
  const st = await loadState();

  const sources = catalogue.sources.map((s) => ({
    ...s, ...decide(st, s.name, s.licence, [s.name]), manual: !!st.src[s.name],
    reason: st.src[s.name]?.reason ?? null, updated_by: st.src[s.name]?.updated_by ?? null, updated_at: st.src[s.name]?.updated_at ?? null,
  }));

  const vrows = await sql`select name, language, speaker, source, licence, minutes, status, metrics, updated_at,
                                 (sample_b64 is not null) as has_sample from voices order by language, name`;
  const voices = vrows.map((v) => {
    const key = `voice:${v.name}`;
    return { ...v, key, ...decide(st, key, v.licence as string, [v.source as string]), manual: !!st.itm[key], reason: st.itm[key]?.reason ?? null };
  });

  const keys = await sql`select provider, last4, set_at, set_by from provider_keys`;
  const kmap = Object.fromEntries(keys.map((k) => [k.provider, k]));
  const providers = catalogue.providers.map((p) => {
    const k = kmap[p.id];
    const sw = decide(st, `provider:${p.id}`, 'yes', ['elevenlabs'].includes(p.id) ? [p.id] : []);
    return { ...p, configured: !!k, last4: k?.last4 ?? null, set_at: k?.set_at ?? null, set_by: k?.set_by ?? null,
             enabled: sw.enabled, manual: !!st.itm[`provider:${p.id}`] };
  });

  const [routing] = await sql`select value from settings where key = 'routing'`;
  const langSet = await sql`select * from lang_settings`;
  const models = await computeGates();

  const reviewByLang = await sql`
    select i.language, i.kind, count(*) filter (where i.status = 'open') as open, count(*) filter (where i.status = 'closed') as done,
           count(a.id) as answers, count(distinct a.user_id) as reviewers
    from review_items i left join review_answers a on a.item_id = i.id
    where i.status <> 'archived' group by 1, 2 order by 1, 2`;

  const team = await sql`select id, email, name, role, languages, native_of, active, totp_enabled, created_at, invited_by,
                                (pw_hash is null) as pending, setup_expires,
                                (select max(last_seen) from sessions s where s.user_id = u.id) as last_seen,
                                (select count(*) from review_answers a where a.user_id = u.id) as reviews
                         from admin_users u order by role, created_at`;
  const jobs = await sql`select id, kind, language, title, params, status, progress, metrics, priority, created_by, created_at,
                                started_at, finished_at, worker, right(log, 1500) as log
                         from jobs order by (status in ('queued','running')) desc, created_at desc limit 60`;
  const [engine] = await sql`select value from settings where key = 'engine'`;
  const clients = await sql`select id, label, prefix, scope, rate_limit, created_by, created_at, revoked_at from api_clients
                            order by revoked_at nulls first, created_at desc`;
  const tokens = await sql`select t.id, t.label, t.prefix, t.scope, t.created_at, t.created_by, t.last_used, t.revoked_at, t.expires_at,
                                  h.at as heartbeat_at, h.info as heartbeat
                           from engine_tokens t left join engine_heartbeat h on h.token_id = t.id
                           order by t.revoked_at nulls first, t.created_at desc`;
  const sessions = await sql`select created_at, last_seen, ip, ua, (id_hash = ${me.sid}) as current
                             from sessions where user_id = ${me.id} and expires_at > now() order by last_seen desc`;
  const recent = await sql`select id, at, actor, action, target from audit order by id desc limit 10`;
  const [u] = await sql`select totp_enabled from admin_users where id = ${me.id}`;

  send(res, 200, {
    me: { email: me.email, name: me.name, role: me.role, totp: !!u?.totp_enabled },
    policy: st.policy, levels: LEVELS, features: await features(), routing: routing?.value ?? {},
    release: await releaseRules(), engine: engine?.value ?? {}, clients, numbers: catalogue.numbers, routing_tasks: catalogue.routing_tasks,
    sources, voices, providers, models, team, jobs, tokens, sessions, recent,
    languages: catalogue.languages, lang_settings: langSet, review: reviewByLang, generated: catalogue.generated,
  });
});
