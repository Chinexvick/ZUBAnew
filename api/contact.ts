import { neon } from '@neondatabase/serverless';
import { clean, ipHash, parseBody, prepare } from './_guard.js';

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const TOPICS = ['General question', 'Partnerships', 'API & Enterprise', 'Press & media', 'Support', 'Feedback'];

export default async function handler(req: any, res: any) {
  if (!prepare(req, res, ['POST'])) return;
  const url = process.env.DATABASE_URL;
  if (!url) return res.status(500).json({ error: 'Contact form is not configured yet.' });

  const body = parseBody(req);
  if (body.hp) return res.status(200).json({ ok: true }); // honeypot

  const name = clean(body.name, 120);
  const email = clean(body.email, 254).toLowerCase();
  const company = clean(body.company, 160);
  const topic = TOPICS.includes(String(body.topic)) ? String(body.topic) : 'General question';
  const message = clean(body.message, 5000);

  if (!name) return res.status(400).json({ error: 'Please tell us your name.' });
  if (!EMAIL_RE.test(email)) return res.status(400).json({ error: 'Please enter a valid email address.' });
  if (message.length < 10) return res.status(400).json({ error: 'Please write a little more in your message.' });

  const ip = ipHash(req);
  try {
    const sql = neon(url);
    const recent = await sql`SELECT COUNT(*)::int AS n FROM contact_messages WHERE ip_hash = ${ip} AND created_at > now() - interval '1 hour'`;
    if ((recent[0]?.n ?? 0) >= 5) return res.status(429).json({ error: 'You have sent several messages already. Please try again later.' });
    await sql`INSERT INTO contact_messages (name, email, topic, company, message, ip_hash) VALUES (${name}, ${email}, ${topic}, ${company || null}, ${message}, ${ip})`;
    return res.status(200).json({ ok: true });
  } catch (e) {
    console.error('contact error', e);
    return res.status(500).json({ error: 'Something went wrong. Please try again.' });
  }
}
