import { createHash } from 'node:crypto';

/** Shared request checks for the site's API functions. Files starting with _ are not routes on Vercel. */

const ALLOWED_HOSTS = [/^zualingo\.app$/, /^www\.zualingo\.app$/, /^zualingo-web\.vercel\.app$/, /^zualingo-[a-z0-9-]+-vick22\.vercel\.app$/, /^localhost(:\d+)?$/];

/** Rejects cross-site POSTs: browsers always send Origin on POST, so a foreign origin is refused. */
export function sameOrigin(req: any): boolean {
  const origin = req.headers?.origin;
  if (!origin) return true; // non-browser clients; still rate limited
  try {
    const host = new URL(origin).host;
    return ALLOWED_HOSTS.some((re) => re.test(host));
  } catch {
    return false;
  }
}

/** One-way hash of the caller's IP, so we can rate limit without storing IP addresses. */
export function ipHash(req: any): string {
  const fwd = String(req.headers?.['x-forwarded-for'] || '').split(',')[0].trim();
  const ip = fwd || req.socket?.remoteAddress || 'unknown';
  const salt = process.env.IP_SALT || 'zualingo-site';
  return createHash('sha256').update(`${salt}:${ip}`).digest('hex').slice(0, 32);
}

export function parseBody(req: any): Record<string, unknown> {
  if (req.body && typeof req.body === 'object') return req.body;
  if (typeof req.body === 'string' && req.body.length < 20000) {
    try {
      return JSON.parse(req.body);
    } catch {
      return {};
    }
  }
  return {};
}

/** Common headers + method/origin checks. Returns false when the response has already been sent. */
export function prepare(req: any, res: any, methods: string[]): boolean {
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  if (!methods.includes(req.method)) {
    res.setHeader('Allow', methods.join(', '));
    res.status(405).json({ error: 'Method not allowed' });
    return false;
  }
  if (req.method === 'POST') {
    if (!sameOrigin(req)) {
      res.status(403).json({ error: 'Forbidden' });
      return false;
    }
    const type = String(req.headers?.['content-type'] || '');
    if (!type.includes('application/json')) {
      res.status(415).json({ error: 'Unsupported content type' });
      return false;
    }
  }
  return true;
}

/** Strips control characters (keeps new lines) and trims. */
export function clean(v: unknown, max: number): string {
  return String(v ?? '')
    .replace(/[\u0000-\u0009\u000B-\u001F\u007F‪-‮⁦-⁩]/g, '')
    .trim()
    .slice(0, max);
}
