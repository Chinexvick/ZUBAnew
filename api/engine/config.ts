// GET /api/engine/config   Authorization: Bearer nuru_eng_...
// The Nuru engine (Colab, servers) pulls the live switches here, so dashboard changes reach the AI.
// Tokens with scope "switches+keys" also receive the provider API keys, decrypted, as env-style names.
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { sql, send, handle, tokenHash, unseal, audit, clientIp } from '../_lib/server.js';
import { loadState, engineConfig, catalogue } from '../_lib/state.js';

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  if (req.method !== 'GET') return send(res, 405, { error: 'Method not allowed' });
  const m = /^Bearer (nuru_eng_[A-Za-z0-9_-]{43})$/.exec(String(req.headers.authorization || ''));
  if (!m) return send(res, 401, { error: 'Engine token required.' });
  const [t] = await sql`update engine_tokens set last_used = now()
                        where token_hash = ${tokenHash(m[1])} and revoked_at is null returning id, label, scope`;
  if (!t) return send(res, 401, { error: 'Engine token not valid.' });

  const cfg: Record<string, unknown> = engineConfig(await loadState());
  if (t.scope === 'switches+keys') {
    const rows = await sql`select provider, ciphertext from provider_keys`;
    const env: Record<string, string> = {};
    for (const r of rows) {
      const p = catalogue.providers.find((x) => x.id === r.provider);
      if (p) env[p.env] = unseal(r.provider as string, r.ciphertext as string);
    }
    cfg.keys = env;
    await audit(`engine:${t.label}`, 'keys.pulled', `token:${t.id}`, { providers: Object.keys(env), ip: clientIp(req) });
  }
  send(res, 200, cfg);
});
