// POST /api/auth?action=login|logout|password   GET /api/auth (who am I)
import type { VercelRequest, VercelResponse } from '@vercel/node';
import {
  sql, send, handle, body, str, sameOrigin, clientIp, newToken, tokenHash, verifyPassword, hashPassword,
  DUMMY_HASH, setSessionCookie, clearSessionCookie, requireAdmin, audit, SESSION_HOURS,
} from './_lib/server.js';

const MAX_FAILS_PER_EMAIL = 5;
const MAX_FAILS_PER_IP = 20;
const WINDOW_MIN = 15;

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  const action = String(req.query.action || '');

  if (req.method === 'GET') {
    const me = await requireAdmin(req, res);
    if (me) send(res, 200, { email: me.email });
    return;
  }
  if (req.method !== 'POST') return send(res, 405, { error: 'Method not allowed' });

  if (action === 'login') {
    if (!sameOrigin(req)) return send(res, 403, { error: 'Request blocked (origin check).' });
    const b = body(req);
    const email = str(b.email, 200).toLowerCase();
    const password = typeof b.password === 'string' ? b.password.slice(0, 200) : '';
    const ip = clientIp(req);
    const kEmail = `email:${email}`;
    const kIp = `ip:${ip}`;

    const [lim] = await sql`
      select count(*) filter (where key = ${kEmail})::int as e, count(*) filter (where key = ${kIp})::int as i
      from login_attempts where not ok and at > now() - make_interval(mins => ${WINDOW_MIN}) and key in (${kEmail}, ${kIp})`;
    if (lim.e >= MAX_FAILS_PER_EMAIL || lim.i >= MAX_FAILS_PER_IP) {
      await audit(email || 'unknown', 'login.locked', null, { ip });
      return send(res, 429, { error: `Too many attempts. Try again in ${WINDOW_MIN} minutes.` });
    }

    const [u] = email ? await sql`select id, email, pw_hash from admin_users where email = ${email}` : [];
    const ok = await verifyPassword(password, (u?.pw_hash as string) || DUMMY_HASH);
    if (!u || !ok || !password) {
      await sql`insert into login_attempts (key, ok) values (${kEmail}, false), (${kIp}, false)`;
      await audit(email || 'unknown', 'login.failed', null, { ip });
      return send(res, 401, { error: 'Email or password is incorrect.' });
    }

    const token = newToken();
    await sql`delete from sessions where expires_at < now()`;
    await sql`insert into sessions (id_hash, user_id, expires_at, ip, ua)
              values (${tokenHash(token)}, ${u.id}, now() + make_interval(hours => ${SESSION_HOURS}), ${ip},
                      ${String(req.headers['user-agent'] || '').slice(0, 200)})`;
    await sql`insert into login_attempts (key, ok) values (${kEmail}, true)`;
    await sql`delete from login_attempts where at < now() - interval '1 day'`;
    await audit(u.email as string, 'login', null, { ip });
    setSessionCookie(res, token);
    return send(res, 200, { email: u.email });
  }

  const me = await requireAdmin(req, res);
  if (!me) return;

  if (action === 'logout') {
    await sql`delete from sessions where id_hash = ${me.sid}`;
    await audit(me.email, 'logout', null);
    clearSessionCookie(res);
    return send(res, 200, { ok: true });
  }

  if (action === 'logout-others') {
    const r = await sql`delete from sessions where user_id = ${me.id} and id_hash <> ${me.sid} returning 1`;
    await audit(me.email, 'sessions.revoked', null, { count: r.length });
    return send(res, 200, { revoked: r.length });
  }

  if (action === 'password') {
    const b = body(req);
    const current = typeof b.current === 'string' ? b.current : '';
    const next = typeof b.next === 'string' ? b.next : '';
    const [u] = await sql`select pw_hash from admin_users where id = ${me.id}`;
    if (!(await verifyPassword(current, u.pw_hash as string))) {
      await audit(me.email, 'password.change_failed', null);
      return send(res, 400, { error: 'Current password is incorrect.' });
    }
    if (next.length < 14 || next.length > 200 || !/[a-z]/.test(next) || !/[A-Z]/.test(next) || !/[0-9]/.test(next)) {
      return send(res, 400, { error: 'Use at least 14 characters with upper case, lower case and a number.' });
    }
    await sql`update admin_users set pw_hash = ${await hashPassword(next)}, pw_changed_at = now() where id = ${me.id}`;
    await sql`delete from sessions where user_id = ${me.id} and id_hash <> ${me.sid}`;
    await audit(me.email, 'password.changed', null);
    return send(res, 200, { ok: true });
  }

  send(res, 400, { error: 'Unknown action' });
});
