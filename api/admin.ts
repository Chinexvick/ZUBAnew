// POST /api/admin?action=...   Admin-only changes. Each one is checked, applied and written to the audit log.
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { sql, send, handle, requireRole, body, str, audit, seal, newToken, tokenHash } from './_lib/server.js';
import { catalogue, LEVELS } from './_lib/state.js';
import { computeGates } from './_lib/gates.js';

const SOURCES = new Set<string>(catalogue.sources.map((s) => s.name));
const PROVIDERS = new Set<string>(catalogue.providers.map((p) => p.id));
const LANGS = new Set<string>(catalogue.languages.map((l) => l.code));
const TASKS = ['detect', 'restore', 'tts', 'asr', 'translate'] as const;
const MODES = ['fast', 'balanced', 'high_accuracy'];
const ROUTE_ENGINES = new Set(['nuru', ...catalogue.providers.map((p) => p.id)]);
const JOB_KINDS = ['voice', 'restore', 'langid', 'asr', 'translate', 'eval', 'data'];

// feature switches: name -> [type, min, max]
const FEATURES: Record<string, ['bool'] | ['num', number, number]> = {
  api_public: ['bool'], waitlist_open: ['bool'], app_voice: ['bool'], app_text_ai: ['bool'], maintenance: ['bool'],
  store_user_audio: ['bool'], safety_filter: ['bool'], show_engine_names: ['bool'],
  rate_limit_per_min: ['num', 1, 10000], max_text_chars: ['num', 50, 20000], log_retention_days: ['num', 1, 365],
  min_reviewers: ['num', 1, 10], review_pass_rate: ['num', 0.5, 1], voice_min_mos: ['num', 1, 5],
  eval_min_restore: ['num', 0.5, 1], eval_min_detect: ['num', 0.5, 1], eval_min_asr_wer: ['num', 0.01, 1],
};

async function itemKnown(name: string): Promise<boolean> {
  if (name.startsWith('provider:')) return PROVIDERS.has(name.slice(9));
  if (name.startsWith('voice:')) return (await sql`select 1 from voices where name = ${name.slice(6)}`).length > 0;
  return catalogue.items.some((i) => i.name === name);
}

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  if (req.method !== 'POST') return send(res, 405, { error: 'Method not allowed' });
  const me = await requireRole(req, res, ['admin']);
  if (!me) return;
  const b = body(req);
  const action = String(req.query.action || '');
  const reason = str(b.reason, 300);
  const ok = (extra: Record<string, unknown> = {}) => send(res, 200, { ok: true, ...extra });
  const bad = (msg: string) => send(res, 400, { error: msg });

  switch (action) {
    /* ---------------- data policy & switches ---------------- */
    case 'policy': {
      const level = str(b.level, 20);
      if (!(level in LEVELS)) return bad('Unknown policy level.');
      if (!reason) return bad('Please give a reason.');
      const [old] = await sql`select value from settings where key = 'policy'`;
      await sql`insert into settings (key, value) values ('policy', ${JSON.stringify(level)}::jsonb)
                on conflict (key) do update set value = excluded.value, updated_at = now()`;
      await audit(me.email, 'policy.changed', 'policy', { from: old?.value ?? null, to: level, reason });
      return ok();
    }
    case 'switch': {
      const kind = str(b.kind, 10);
      const name = str(b.name, 120);
      const known = kind === 'source' ? SOURCES.has(name) : kind === 'item' ? await itemKnown(name) : false;
      if (!known) return bad('Unknown source or item.');
      if (!reason) return bad('Please give a reason.');
      if (b.enabled === null) {
        await sql`delete from switches where kind = ${kind} and name = ${name}`;
        await audit(me.email, 'switch.cleared', `${kind}:${name}`, { reason });
      } else if (typeof b.enabled === 'boolean') {
        await sql`insert into switches (kind, name, enabled, reason, updated_by) values (${kind}, ${name}, ${b.enabled}, ${reason}, ${me.email})
                  on conflict (kind, name) do update set enabled = excluded.enabled, reason = excluded.reason, updated_by = excluded.updated_by, updated_at = now()`;
        await audit(me.email, b.enabled ? 'switch.on' : 'switch.off', `${kind}:${name}`, { reason });
      } else return bad('enabled must be true, false or null.');
      return ok();
    }

    /* ---------------- app & API feature switches ---------------- */
    case 'features': {
      const patch = (b.patch || {}) as Record<string, unknown>;
      const clean: Record<string, unknown> = {};
      for (const [k, v] of Object.entries(patch)) {
        const spec = FEATURES[k];
        if (!spec) return bad(`Unknown setting ${k}.`);
        if (spec[0] === 'bool') {
          if (typeof v !== 'boolean') return bad(`${k} must be on or off.`);
          clean[k] = v;
        } else {
          const n = Number(v);
          if (!Number.isFinite(n) || n < spec[1] || n > spec[2]) return bad(`${k} must be between ${spec[1]} and ${spec[2]}.`);
          clean[k] = n;
        }
      }
      if (!Object.keys(clean).length) return bad('Nothing to change.');
      await sql`update settings set value = value || ${JSON.stringify(clean)}::jsonb, updated_at = now() where key = 'features'`;
      await audit(me.email, 'features.changed', 'features', clean);
      return ok();
    }

    /* ---------------- routing ---------------- */
    case 'routing': {
      const r = (b.routing || {}) as Record<string, any>;
      const out: Record<string, unknown> = {};
      for (const t of TASKS) {
        const x = r[t];
        if (!x) return bad(`Missing routing for ${t}.`);
        if (!MODES.includes(x.mode)) return bad(`Bad mode for ${t}.`);
        const dl = Number(x.deadline_ms);
        if (!(dl >= 100 && dl <= 60000)) return bad(`Deadline for ${t} must be 100–60000 ms.`);
        const order = Array.isArray(x.order) ? x.order.filter((e: unknown) => typeof e === 'string' && ROUTE_ENGINES.has(e)) : [];
        if (!order.length) return bad(`${t} needs at least one engine.`);
        out[t] = { mode: x.mode, deadline_ms: dl, order: [...new Set(order)] };
      }
      const num = (k: string, lo: number, hi: number) => {
        const n = Number(r[k]);
        if (!(n >= lo && n <= hi)) throw new Error(`bad ${k}`);
        out[k] = n;
      };
      try {
        num('second_opinion_below', 0, 1); num('primary_share', 0.1, 0.95); num('disagreement_penalty', 0, 1);
        num('breaker_failures', 1, 20); num('breaker_cooldown_s', 5, 3600);
      } catch (e) {
        return bad((e as Error).message.replace('bad ', 'Bad value for '));
      }
      await sql`update settings set value = ${JSON.stringify(out)}::jsonb, updated_at = now() where key = 'routing'`;
      await audit(me.email, 'routing.changed', 'routing', out);
      return ok();
    }

    /* ---------------- languages ---------------- */
    case 'lang': {
      const code = str(b.code, 20);
      if (!LANGS.has(code)) return bad('Unknown language.');
      const p = (b.patch || {}) as Record<string, unknown>;
      const [cur] = await sql`select * from lang_settings where code = ${code}`;
      const next = {
        live: typeof p.live === 'boolean' ? p.live : cur?.live ?? false,
        voice_enabled: typeof p.voice_enabled === 'boolean' ? p.voice_enabled : cur?.voice_enabled ?? true,
        default_voice: p.default_voice === null ? null : typeof p.default_voice === 'string' ? p.default_voice : cur?.default_voice ?? null,
        min_review_accuracy: p.min_review_accuracy !== undefined ? Number(p.min_review_accuracy) : cur?.min_review_accuracy ?? 0.9,
        notes: typeof p.notes === 'string' ? p.notes.slice(0, 1000) : cur?.notes ?? '',
      };
      if (!(next.min_review_accuracy >= 0.5 && next.min_review_accuracy <= 1)) return bad('Review accuracy must be 50–100%.');
      if (next.default_voice && !(await sql`select 1 from voices where name = ${next.default_voice} and language = ${code}`).length)
        return bad('That voice is not a voice for this language.');
      await sql`insert into lang_settings (code, live, voice_enabled, default_voice, min_review_accuracy, notes, updated_by)
                values (${code}, ${next.live}, ${next.voice_enabled}, ${next.default_voice}, ${next.min_review_accuracy}, ${next.notes}, ${me.email})
                on conflict (code) do update set live = excluded.live, voice_enabled = excluded.voice_enabled, default_voice = excluded.default_voice,
                  min_review_accuracy = excluded.min_review_accuracy, notes = excluded.notes, updated_by = excluded.updated_by, updated_at = now()`;
      await audit(me.email, 'language.changed', `lang:${code}`, p);
      return ok();
    }

    /* ---------------- voices ---------------- */
    case 'voice': {
      const name = str(b.name, 120);
      const status = str(b.status, 20);
      if (!['planned', 'training', 'trained', 'in_review', 'live', 'retired'].includes(status)) return bad('Unknown status.');
      const r = await sql`update voices set status = ${status}, updated_at = now() where name = ${name} returning language`;
      if (!r.length) return bad('Unknown voice.');
      await audit(me.email, 'voice.status', `voice:${name}`, { status });
      return ok();
    }

    /* ---------------- models & release gates ---------------- */
    case 'gate': {
      const model = str(b.model, 120);
      const passed = b.passed === true;
      const note = str(b.note, 500);
      if (Number(b.gate) !== 4) return bad('Only the safety gate is decided by hand; the others are measured.');
      if (!note) return bad('Describe what was checked.');
      const r = await sql`insert into gates (model, gate, passed, evidence, decided_by) values (${model}, 4, ${passed}, ${JSON.stringify({ note })}::jsonb, ${me.email})
                          on conflict (model, gate) do update set passed = excluded.passed, evidence = excluded.evidence, decided_by = excluded.decided_by, decided_at = now()
                          returning 1`.catch(() => []);
      if (!r.length) return bad('Unknown model.');
      await audit(me.email, passed ? 'gate.passed' : 'gate.failed', `model:${model}`, { gate: 4, note });
      return ok();
    }
    case 'approve': {
      const model = str(b.model, 120);
      const [m] = await sql`select proposed_by from models where name = ${model}`;
      if (!m) return bad('Unknown model.');
      if (m.proposed_by === me.email) return bad('You proposed this model, so you cannot approve it.');
      await sql`insert into approvals (model, user_id, note) values (${model}, ${me.id}, ${str(b.note, 300)}) on conflict do nothing`;
      await audit(me.email, 'model.approved', `model:${model}`, { note: str(b.note, 300) });
      return ok();
    }
    case 'promote': {
      const model = str(b.model, 120);
      const [g] = await computeGates([model]);
      if (!g) return bad('Unknown model.');
      if (!g.all_passed) return bad(`Not all gates have passed: ${g.gates.filter((x) => !x.passed).map((x) => x.name).join(', ')}.`);
      const prev = await sql`update models set status = 'retired' where task = ${g.task} and language = ${g.language} and status = 'live' and name <> ${model} returning name`;
      await sql`update models set status = 'live', live_at = now() where name = ${model}`;
      await audit(me.email, 'model.promoted', `model:${model}`, { replaced: prev.map((p) => p.name) });
      return ok();
    }
    case 'rollback': {
      const model = str(b.model, 120);
      const [m] = await sql`update models set status = 'candidate', live_at = null where name = ${model} and status = 'live' returning task, language`;
      if (!m) return bad('That model is not live.');
      const [back] = await sql`update models set status = 'live', live_at = now() where name = (
                                 select name from models where task = ${m.task} and language = ${m.language} and status = 'retired' and name <> ${model}
                                 order by live_at desc nulls last limit 1) returning name`;
      await audit(me.email, 'model.rolled_back', `model:${model}`, { restored: back?.name ?? null, reason });
      return ok({ restored: back?.name ?? null });
    }
    case 'reject': {
      const model = str(b.model, 120);
      if (!reason) return bad('Please give a reason.');
      await sql`update models set status = 'rejected' where name = ${model} and status <> 'live'`;
      await audit(me.email, 'model.rejected', `model:${model}`, { reason });
      return ok();
    }

    /* ---------------- training jobs ---------------- */
    case 'job.create': {
      const kind = str(b.kind, 20);
      const language = str(b.language, 20) || null;
      const title = str(b.title, 200);
      if (!JOB_KINDS.includes(kind)) return bad('Unknown job type.');
      if (language && !LANGS.has(language)) return bad('Unknown language.');
      if (!title) return bad('Give the job a short title.');
      const params = typeof b.params === 'object' && b.params ? b.params : {};
      if (JSON.stringify(params).length > 4000) return bad('Settings are too long.');
      const pr = Math.min(9, Math.max(1, Number(b.priority) || 5));
      const [j] = await sql`insert into jobs (kind, language, title, params, priority, created_by)
                            values (${kind}, ${language}, ${title}, ${JSON.stringify(params)}::jsonb, ${pr}, ${me.email}) returning id`;
      await audit(me.email, 'job.created', `job:${j.id}`, { kind, language, title });
      return ok({ id: j.id });
    }
    case 'job.cancel': {
      const id = Number(b.id);
      const r = await sql`update jobs set status = 'cancelled', finished_at = now() where id = ${id} and status in ('queued','running') returning 1`;
      if (!r.length) return bad('That job is not queued or running.');
      await audit(me.email, 'job.cancelled', `job:${id}`, {});
      return ok();
    }
    case 'job.retry': {
      const id = Number(b.id);
      const r = await sql`update jobs set status = 'queued', progress = 0, started_at = null, finished_at = null, worker = null,
                          log = log || E'\\n--- retried by admin ---\\n' where id = ${id} and status in ('failed','cancelled') returning 1`;
      if (!r.length) return bad('Only failed or cancelled jobs can be retried.');
      await audit(me.email, 'job.retried', `job:${id}`, {});
      return ok();
    }

    /* ---------------- team & reviewers ---------------- */
    case 'team.invite': {
      const email = str(b.email, 200).toLowerCase();
      const name = str(b.name, 100);
      const role = str(b.role, 20);
      const langs = Array.isArray(b.languages) ? (b.languages as unknown[]).map(String).filter((c) => LANGS.has(c)).slice(0, 30) : [];
      const native = Array.isArray(b.native_of) ? (b.native_of as unknown[]).map(String).filter((c) => LANGS.has(c)).slice(0, 10) : [];
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return bad('Enter a valid email.');
      if (!['admin', 'reviewer', 'viewer'].includes(role)) return bad('Pick a role.');
      if (role === 'reviewer' && !langs.length) return bad('Pick at least one language for this reviewer.');
      const token = newToken(32);
      const r = await sql`insert into admin_users (email, name, role, languages, native_of, invited_by, setup_hash, setup_expires)
                          values (${email}, ${name}, ${role}, ${langs}, ${native}, ${me.email}, ${tokenHash(token)}, now() + interval '7 days')
                          on conflict (email) do nothing returning id`;
      if (!r.length) return bad('Someone with that email is already on the team.');
      await audit(me.email, 'team.invited', `user:${r[0].id}`, { email, role, languages: langs, native_of: native });
      return ok({ token });
    }
    case 'team.update': {
      const id = Number(b.id);
      if (id === me.id && (b.role !== undefined || b.active === false)) return bad('You cannot change your own role or turn yourself off.');
      const [u] = await sql`select * from admin_users where id = ${id}`;
      if (!u) return bad('Unknown person.');
      const role = b.role === undefined ? u.role : str(b.role, 20);
      if (!['admin', 'reviewer', 'viewer'].includes(role as string)) return bad('Pick a role.');
      const langs = Array.isArray(b.languages) ? (b.languages as unknown[]).map(String).filter((c) => LANGS.has(c)) : u.languages;
      const native = Array.isArray(b.native_of) ? (b.native_of as unknown[]).map(String).filter((c) => LANGS.has(c)) : u.native_of;
      const active = typeof b.active === 'boolean' ? b.active : u.active;
      if (u.role === 'admin' && (role !== 'admin' || !active)) {
        const [c] = await sql`select count(*)::int as n from admin_users where role = 'admin' and active and id <> ${id}`;
        if (c.n < 1) return bad('There must always be at least one active admin.');
      }
      await sql`update admin_users set role = ${role}, languages = ${langs}, native_of = ${native}, active = ${active} where id = ${id}`;
      if (!active) await sql`delete from sessions where user_id = ${id}`;
      await audit(me.email, 'team.updated', `user:${id}`, { role, languages: langs, native_of: native, active });
      return ok();
    }
    case 'team.reset': {
      const id = Number(b.id);
      if (id === me.id) return bad('Use Account & security to change your own password.');
      const token = newToken(32);
      const r = await sql`update admin_users set pw_hash = null, totp_enabled = false, totp_secret = null, setup_hash = ${tokenHash(token)},
                          setup_expires = now() + interval '7 days' where id = ${id} returning email`;
      if (!r.length) return bad('Unknown person.');
      await sql`delete from sessions where user_id = ${id}`;
      await audit(me.email, 'team.reset', `user:${id}`, {});
      return ok({ token });
    }

    /* ---------------- review items ---------------- */
    case 'review.create': {
      const kind = str(b.kind, 20);
      const language = str(b.language, 20);
      if (!['restore', 'translation'].includes(kind)) return bad('From the dashboard you can add text checks; audio comes from the engine.');
      if (!LANGS.has(language)) return bad('Unknown language.');
      const prompt = str(b.prompt, 2000), output = str(b.output, 2000);
      if (!prompt || !output) return bad('Fill in both the source text and the AI output.');
      const [r] = await sql`insert into review_items (kind, language, model, prompt, output, reference, created_by)
                            values (${kind}, ${language}, ${str(b.model, 120) || null}, ${prompt}, ${output}, ${str(b.reference, 2000) || null}, ${me.email}) returning id`;
      await audit(me.email, 'review.created', `review:${r.id}`, { kind, language });
      return ok({ id: r.id });
    }
    case 'review.archive': {
      const lang = str(b.language, 20);
      const r = await sql`update review_items set status = 'archived' where language = ${lang} and status = 'open' returning 1`;
      await audit(me.email, 'review.archived', `lang:${lang}`, { count: r.length, reason });
      return ok({ archived: r.length });
    }

    /* ---------------- API keys & engine tokens ---------------- */
    case 'key.set': {
      const provider = str(b.provider, 40);
      const key = typeof b.key === 'string' ? b.key.trim() : '';
      if (!PROVIDERS.has(provider)) return bad('Unknown provider.');
      if (key.length < 8 || key.length > 4000 || /\s/.test(key)) return bad('That does not look like an API key.');
      await sql`insert into provider_keys (provider, ciphertext, last4, set_by) values (${provider}, ${seal(provider, key)}, ${key.slice(-4)}, ${me.email})
                on conflict (provider) do update set ciphertext = excluded.ciphertext, last4 = excluded.last4, set_at = now(), set_by = excluded.set_by`;
      await audit(me.email, 'key.set', provider, { last4: key.slice(-4) });
      return ok({ last4: key.slice(-4) });
    }
    case 'key.delete': {
      const provider = str(b.provider, 40);
      if (!PROVIDERS.has(provider)) return bad('Unknown provider.');
      await sql`delete from provider_keys where provider = ${provider}`;
      await audit(me.email, 'key.deleted', provider, {});
      return ok();
    }
    case 'token.create': {
      const label = str(b.label, 80);
      const scope = str(b.scope, 20) === 'switches+keys' ? 'switches+keys' : 'switches';
      if (!label) return bad('Give the token a name, e.g. "Colab GPU".');
      const token = `nuru_eng_${newToken(32)}`;
      const [row] = await sql`insert into engine_tokens (label, token_hash, prefix, scope, created_by)
                              values (${label}, ${tokenHash(token)}, ${token.slice(0, 13)}, ${scope}, ${me.email}) returning id`;
      await audit(me.email, 'token.created', `token:${row.id}`, { label, scope });
      return ok({ token, id: row.id });
    }
    case 'token.revoke': {
      const id = Number(b.id);
      if (!Number.isInteger(id)) return bad('Bad token id.');
      await sql`update engine_tokens set revoked_at = now() where id = ${id} and revoked_at is null`;
      await audit(me.email, 'token.revoked', `token:${id}`, {});
      return ok();
    }
  }
  bad('Unknown action');
});
