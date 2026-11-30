import { neon } from '@neondatabase/serverless';

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export default async function handler(req: any, res: any) {
  res.setHeader('Cache-Control', 'no-store');
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed' });
  }
  const url = process.env.DATABASE_URL;
  if (!url) return res.status(500).json({ error: 'Waitlist is not configured yet.' });

  const body = typeof req.body === 'string' ? safeParse(req.body) : req.body || {};
  // Honeypot: bots fill it. Pretend success so they learn nothing.
  if (body.hp) return res.status(200).json({ ok: true, already: false });

  const email = String(body.email || '').trim().toLowerCase();
  if (email.length > 254 || !EMAIL_RE.test(email)) return res.status(400).json({ error: 'Please enter a valid email address.' });
  const source = String(body.source || 'site').slice(0, 60);

  try {
    const sql = neon(url);
    const inserted = await sql`INSERT INTO waitlist_signups (email, source) VALUES (${email}, ${source})
      ON CONFLICT (email) DO NOTHING RETURNING id`;
    const already = inserted.length === 0;
    const rows = await sql`SELECT COUNT(*)::int AS n FROM waitlist_signups WHERE id <= (SELECT id FROM waitlist_signups WHERE email = ${email})`;
    return res.status(200).json({ ok: true, already, position: rows[0]?.n });
  } catch (e) {
    console.error('waitlist error', e);
    return res.status(500).json({ error: 'Something went wrong. Please try again.' });
  }
}

function safeParse(s: string) {
  try {
    return JSON.parse(s);
  } catch {
    return {};
  }
}
