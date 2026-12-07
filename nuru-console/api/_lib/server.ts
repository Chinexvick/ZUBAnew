// Server-only helpers for Nuru Console. Secrets come from Vercel environment variables (Sensitive):
//   DATABASE_URL   Neon role nuru_console_app (read/write on nuru_console only; the audit table is append-only)
//   VAULT_KEY      32 random bytes, base64: AES-256-GCM for user content at rest
//   TOKEN_PEPPER   32 random bytes, base64: HMAC-SHA-256 for session, OTP and API-key hashes
// Nothing secret is in the repository.
import { neon } from '@neondatabase/serverless';
import crypto from 'node:crypto';
import type { VercelRequest, VercelResponse } from '@vercel/node';

function env(name: string): string {
  const v = process.env[name];
  if (!v) throw new Error(`missing env ${name}`);
  return v;
}
function key32(name: string): Buffer {
  const b = Buffer.from(env(name), 'base64');
  if (b.length !== 32) throw new Error(`${name} must be 32 random bytes, base64`);
  return b;
}

let _sql: ReturnType<typeof neon> | null = null;
export function db() {
  return (_sql ??= neon(env('DATABASE_URL')));
}
export const sql = ((s: TemplateStringsArray, ...v: unknown[]) => db()(s, ...v)) as unknown as ReturnType<typeof neon>;

// ---- hashing and tokens --------------------------------------------------------------------------
export const hmac = (v: string) => crypto.createHmac('sha256', key32('TOKEN_PEPPER')).update(v).digest('hex');
export const newToken = (bytes = 32) => crypto.randomBytes(bytes).toString('base64url');
export const sha384 = (v: string) => crypto.createHash('sha384').update(v).digest('hex');
export function safeEqual(a: string, b: string): boolean {
  const x = crypto.createHash('sha256').update(a).digest();
  const y = crypto.createHash('sha256').update(b).digest();
  return crypto.timingSafeEqual(x, y);
}

// ---- AES-256-GCM at rest (user text and audio) ---------------------------------------------------
export function seal(plain: Buffer | string, aad: string): string {
  const iv = crypto.randomBytes(12);
  const c = crypto.createCipheriv('aes-256-gcm', key32('VAULT_KEY'), iv);
  c.setAAD(Buffer.from(aad));
  const ct = Buffer.concat([c.update(typeof plain === 'string' ? Buffer.from(plain) : plain), c.final()]);
  return 'v1:' + Buffer.concat([iv, c.getAuthTag(), ct]).toString('base64');
}
export function open(blob: string, aad: string): Buffer {
  if (!blob.startsWith('v1:')) throw new Error('unknown envelope');
  const b = Buffer.from(blob.slice(3), 'base64');
  const d = crypto.createDecipheriv('aes-256-gcm', key32('VAULT_KEY'), b.subarray(0, 12));
  d.setAAD(Buffer.from(aad));
  d.setAuthTag(b.subarray(12, 28));
  return Buffer.concat([d.update(b.subarray(28)), d.final()]);
}

// ---- request helpers -----------------------------------------------------------------------------
export const clientIp = (req: VercelRequest) =>
  String(req.headers['x-forwarded-for'] || req.socket?.remoteAddress || '').split(',')[0].trim();
export const ipHash = (req: VercelRequest) => hmac('ip:' + clientIp(req)).slice(0, 32);

export class HttpError extends Error {
  constructor(public status: number, public code: string, message?: string) {
    super(message ?? code);
  }
}
export const bad = (msg: string, code = 'bad_request') => new HttpError(400, code, msg);

export function json(res: VercelResponse, status: number, body: unknown) {
  res.status(status).setHeader('Content-Type', 'application/json; charset=utf-8').send(JSON.stringify(body));
}

/** Wrap a handler: same-origin + custom header for cookie-authenticated writes, uniform errors. */
export function handler(fn: (req: VercelRequest, res: VercelResponse) => Promise<void>) {
  return async (req: VercelRequest, res: VercelResponse) => {
    try {
      if (req.method !== 'GET' && !req.headers['x-api-key']) {
        const origin = String(req.headers.origin || '');
        const host = String(req.headers.host || '');
        if (!origin || new URL(origin).host !== host || req.headers['x-nc'] !== '1') throw new HttpError(403, 'forbidden', 'Blocked request.');
      }
      await fn(req, res);
    } catch (e) {
      if (e instanceof HttpError) return json(res, e.status, { error: e.code, message: e.message });
      console.error('api error', (e as Error).message);
      json(res, 500, { error: 'server_error', message: 'Something went wrong. Please try again.' });
    }
  };
}

// ---- rate limits (fixed window in Postgres) ------------------------------------------------------
export async function limit(key: string, max: number, windowSec: number): Promise<void> {
  const bucket = Math.floor(Date.now() / 1000 / windowSec);
  const [r] = (await sql`insert into rate_limits (key, bucket, n) values (${key}, ${bucket}, 1)
    on conflict (key, bucket) do update set n = rate_limits.n + 1 returning n`) as { n: number }[];
  if (r.n > max) throw new HttpError(429, 'rate_limited', 'Too many requests. Please wait a moment and try again.');
}

// ---- audit chain (SHA-384, append-only) ----------------------------------------------------------
export async function audit(actor: string, action: string, target: string | null, detail: Record<string, unknown> = {}) {
  const [last] = (await sql`select hash from audit order by id desc limit 1`) as { hash: string }[];
  const prev = last?.hash ?? '0'.repeat(96);
  const at = new Date().toISOString();
  const hash = sha384([prev, at, actor, action, target ?? '', JSON.stringify(detail)].join('|'));
  await sql`insert into audit (at, actor, action, target, detail, prev_hash, hash)
            values (${at}, ${actor}, ${action}, ${target}, ${JSON.stringify(detail)}, ${prev}, ${hash})`;
}

// ---- sessions ------------------------------------------------------------------------------------
export const COOKIE = '__Host-nc';
const ABSOLUTE_H = 12;
const IDLE_MIN = 60;

export type User = {
  id: string; email: string; name: string | null; category: string | null; company: string | null;
  use_case: string | null; languages: string[]; onboarded: boolean; created_at: string;
};

export function cookieOf(req: VercelRequest): string | null {
  const m = /(?:^|;\s*)__Host-nc=([^;]+)/.exec(String(req.headers.cookie || ''));
  return m ? m[1] : null;
}

export async function startSession(req: VercelRequest, res: VercelResponse, userId: string) {
  const token = newToken();
  const exp = new Date(Date.now() + ABSOLUTE_H * 3600_000).toISOString();
  await sql`insert into sessions (user_id, token_hash, expires_at, ip_hash, ua)
            values (${userId}, ${hmac('s:' + token)}, ${exp}, ${ipHash(req)}, ${String(req.headers['user-agent'] || '').slice(0, 160)})`;
  res.setHeader('Set-Cookie', `${COOKIE}=${token}; HttpOnly; Secure; SameSite=Strict; Path=/; Max-Age=${ABSOLUTE_H * 3600}`);
}

export function clearCookie(res: VercelResponse) {
  res.setHeader('Set-Cookie', `${COOKIE}=; HttpOnly; Secure; SameSite=Strict; Path=/; Max-Age=0`);
}

export async function currentUser(req: VercelRequest): Promise<{ user: User; sessionId: string } | null> {
  const t = cookieOf(req);
  if (!t) return null;
  const [r] = (await sql`
    select s.id as sid, s.last_seen_at, s.expires_at, u.id, u.email, u.name, u.category, u.company, u.use_case, u.languages, u.onboarded, u.created_at
    from sessions s join users u on u.id = s.user_id where s.token_hash = ${hmac('s:' + t)}`) as any[];
  if (!r) return null;
  const now = Date.now();
  if (new Date(r.expires_at).getTime() < now || now - new Date(r.last_seen_at).getTime() > IDLE_MIN * 60_000) {
    await sql`delete from sessions where id = ${r.sid}`;
    return null;
  }
  await sql`update sessions set last_seen_at = now() where id = ${r.sid}`;
  const { sid, last_seen_at, expires_at, ...user } = r;
  return { user: user as User, sessionId: sid };
}

export async function requireUser(req: VercelRequest): Promise<{ user: User; sessionId: string }> {
  const me = await currentUser(req);
  if (!me) throw new HttpError(401, 'signed_out', 'Please sign in.');
  return me;
}

export const body = (req: VercelRequest): Record<string, any> =>
  req.body && typeof req.body === 'object' && !Buffer.isBuffer(req.body) ? req.body : {};

export const str = (v: unknown, max: number, name: string, required = true): string => {
  const s = typeof v === 'string' ? v.trim() : '';
  if (required && !s) throw bad(`${name} is required.`);
  if (s.length > max) throw bad(`${name} is too long (max ${max}).`);
  return s;
};
