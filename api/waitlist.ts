import { neon } from '@neondatabase/serverless';
import { clean, ipHash, parseBody, prepare } from './_guard.js';
import { sendWelcome } from './_mail.js';

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export default async function handler(req: any, res: any) {
  if (!prepare(req, res, ['POST'])) return;
  const url = process.env.DATABASE_URL;
  if (!url) return res.status(500).json({ error: 'Waitlist is not configured yet.' });

  const body = parseBody(req);
  // Honeypot: bots fill it. Pretend success so they learn nothing.
  if (body.hp) return res.status(200).json({ ok: true, already: false });

  const email = clean(body.email, 254).toLowerCase();
  if (!EMAIL_RE.test(email)) return res.status(400).json({ error: 'Please enter a valid email address.' });
  const source = clean(body.source, 60).replace(/[^a-z0-9-]/gi, '') || 'site';
  const ip = ipHash(req);

  try {
    const sql = neon(url);
    const recent = await sql`SELECT COUNT(*)::int AS n FROM waitlist_signups WHERE ip_hash = ${ip} AND created_at > now() - interval '1 hour'`;
    if ((recent[0]?.n ?? 0) >= 10) return res.status(429).json({ error: 'Too many sign-ups from your network. Please try again later.' });

    const inserted = await sql`INSERT INTO waitlist_signups (email, source, ip_hash) VALUES (${email}, ${source}, ${ip})
      ON CONFLICT (email) DO NOTHING RETURNING id`;
    const already = inserted.length === 0;
    const rows = await sql`SELECT COUNT(*)::int AS n FROM waitlist_signups WHERE id <= (SELECT id FROM waitlist_signups WHERE email = ${email})`;
    const position = rows[0]?.n;
    // Only new sign-ups get the welcome email, so the form can't be used to spam an address.
    if (!already) await sendWelcome(email, position);
    return res.status(200).json({ ok: true, already, position });
  } catch (e) {
    console.error('waitlist error', e);
    return res.status(500).json({ error: 'Something went wrong. Please try again.' });
  }
}
