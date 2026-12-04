// Server-only helpers for the Nuru admin API. Secrets come from Vercel environment variables:
//   DATABASE_URL   Neon role nuru_admin_app (read/write on the nuru_admin database only; audit is append-only)
//   VAULT_KEY      32-byte base64 key: AES-256-GCM for provider API keys at rest
//   TOKEN_PEPPER   32-byte base64 secret mixed into every session/engine token hash
// Nothing secret is in the repository.
import { neon } from '@neondatabase/serverless';
import crypto from 'node:crypto';
import type { VercelRequest, VercelResponse } from '@vercel/node';

function env(name: string): string {
  const v = process.env[name];
  if (!v) throw new Error(`missing env ${name}`);
  return v;
}

export const sql = neon(env('DATABASE_URL'));

/** 32-byte keys only: a missing or placeholder value stops the server instead of weakening it. */
function key32(name: string): Buffer {
  const b = Buffer.from(env(name), 'base64');
  if (b.length !== 32) throw new Error(`${name} must be 32 random bytes, base64`);
  return b;
}

// ---- hashing -------------------------------------------------------------------------------------
export function tokenHash(token: string): string {
  return crypto.createHmac('sha256', key32('TOKEN_PEPPER')).update(token).digest('hex');
}
export function newToken(bytes = 32): string {
  return crypto.randomBytes(bytes).toString('base64url');
}

const SCRYPT = { N: 32768, r: 8, p: 1 };
export async function hashPassword(pw: string): Promise<string> {
  const salt = crypto.randomBytes(16);
  const h = await scrypt(pw, salt, SCRYPT.N, SCRYPT.r, SCRYPT.p);
  return `scrypt$${SCRYPT.N}$${SCRYPT.r}$${SCRYPT.p}$${salt.toString('base64')}$${h.toString('base64')}`;
}
export async function verifyPassword(pw: string, stored: string): Promise<boolean> {
  const [alg, N, r, p, salt, hash] = stored.split('$');
  if (alg !== 'scrypt') return false;
  const want = Buffer.from(hash, 'base64');
  const got = await scrypt(pw, Buffer.from(salt, 'base64'), +N, +r, +p, want.length);
  return got.length === want.length && crypto.timingSafeEqual(got, want);
}
function scrypt(pw: string, salt: Buffer, N: number, r: number, p: number, len = 64): Promise<Buffer> {
  return new Promise((res, rej) =>
    crypto.scrypt(pw.normalize('NFKC'), salt, len, { N, r, p, maxmem: 128 * N * r * 2 }, (e, k) => (e ? rej(e) : res(k))),
  );
}
// Used when the email is unknown, so a wrong email costs the same time as a wrong password.
export const DUMMY_HASH =
  'scrypt$32768$8$1$AAAAAAAAAAAAAAAAAAAAAA==$AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA==';

// ---- vault (provider API keys) -------------------------------------------------------------------
export function seal(provider: string, plaintext: string): string {
  const iv = crypto.randomBytes(12);
  const c = crypto.createCipheriv('aes-256-gcm', key32('VAULT_KEY'), iv);
  c.setAAD(Buffer.from(`nuru-vault:${provider}`));
  const ct = Buffer.concat([c.update(plaintext, 'utf8'), c.final()]);
  return ['v1', iv.toString('base64'), c.getAuthTag().toString('base64'), ct.toString('base64')].join(':');
}
export function unseal(provider: string, sealed: string): string {
  const [v, iv, tag, ct] = sealed.split(':');
  if (v !== 'v1') throw new Error('unknown vault format');
  const d = crypto.createDecipheriv('aes-256-gcm', key32('VAULT_KEY'), Buffer.from(iv, 'base64'));
  d.setAAD(Buffer.from(`nuru-vault:${provider}`));
  d.setAuthTag(Buffer.from(tag, 'base64'));
  return Buffer.concat([d.update(Buffer.from(ct, 'base64')), d.final()]).toString('utf8');
}

// ---- HTTP guards ---------------------------------------------------------------------------------
export const COOKIE = '__Host-nuru_sid';
export const SESSION_HOURS = 12;
export const IDLE_MINUTES = 60;

export function clientIp(req: VercelRequest): string {
  const f = String(req.headers['x-forwarded-for'] || '').split(',')[0].trim();
  return f || String(req.headers['x-real-ip'] || '') || 'unknown';
}

export function send(res: VercelResponse, status: number, body: unknown) {
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.status(status).send(JSON.stringify(body));
}

/** Same-origin check for every state-changing request (on top of SameSite=Strict cookies). */
export function sameOrigin(req: VercelRequest): boolean {
  if (req.headers['x-nuru-csrf'] !== '1') return false;
  const origin = String(req.headers.origin || '');
  const host = String(req.headers['x-forwarded-host'] || req.headers.host || '');
  if (!origin || !host) return false;
  try {
    return new URL(origin).host === host;
  } catch {
    return false;
  }
}

function readCookie(req: VercelRequest, name: string): string | null {
  for (const part of String(req.headers.cookie || '').split(';')) {
    const [k, ...v] = part.trim().split('=');
    if (k === name) return v.join('=');
  }
  return null;
}

export function setSessionCookie(res: VercelResponse, token: string) {
  res.setHeader('Set-Cookie', `${COOKIE}=${token}; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=${SESSION_HOURS * 3600}`);
}
export function clearSessionCookie(res: VercelResponse) {
  res.setHeader('Set-Cookie', `${COOKIE}=; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=0`);
}

export type Admin = { id: number; email: string; sid: string };

/** Returns the signed-in admin or sends 401/403 and returns null. Mutations also need sameOrigin. */
export async function requireAdmin(req: VercelRequest, res: VercelResponse): Promise<Admin | null> {
  const mutating = !['GET', 'HEAD'].includes(req.method || 'GET');
  if (mutating && !sameOrigin(req)) {
    send(res, 403, { error: 'Request blocked (origin check).' });
    return null;
  }
  const token = readCookie(req, COOKIE);
  if (!token || token.length > 100) {
    send(res, 401, { error: 'Please sign in.' });
    return null;
  }
  const sid = tokenHash(token);
  const rows = await sql`
    update sessions s set last_seen = now()
    from admin_users u
    where s.id_hash = ${sid} and u.id = s.user_id and s.expires_at > now()
      and s.last_seen > now() - make_interval(mins => ${IDLE_MINUTES})
    returning u.id, u.email`;
  if (!rows.length) {
    clearSessionCookie(res);
    send(res, 401, { error: 'Your session has ended. Please sign in again.' });
    return null;
  }
  return { id: rows[0].id as number, email: rows[0].email as string, sid };
}

export async function audit(actor: string, action: string, target: string | null, detail: Record<string, unknown> = {}) {
  await sql`insert into audit (actor, action, target, detail, prev_hash, hash)
            values (${actor}, ${action}, ${target}, ${JSON.stringify(detail)}::jsonb, '', '')`;
}

export function body(req: VercelRequest): Record<string, unknown> {
  const b = req.body;
  if (b && typeof b === 'object') return b as Record<string, unknown>;
  try {
    return JSON.parse(String(b || '{}'));
  } catch {
    return {};
  }
}

export function str(v: unknown, max = 500): string {
  return typeof v === 'string' ? v.trim().slice(0, max) : '';
}

export function handle(fn: (req: VercelRequest, res: VercelResponse) => Promise<void>) {
  return async (req: VercelRequest, res: VercelResponse) => {
    try {
      await fn(req, res);
    } catch (e) {
      const m = (e as Error).message || '';
      console.error('admin api error', (e as Error).name, m.slice(0, 200));
      const setup = /must be 32 random bytes|missing env/.test(m);
      send(res, setup ? 503 : 500, { error: setup ? 'Server security keys are not set up yet (VAULT_KEY / TOKEN_PEPPER).' : 'Something went wrong. Please try again.' });
    }
  };
}
