import { neon } from '@neondatabase/serverless';
import { clean, ipHash, parseBody, prepare } from './_guard.js';

const SLUG_RE = /^[a-z0-9-]{1,120}$/;
const URL_RE = /(https?:\/\/|www\.)/gi;

/** GET /api/comments?slug=… lists approved comments; POST adds one. */
export default async function handler(req: any, res: any) {
  if (!prepare(req, res, ['GET', 'POST'])) return;
  const url = process.env.DATABASE_URL;
  if (!url) return res.status(500).json({ error: 'Comments are not configured yet.' });
  const sql = neon(url);

  if (req.method === 'GET') {
    const slug = String(req.query?.slug || '');
    if (!SLUG_RE.test(slug)) return res.status(400).json({ error: 'Unknown post.' });
    try {
      const rows = await sql`SELECT id, name, body, created_at FROM blog_comments
        WHERE slug = ${slug} AND approved ORDER BY created_at DESC LIMIT 200`;
      return res.status(200).json({ comments: rows });
    } catch (e) {
      console.error('comments get error', e);
      return res.status(500).json({ error: 'Could not load comments.' });
    }
  }

  const body = parseBody(req);
  if (body.hp) return res.status(200).json({ ok: true }); // honeypot

  const slug = String(body.slug || '');
  const name = clean(body.name, 60).replace(/\s+/g, ' ');
  const text = clean(body.body, 1500);
  if (!SLUG_RE.test(slug)) return res.status(400).json({ error: 'Unknown post.' });
  if (!name) return res.status(400).json({ error: 'Please add your name.' });
  if (text.length < 2) return res.status(400).json({ error: 'Please write a comment.' });
  if ((text.match(URL_RE) || []).length > 1 || /(https?:\/\/|www\.)/i.test(name)) return res.status(400).json({ error: 'Please leave out links.' });

  const ip = ipHash(req);
  try {
    const recent = await sql`SELECT COUNT(*)::int AS n FROM blog_comments WHERE ip_hash = ${ip} AND created_at > now() - interval '10 minutes'`;
    if ((recent[0]?.n ?? 0) >= 5) return res.status(429).json({ error: 'You are commenting a lot. Please wait a few minutes.' });
    const rows = await sql`INSERT INTO blog_comments (slug, name, body, ip_hash) VALUES (${slug}, ${name}, ${text}, ${ip})
      RETURNING id, name, body, created_at`;
    return res.status(200).json({ ok: true, comment: rows[0] });
  } catch (e) {
    console.error('comments post error', e);
    return res.status(500).json({ error: 'Something went wrong. Please try again.' });
  }
}
