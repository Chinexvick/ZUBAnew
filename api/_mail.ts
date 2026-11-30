import nodemailer from 'nodemailer';
import { welcomeEmail } from './_email.js';

/** Sends the waitlist welcome email through the zubatoken.com mailbox. Never throws. */
export async function sendWelcome(to: string, position?: number): Promise<boolean> {
  const { SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS } = process.env;
  if (!SMTP_HOST || !SMTP_USER || !SMTP_PASS) {
    console.warn('welcome email skipped: SMTP not configured');
    return false;
  }
  const port = Number(SMTP_PORT || 587);
  try {
    const transport = nodemailer.createTransport({
      host: SMTP_HOST,
      port,
      secure: port === 465,
      requireTLS: port !== 465,
      auth: { user: SMTP_USER, pass: SMTP_PASS },
      connectionTimeout: 8000,
      greetingTimeout: 8000,
      socketTimeout: 10000,
    });
    const { subject, html, text } = welcomeEmail(position);
    await transport.sendMail({
      from: process.env.MAIL_FROM || `Zualingo <${SMTP_USER}>`,
      replyTo: SMTP_USER,
      to,
      subject,
      html,
      text,
      headers: { 'List-Unsubscribe': `<mailto:${SMTP_USER}?subject=Unsubscribe%20from%20Zualingo>` },
    });
    return true;
  } catch (e) {
    console.error('welcome email failed', (e as Error).message);
    return false;
  }
}
