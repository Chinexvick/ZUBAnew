// Engine API (Colab, servers). Authorization: Bearer nuru_eng_...
//   GET  ?action=config        policy, switches, routing, features, languages, default voices, models (+ keys if allowed)
//   POST ?action=heartbeat     {version, gpu, host, note}
//   POST ?action=job-next      claims the highest-priority queued job
//   POST ?action=job-update    {id, progress?, log?, status?, metrics?}
//   POST ?action=review-items  {items:[{kind, language, model?, voice?, prompt, output, reference?, audio_b64?, audio_mime?, needed?}]}
//   POST ?action=model         {name, task, language, metric, value, sources, version?}
//   POST ?action=voice         {name, language, speaker, source, licence, minutes, status, sample_b64?, sample_mime?, metrics?}
//   POST ?action=gates         {model, results:[{gate 1|3|5, passed, reasons, evidence}]}  engine-computed gates
// /api/engine/config is rewritten here (older engine clients).
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { sql, send, handle, tokenHash, unseal, audit, clientIp, body, str } from './_lib/server.js';
import { loadState, engineConfig, catalogue } from './_lib/state.js';
import { features } from './_lib/gates.js';

const LANGS = new Set<string>(catalogue.languages.map((l) => l.code));
const MAX_AUDIO_B64 = 1_400_000; // ~1 MB of audio per item

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  const m = /^Bearer (nuru_eng_[A-Za-z0-9_-]{43})$/.exec(String(req.headers.authorization || ''));
  if (!m) return send(res, 401, { error: 'Engine token required.' });
  const [t] = await sql`update engine_tokens set last_used = now() where token_hash = ${tokenHash(m[1])} and revoked_at is null
                        and (expires_at is null or expires_at > now()) returning id, label, scope`;
  if (!t) return send(res, 401, { error: 'Engine token not valid.' });
  const actor = `engine:${t.label}`;
  const action = String(req.query.action || 'config');
  const b = req.method === 'POST' ? body(req) : {};

  if (req.method === 'GET' && action === 'config') {
    const st = await loadState();
    const cfg: Record<string, unknown> = engineConfig(st);
    const [routing] = await sql`select value from settings where key = 'routing'`;
    const langs = await sql`select code, live, voice_enabled, default_voice, numbers from lang_settings`;
    const models = await sql`select name, task, language, status from models`;
    const [eng] = await sql`select value from settings where key = 'engine'`;
    const clients = await sql`select id::text as id, hash, scope, rate_limit from api_clients where revoked_at is null`;
    Object.assign(cfg, { features: await features(), routing: routing?.value ?? {}, languages: langs, models,
                         engine: eng?.value ?? {}, api_clients: clients });
    if (t.scope === 'switches+keys' || t.scope === 'app') {
      // engine tokens never receive app-only keys (payments, ID checks, photos); app tokens get only app keys
      const rows = await sql`select provider, ciphertext from provider_keys`;
      const env: Record<string, string> = {};
      for (const r of rows) {
        const p = catalogue.providers.find((x) => x.id === r.provider);
        const tasks = (p?.tasks || []) as readonly string[];
        const appOnly = tasks.length === 1 && tasks[0] === 'app';
        if (t.scope === 'switches+keys' && appOnly) continue;
        if (t.scope === 'app' && !tasks.includes('app')) continue;
        const off = st.itm[`provider:${r.provider}`]?.enabled === false;
        if (p && !off) env[p.env] = unseal(r.provider as string, r.ciphertext as string);
      }
      cfg.keys = env;
      await audit(actor, 'keys.pulled', `token:${t.id}`, { providers: Object.keys(env), ip: clientIp(req) });
    }
    return send(res, 200, cfg);
  }
  if (req.method !== 'POST') return send(res, 405, { error: 'Method not allowed' });

  switch (action) {
    case 'heartbeat': {
      const rawSec = b.security && typeof b.security === 'object' ? JSON.stringify(b.security) : '';
      const sec = rawSec && rawSec.length <= 4000 ? b.security : rawSec ? { note: 'security report too large' } : null;
      const info = { version: str(b.version, 40), gpu: str(b.gpu, 80), host: str(b.host, 80), note: str(b.note, 200), ip: clientIp(req), security: sec };
      await sql`insert into engine_heartbeat (token_id, info) values (${t.id}, ${JSON.stringify(info)}::jsonb)
                on conflict (token_id) do update set at = now(), info = excluded.info`;
      return send(res, 200, { ok: true });
    }
    case 'job-next': {
      const kinds = Array.isArray(b.kinds) ? (b.kinds as unknown[]).map(String) : null;
      const [j] = await sql`update jobs set status = 'running', started_at = now(), worker = ${t.label}
                            where id = (select id from jobs where status = 'queued' and (${kinds}::text[] is null or kind = any(${kinds}::text[]))
                                        order by priority asc, created_at asc limit 1 for update skip locked)
                            returning id, kind, language, title, params`;
      if (j) await audit(actor, 'job.started', `job:${j.id}`, { kind: j.kind, language: j.language });
      return send(res, 200, { job: j ?? null });
    }
    case 'job-update': {
      const id = Number(b.id);
      const [j] = await sql`select status, worker from jobs where id = ${id}`;
      if (!j) return send(res, 404, { error: 'No such job.' });
      if (j.status === 'cancelled') return send(res, 409, { error: 'cancelled', cancelled: true });
      const status = str(b.status, 20);
      if (status && !['running', 'done', 'failed'].includes(status)) return send(res, 400, { error: 'Bad status.' });
      const progress = b.progress === undefined ? null : Math.max(0, Math.min(1, Number(b.progress)));
      const log = str(b.log, 4000);
      const metrics = b.metrics && typeof b.metrics === 'object' ? JSON.stringify(b.metrics).slice(0, 8000) : null;
      await sql`update jobs set progress = coalesce(${progress}, progress), status = coalesce(nullif(${status}, ''), status),
                  log = right(log || ${log ? log + '\n' : ''}, 60000), metrics = coalesce(${metrics}::jsonb, metrics),
                  finished_at = case when ${status} in ('done','failed') then now() else finished_at end
                where id = ${id}`;
      if (status === 'done' || status === 'failed') await audit(actor, `job.${status}`, `job:${id}`, {});
      return send(res, 200, { ok: true });
    }
    case 'review-items': {
      const items = Array.isArray(b.items) ? (b.items as Record<string, unknown>[]).slice(0, 50) : [];
      let n = 0;
      for (const it of items) {
        const kind = str(it.kind, 20), language = str(it.language, 20);
        if (!['restore', 'voice', 'clip', 'translation', 'numbers'].includes(kind) || !LANGS.has(language)) continue;
        const audio = typeof it.audio_b64 === 'string' && it.audio_b64.length <= MAX_AUDIO_B64 && /^[A-Za-z0-9+/=]+$/.test(it.audio_b64) ? it.audio_b64 : null;
        const mime = ['audio/mpeg', 'audio/ogg', 'audio/wav', 'audio/webm', 'audio/mp4'].includes(str(it.audio_mime, 30)) ? str(it.audio_mime, 30) : null;
        if ((kind === 'voice' || kind === 'clip') && !audio) continue;
        await sql`insert into review_items (kind, language, model, voice, prompt, output, reference, audio_b64, audio_mime, needed, created_by)
                  values (${kind}, ${language}, ${str(it.model, 120) || null}, ${str(it.voice, 120) || null}, ${str(it.prompt, 2000)}, ${str(it.output, 2000)},
                          ${str(it.reference, 2000) || null}, ${audio}, ${audio ? mime || 'audio/mpeg' : null}, ${Math.min(5, Math.max(1, Number(it.needed) || 2))}, ${actor})`;
        n++;
      }
      await audit(actor, 'review.uploaded', null, { count: n });
      return send(res, 200, { added: n });
    }
    case 'model': {
      const name = str(b.name, 120), task = str(b.task, 20), language = str(b.language, 20);
      if (!name || !['detect', 'restore', 'tts', 'asr', 'translate'].includes(task)) return send(res, 400, { error: 'Bad model.' });
      const sources = Array.isArray(b.sources) ? (b.sources as unknown[]).map(String).slice(0, 20) : [];
      const value = b.value === undefined || b.value === null ? null : Number(b.value);
      await sql`insert into models (name, task, language, version, metric, value, metrics, proposed_by)
                values (${name}, ${task}, ${language}, ${str(b.version, 20) || 'v1'}, ${str(b.metric, 60)}, ${value},
                        ${JSON.stringify({ ...(typeof b.metrics === 'object' && b.metrics ? b.metrics : {}), sources })}::jsonb, ${actor})
                on conflict (name) do update set metric = excluded.metric, value = excluded.value, metrics = excluded.metrics, version = excluded.version`;
      await audit(actor, 'model.registered', `model:${name}`, { task, language, value });
      return send(res, 200, { ok: true });
    }
    case 'gates': {
      const model = str(b.model, 120);
      const results = Array.isArray(b.results) ? (b.results as Record<string, any>[]).slice(0, 5) : [];
      if (!(await sql`select 1 from models where name = ${model}`).length) return send(res, 404, { error: 'Unknown model; register it first.' });
      let n = 0;
      for (const r of results) {
        const g = Number(r.gate);
        if (![1, 3, 5].includes(g)) continue;            // 2 and 4 are decided by people in the dashboard
        const reasons = Array.isArray(r.reasons) ? r.reasons.map((x: unknown) => String(x).slice(0, 300)).slice(0, 20) : [];
        const evidence = JSON.stringify(r.evidence && typeof r.evidence === 'object' ? r.evidence : {}).slice(0, 8000);
        await sql`insert into engine_gates (model, gate, passed, reasons, evidence, reported_by)
                  values (${model}, ${g}, ${r.passed === true && reasons.length === 0}, ${JSON.stringify(reasons)}::jsonb, ${evidence}::jsonb, ${actor})
                  on conflict (model, gate) do update set passed = excluded.passed, reasons = excluded.reasons, evidence = excluded.evidence,
                    reported_by = excluded.reported_by, at = now()`;
        n++;
      }
      await audit(actor, 'gates.reported', `model:${model}`, { gates: results.map((r) => [r.gate, r.passed]) });
      return send(res, 200, { saved: n });
    }
    case 'voice': {
      const name = str(b.name, 120), language = str(b.language, 20);
      if (!name || !LANGS.has(language)) return send(res, 400, { error: 'Bad voice.' });
      const sample = typeof b.sample_b64 === 'string' && b.sample_b64.length <= MAX_AUDIO_B64 ? b.sample_b64 : null;
      const status = ['planned', 'training', 'trained', 'in_review'].includes(str(b.status, 20)) ? str(b.status, 20) : 'trained';
      await sql`insert into voices (name, language, speaker, source, licence, minutes, status, sample_b64, sample_mime, metrics)
                values (${name}, ${language}, ${str(b.speaker, 80)}, ${str(b.source, 80)}, ${str(b.licence, 20) || 'review'}, ${Number(b.minutes) || 0},
                        ${status}, ${sample}, ${sample ? str(b.sample_mime, 30) || 'audio/mpeg' : null}, ${JSON.stringify(b.metrics || {})}::jsonb)
                on conflict (name) do update set status = excluded.status, minutes = excluded.minutes, metrics = excluded.metrics,
                  sample_b64 = coalesce(excluded.sample_b64, voices.sample_b64), sample_mime = coalesce(excluded.sample_mime, voices.sample_mime), updated_at = now()`;
      await audit(actor, 'voice.registered', `voice:${name}`, { language, status });
      return send(res, 200, { ok: true });
    }
  }
  send(res, 400, { error: 'Unknown action' });
});
