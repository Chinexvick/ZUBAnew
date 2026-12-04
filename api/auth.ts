// GET  /api/auth                         who am I
// GET  /api/auth?action=invite&token=     details of an invitation (no session needed)
// POST /api/auth?action=login             {email, password, code?}
// POST /api/auth?action=setup             {token, password}  accept an invitation
// POST /api/auth?action=logout | logout-others
// POST /api/auth?action=password          {current, next}
// POST /api/auth?action=totp-begin        start 2-step sign-in (returns secret once)
// POST /api/auth?action=totp-enable       {code}
// POST /api/auth?action=totp-disable      {password, code}
import type { VercelRequest, VercelResponse } from '@vercel/node';
import {
  sql, send, handle, body, str, sameOrigin, clientIp, newToken, tokenHash, verifyPassword, hashPassword,
  DUMMY_HASH, setSessionCookie, clearSessionCookie, requireAdmin, audit, SESSION_HOURS,
  newTotpSecret, verifyTotp, seal, unseal,
} from './_lib/server.js';

const MAX_FAILS_PER_EMAIL = 5;
const MAX_FAILS_PER_IP = 20;
const WINDOW_MIN = 15;

function strongEnough(pw: string): string | null {
  if (pw.length < 14 || pw.length > 200 || !/[a-z]/.test(pw) || !/[A-Z]/.test(pw) || !/[0-9]/.test(pw))
    return 'Use at least 14 characters with upper case, lower case and a number.';
  return null;
}

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  const action = String(req.query.action || '');

  if (req.method === 'GET' && action === 'invite') {
    const t = str(req.query.token, 100);
    const [u] = t ? await sql`select email, name, role from admin_users where setup_hash = ${tokenHash(t)} and setup_expires > now() and active` : [];
    if (!u) return send(res, 404, { error: 'This invitation link is invalid or has expired. Ask an admin for a new one.' });
    return send(res, 200, u);
  }
  if (req.method === 'GET') {
    const me = await requireAdmin(req, res);
    if (!me) return;
    const [u] = await sql`select totp_enabled from admin_users where id = ${me.id}`;
    return send(res, 200, { email: me.email, name: me.name, role: me.role, languages: me.languages, native_of: me.native_of, totp: !!u?.totp_enabled });
  }
  if (req.method !== 'POST') return send(res, 405, { error: 'Method not allowed' });

  if (action === 'login') {
    if (!sameOrigin(req)) return send(res, 403, { error: 'Request blocked (origin check).' });
    const b = body(req);
    const email = str(b.email, 200).toLowerCase();
    const password = typeof b.password === 'string' ? b.password.slice(0, 200) : '';
    const code = str(b.code, 10);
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
    const [u] = email ? await sql`select id, email, pw_hash, active, totp_enabled, totp_secret from admin_users where email = ${email}` : [];
    const ok = await verifyPassword(password, (u?.pw_hash as string) || DUMMY_HASH);
    const fail = async (why: string) => {
      await sql`insert into login_attempts (key, ok) values (${kEmail}, false), (${kIp}, false)`;
      await audit(email || 'unknown', 'login.failed', null, { ip, why });
    };
    if (!u || !u.pw_hash || !ok || !password || !u.active) {
      await fail('password');
      return send(res, 401, { error: 'Email or password is incorrect.' });
    }
    if (u.totp_enabled) {
      if (!code) return send(res, 401, { error: 'Enter the 6-digit code from your authenticator app.', need_code: true });
      if (!verifyTotp(unseal(`totp:${u.id}`, u.totp_secret as string), code)) {
        await fail('totp');
        return send(res, 401, { error: 'That code is not right. Try the newest code.', need_code: true });
      }
    }
    const token = newToken();
    await sql`delete from sessions where expires_at < now()`;
    await sql`insert into sessions (id_hash, user_id, expires_at, ip, ua)
              values (${tokenHash(token)}, ${u.id}, now() + make_interval(hours => ${SESSION_HOURS}), ${ip},
                      ${String(req.headers['user-agent'] || '').slice(0, 200)})`;
    await sql`insert into login_attempts (key, ok) values (${kEmail}, true)`;
    await sql`delete from login_attempts where at < now() - interval '1 day'`;
    await audit(u.email as string, 'login', null, { ip, two_step: !!u.totp_enabled });
    setSessionCookie(res, token);
    return send(res, 200, { email: u.email });
  }

  if (action === 'setup') {
    if (!sameOrigin(req)) return send(res, 403, { error: 'Request blocked (origin check).' });
    const b = body(req);
    const t = str(b.token, 100);
    const pw = typeof b.password === 'string' ? b.password : '';
    const weak = strongEnough(pw);
    if (weak) return send(res, 400, { error: weak });
    const [u] = t ? await sql`update admin_users set pw_hash = ${await hashPassword(pw)}, pw_changed_at = now(), setup_hash = null, setup_expires = null
                             where setup_hash = ${tokenHash(t)} and setup_expires > now() and active returning id, email` : [];
    if (!u) return send(res, 404, { error: 'This invitation link is invalid or has expired.' });
    await audit(u.email as string, 'invite.accepted', `user:${u.id}`, { ip: clientIp(req) });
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
    const [u] = await sql`select pw_hash from admin_users where id = ${me.id}`;
    if (!(await verifyPassword(typeof b.current === 'string' ? b.current : '', u.pw_hash as string))) {
      await audit(me.email, 'password.change_failed', null);
      return send(res, 400, { error: 'Current password is incorrect.' });
    }
    const next = typeof b.next === 'string' ? b.next : '';
    const weak = strongEnough(next);
    if (weak) return send(res, 400, { error: weak });
    await sql`update admin_users set pw_hash = ${await hashPassword(next)}, pw_changed_at = now() where id = ${me.id}`;
    await sql`delete from sessions where user_id = ${me.id} and id_hash <> ${me.sid}`;
    await audit(me.email, 'password.changed', null);
    return send(res, 200, { ok: true });
  }
  if (action === 'totp-begin') {
    const secret = newTotpSecret();
    await sql`update admin_users set totp_secret = ${seal(`totp:${me.id}`, secret)}, totp_enabled = false where id = ${me.id}`;
    const label = encodeURIComponent(`Nuru Admin:${me.email}`);
    return send(res, 200, { secret, uri: `otpauth://totp/${label}?secret=${secret}&issuer=Nuru%20Admin&digits=6&period=30` });
  }
  if (action === 'totp-enable') {
    const [u] = await sql`select totp_secret from admin_users where id = ${me.id}`;
    if (!u?.totp_secret) return send(res, 400, { error: 'Start the setup first.' });
    if (!verifyTotp(unseal(`totp:${me.id}`, u.totp_secret as string), str(body(req).code, 10)))
      return send(res, 400, { error: 'That code is not right. Check the time on your phone and try the newest code.' });
    await sql`update admin_users set totp_enabled = true where id = ${me.id}`;
    await audit(me.email, 'totp.enabled', null);
    return send(res, 200, { ok: true });
  }
  if (action === 'totp-disable') {
    const b = body(req);
    const [u] = await sql`select pw_hash, totp_secret, totp_enabled from admin_users where id = ${me.id}`;
    const pwOk = await verifyPassword(typeof b.password === 'string' ? b.password : '', u.pw_hash as string);
    const codeOk = u.totp_enabled ? verifyTotp(unseal(`totp:${me.id}`, u.totp_secret as string), str(b.code, 10)) : true;
    if (!pwOk || !codeOk) return send(res, 400, { error: 'Password or code is not right.' });
    await sql`update admin_users set totp_enabled = false, totp_secret = null where id = ${me.id}`;
    await audit(me.email, 'totp.disabled', null);
    return send(res, 200, { ok: true });
  }
  send(res, 400, { error: 'Unknown action' });
});
