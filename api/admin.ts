// POST /api/admin?action=...   Every change needs a reason and lands in the hash-chained audit log.
//   policy         {level}
//   switch         {kind: source|item, name, enabled: true|false|null (null = back to policy), reason}
//   key.set        {provider, key}          stored AES-256-GCM encrypted; never returned
//   key.delete     {provider}
//   token.create   {label, scope}           engine token, shown once
//   token.revoke   {id}
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { sql, send, handle, requireAdmin, body, str, audit, seal, newToken, tokenHash } from './_lib/server.js';
import { catalogue, LEVELS } from './_lib/state.js';

const SOURCES = new Set<string>(catalogue.sources.map((s) => s.name));
const ITEMS = new Set<string>(catalogue.items.map((i) => i.name));
const PROVIDERS = new Set<string>(catalogue.providers.map((p) => p.id));

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  if (req.method !== 'POST') return send(res, 405, { error: 'Method not allowed' });
  const me = await requireAdmin(req, res);
  if (!me) return;
  const b = body(req);
  const action = String(req.query.action || '');
  const reason = str(b.reason, 300);

  if (action === 'policy') {
    const level = str(b.level, 20);
    if (!(level in LEVELS)) return send(res, 400, { error: 'Unknown policy level.' });
    if (!reason) return send(res, 400, { error: 'Please give a reason.' });
    const [old] = await sql`select value from settings where key = 'policy'`;
    await sql`insert into settings (key, value) values ('policy', ${JSON.stringify(level)}::jsonb)
              on conflict (key) do update set value = excluded.value, updated_at = now()`;
    await audit(me.email, 'policy.changed', 'policy', { from: old?.value ?? null, to: level, reason });
    return send(res, 200, { ok: true });
  }

  if (action === 'switch') {
    const kind = str(b.kind, 10);
    const name = str(b.name, 120);
    const known = kind === 'source' ? SOURCES.has(name) : kind === 'item' ? ITEMS.has(name) : false;
    if (!known) return send(res, 400, { error: 'Unknown source or item.' });
    if (!reason) return send(res, 400, { error: 'Please give a reason.' });
    if (b.enabled === null) {
      await sql`delete from switches where kind = ${kind} and name = ${name}`;
      await audit(me.email, 'switch.cleared', `${kind}:${name}`, { reason });
    } else if (typeof b.enabled === 'boolean') {
      await sql`insert into switches (kind, name, enabled, reason, updated_by) values (${kind}, ${name}, ${b.enabled}, ${reason}, ${me.email})
                on conflict (kind, name) do update set enabled = excluded.enabled, reason = excluded.reason,
                  updated_by = excluded.updated_by, updated_at = now()`;
      await audit(me.email, b.enabled ? 'switch.on' : 'switch.off', `${kind}:${name}`, { reason });
    } else return send(res, 400, { error: 'enabled must be true, false or null.' });
    return send(res, 200, { ok: true });
  }

  if (action === 'key.set') {
    const provider = str(b.provider, 40);
    const key = typeof b.key === 'string' ? b.key.trim() : '';
    if (!PROVIDERS.has(provider)) return send(res, 400, { error: 'Unknown provider.' });
    if (key.length < 8 || key.length > 4000 || /\s/.test(key)) return send(res, 400, { error: 'That does not look like an API key.' });
    await sql`insert into provider_keys (provider, ciphertext, last4, set_by) values (${provider}, ${seal(provider, key)}, ${key.slice(-4)}, ${me.email})
              on conflict (provider) do update set ciphertext = excluded.ciphertext, last4 = excluded.last4, set_at = now(), set_by = excluded.set_by`;
    await audit(me.email, 'key.set', provider, { last4: key.slice(-4) });
    return send(res, 200, { ok: true, last4: key.slice(-4) });
  }

  if (action === 'key.delete') {
    const provider = str(b.provider, 40);
    if (!PROVIDERS.has(provider)) return send(res, 400, { error: 'Unknown provider.' });
    await sql`delete from provider_keys where provider = ${provider}`;
    await audit(me.email, 'key.deleted', provider, {});
    return send(res, 200, { ok: true });
  }

  if (action === 'token.create') {
    const label = str(b.label, 80);
    const scope = str(b.scope, 20) === 'switches+keys' ? 'switches+keys' : 'switches';
    if (!label) return send(res, 400, { error: 'Give the token a name, e.g. "Colab GPU".' });
    const token = `nuru_eng_${newToken(32)}`;
    const [row] = await sql`insert into engine_tokens (label, token_hash, prefix, scope, created_by)
                            values (${label}, ${tokenHash(token)}, ${token.slice(0, 13)}, ${scope}, ${me.email}) returning id`;
    await audit(me.email, 'token.created', `token:${row.id}`, { label, scope });
    return send(res, 200, { token, id: row.id });
  }

  if (action === 'token.revoke') {
    const id = Number(b.id);
    if (!Number.isInteger(id)) return send(res, 400, { error: 'Bad token id.' });
    await sql`update engine_tokens set revoked_at = now() where id = ${id} and revoked_at is null`;
    await audit(me.email, 'token.revoked', `token:${id}`, {});
    return send(res, 200, { ok: true });
  }

  send(res, 400, { error: 'Unknown action' });
});
