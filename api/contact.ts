import { neon } from '@neondatabase/serverless';

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const TOPICS = ['General question', 'Partnerships', 'API & Enterprise', 'Press & media', 'Support', 'Feedback'];

export default async function handler(req: any, res: any) {
  res.setHeader('Cache-Control', 'no-store');
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed' });
  }
  const url = process.env.DATABASE_URL;
  if (!url) return res.status(500).json({ error: 'Contact form is not configured yet.' });

  const body = typeof req.body === 'string' ? safeParse(req.body) : req.body || {};
  if (body.hp) return res.status(200).json({ ok: true }); // honeypot

  const name = String(body.name || '').trim().slice(0, 120);
  const email = String(body.email || '').trim().toLowerCase();
  const company = String(body.company || '').trim().slice(0, 160);
  const topic = TOPICS.includes(body.topic) ? body.topic : 'General question';
  const message = String(body.message || '').trim().slice(0, 5000);

  if (!name) return res.status(400).json({ error: 'Please tell us your name.' });
  if (email.length > 254 || !EMAIL_RE.test(email)) return res.status(400).json({ error: 'Please enter a valid email address.' });
  if (message.length < 10) return res.status(400).json({ error: 'Please write a little more in your message.' });

  try {
    const sql = neon(url);
    await sql`INSERT INTO contact_messages (name, email, topic, company, message) VALUES (${name}, ${email}, ${topic}, ${company || null}, ${message})`;
    return res.status(200).json({ ok: true });
  } catch (e) {
    console.error('contact error', e);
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
