// GET /api/audit?before=<id>   newest first, 50 per page.   GET /api/audit?verify=1  re-checks the hash chain.
import type { VercelRequest, VercelResponse } from '@vercel/node';
import crypto from 'node:crypto';
import { sql, send, handle, requireAdmin } from './_lib/server.js';

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  if (req.method !== 'GET') return send(res, 405, { error: 'Method not allowed' });
  const me = await requireAdmin(req, res);
  if (!me) return;

  if (req.query.verify) {
    const rows = await sql`select id, actor, action, target, detail::text as detail, prev_hash, hash,
                             to_char(at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US') as ts from audit order by id`;
    let prev = '0'.repeat(64);
    for (const r of rows) {
      const h = crypto.createHash('sha256')
        .update(`${r.prev_hash}|${r.actor}|${r.action}|${r.target ?? ''}|${r.detail}|${r.ts}`, 'utf8').digest('hex');
      if (r.prev_hash !== prev || h !== r.hash) return send(res, 200, { ok: false, broken_at: r.id, checked: rows.length });
      prev = r.hash as string;
    }
    return send(res, 200, { ok: true, checked: rows.length });
  }

  const before = Number(req.query.before) || 2 ** 53;
  const rows = await sql`select id, at, actor, action, target, detail, hash from audit where id < ${before} order by id desc limit 50`;
  send(res, 200, { rows });
});
