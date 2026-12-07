import crypto from 'node:crypto';
import { waitUntil } from '@vercel/functions';
import {
  audit, bad, body, clearCookie, clientIp, currentUser, handler, hmac, HttpError, ipHash, json, limit, requireUser, safeEqual,
  sql, startSession, str,
} from './_lib/server.js';
import { otpEmail, send, welcomeEmail } from './_lib/mail.js';
import { CATEGORIES, LANGS } from './_lib/catalog.js';

const EMAIL = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,24}$/;
const APP_URL = () => process.env.APP_URL || 'https://nuru-console.vercel.app';

export default handler(async (req, res) => {
  const action = String(req.query.action || '');

  if (action === 'me' && req.method === 'GET') {
    const me = await currentUser(req);
    return json(res, 200, { user: me?.user ?? null });
  }
  if (req.method !== 'POST') throw new HttpError(405, 'method', 'Use POST.');
  const b = body(req);

  if (action === 'request') {
    const email = str(b.email, 254, 'Email').toLowerCase();
    if (!EMAIL.test(email)) throw bad('Enter a valid email address.');
    await limit(`otp:e:${hmac(email)}`, 5, 900);
    await limit(`otp:i:${ipHash(req)}`, 20, 900);
    const code = String(crypto.randomInt(0, 1_000_000)).padStart(6, '0');
    await sql`update otp_codes set used = true where email = ${email} and used = false`;
    await sql`insert into otp_codes (email, code_hash, expires_at, ip_hash) values (${email}, ${hmac(`otp:${email}:${code}`)}, now() + interval '10 minutes', ${ipHash(req)})`;
    const ok = await send(email, otpEmail(code));
    if (!ok) throw new HttpError(503, 'email_unavailable', 'We could not send the code right now. Please try again shortly.');
    return json(res, 200, { ok: true });
  }

  if (action === 'verify') {
    const email = str(b.email, 254, 'Email').toLowerCase();
    const code = str(b.code, 6, 'Code');
    if (!/^\d{6}$/.test(code)) throw bad('Enter the 6-digit code.');
    await limit(`ver:i:${ipHash(req)}`, 30, 900);
    const [otp] = (await sql`select id, code_hash, attempts from otp_codes where email = ${email} and used = false and expires_at > now() order by id desc limit 1`) as any[];
    if (!otp) throw new HttpError(400, 'code_expired', 'That code has expired. Request a new one.');
    if (otp.attempts >= 5) { await sql`update otp_codes set used = true where id = ${otp.id}`; throw new HttpError(400, 'code_locked', 'Too many tries. Request a new code.'); }
    await sql`update otp_codes set attempts = attempts + 1 where id = ${otp.id}`;
    if (!safeEqual(otp.code_hash, hmac(`otp:${email}:${code}`))) throw new HttpError(400, 'code_wrong', 'That code is not right. Check it and try again.');
    await sql`update otp_codes set used = true where id = ${otp.id}`;
    const [ins] = (await sql`insert into users (email) values (${email}) on conflict (email) do nothing returning id`) as any[];
    const isNew = !!ins;
    const [u] = (await sql`update users set last_login_at = now() where email = ${email} returning id, email, name, category, company, use_case, languages, onboarded, created_at, welcome_sent`) as any[];
    await startSession(req, res, u.id);
    await audit(u.id, isNew ? 'account.created' : 'sign_in', `user:${u.id}`, { ip: ipHash(req) });
    if (isNew || !u.welcome_sent) {
      // Welcome email one second after the first sign-in.
      waitUntil((async () => {
        await new Promise((r) => setTimeout(r, 1000));
        if (await send(email, welcomeEmail(null, APP_URL()))) await sql`update users set welcome_sent = true where id = ${u.id}`;
      })());
    }
    const { welcome_sent, ...user } = u;
    return json(res, 200, { user, isNew });
  }

  if (action === 'logout') {
    const me = await currentUser(req);
    if (me) await sql`delete from sessions where id = ${me.sessionId}`;
    clearCookie(res);
    return json(res, 200, { ok: true });
  }

  const { user, sessionId } = await requireUser(req);

  if (action === 'profile') {
    const name = str(b.name, 80, 'Name');
    const category = str(b.category, 30, 'Category');
    if (!(CATEGORIES as readonly string[]).includes(category)) throw bad('Choose a category.');
    const company = str(b.company, 80, 'Company', false) || null;
    const use_case = str(b.use_case, 300, 'Use case', false) || null;
    const langs = (Array.isArray(b.languages) ? b.languages : []).filter((c: unknown) => LANGS.some((l) => l.code === c)).slice(0, 20);
    const [u] = (await sql`update users set name = ${name}, category = ${category}, company = ${company}, use_case = ${use_case}, languages = ${langs}, onboarded = true
                           where id = ${user.id} returning id, email, name, category, company, use_case, languages, onboarded, created_at`) as any[];
    await audit(user.id, 'profile.updated', `user:${user.id}`, { category });
    return json(res, 200, { user: u });
  }

  if (action === 'sessions') {
    const rows = await sql`select id, created_at, last_seen_at, ua from sessions where user_id = ${user.id} order by last_seen_at desc`;
    return json(res, 200, { sessions: (rows as any[]).map((r) => ({ ...r, current: r.id === sessionId })) });
  }
  if (action === 'revoke_others') {
    await sql`delete from sessions where user_id = ${user.id} and id <> ${sessionId}`;
    await audit(user.id, 'sessions.revoked_others', `user:${user.id}`, { ip: clientIp(req).length > 0 });
    return json(res, 200, { ok: true });
  }
  throw bad('Unknown action.');
});
