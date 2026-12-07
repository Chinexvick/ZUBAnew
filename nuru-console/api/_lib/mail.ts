// Sign-in code and welcome emails. SMTP settings are server-side Vercel environment variables.
import nodemailer from 'nodemailer';

const BAR = 'background:linear-gradient(90deg,#ff3b4e,#ff8a1f,#ff3da5,#7a4dff,#1fa2ff,#19d3b0,#ffc93c);';
const FONT = "-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif";
const esc = (s: string) => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]!));

function shell(preheader: string, inner: string): string {
  return `<!doctype html><html><body style="margin:0;padding:0;background:#f4f5fb;">
<div style="display:none;max-height:0;overflow:hidden;opacity:0;color:#f4f5fb;">${esc(preheader)}</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f4f5fb;padding:32px 12px;"><tr><td align="center">
<table role="presentation" width="560" cellpadding="0" cellspacing="0" style="max-width:560px;width:100%;background:#ffffff;border-radius:20px;overflow:hidden;box-shadow:0 8px 32px rgba(40,30,90,.08);font-family:${FONT};">
<tr><td style="height:6px;${BAR}font-size:0;line-height:0;">&nbsp;</td></tr>
<tr><td style="padding:34px 40px 8px 40px;">
<table role="presentation" cellpadding="0" cellspacing="0"><tr>
<td style="width:34px;height:34px;border-radius:17px;${BAR}"></td>
<td style="padding-left:10px;font-size:18px;font-weight:700;color:#14142b;letter-spacing:-.2px;">Nuru <span style="font-weight:500;color:#7a7a99;">Console</span></td></tr></table>
</td></tr>
${inner}
<tr><td style="padding:22px 40px 34px 40px;border-top:1px solid #eeeef6;font-size:12px;line-height:1.6;color:#8a8aa6;">
Nuru is Zualingo's voice AI for African languages.<br>You are receiving this because someone used this email address on Nuru Console.</td></tr>
</table></td></tr></table></body></html>`;
}

export function otpEmail(code: string) {
  const boxes = code.split('').map((d) => `<td style="width:46px;height:58px;text-align:center;background:#f4f5fb;border:1px solid #e3e3f1;border-radius:12px;font-size:28px;font-weight:700;color:#14142b;font-family:${FONT};">${d}</td><td style="width:8px;"></td>`).join('');
  const html = shell(`Your Nuru sign-in code is ${code}`, `
<tr><td style="padding:18px 40px 4px 40px;">
<h1 style="margin:0 0 10px 0;font-size:26px;line-height:1.25;color:#14142b;letter-spacing:-.4px;">Your sign-in code</h1>
<p style="margin:0 0 22px 0;font-size:15px;line-height:1.65;color:#4b4b6b;">Enter this code to continue to Nuru Console. It works once and expires in <b>10 minutes</b>.</p>
<table role="presentation" cellpadding="0" cellspacing="0" style="margin:0 0 22px 0;"><tr>${boxes}</tr></table>
<p style="margin:0 0 22px 0;font-size:13px;line-height:1.65;color:#6b6b8a;">Never share this code. Nuru will never ask for it by phone, chat or email. If you did not try to sign in, you can ignore this message.</p>
</td></tr>`);
  return { subject: `${code} is your Nuru sign-in code`, html, text: `Your Nuru Console sign-in code is ${code}. It expires in 10 minutes. If you did not request it, ignore this email.` };
}

export function welcomeEmail(name: string | null, appUrl: string) {
  const hi = name ? `Welcome, ${esc(name.split(' ')[0])}` : 'Welcome to Nuru';
  const step = (n: number, t: string, d: string) => `<tr><td style="padding:0 0 14px 0;"><table role="presentation" cellpadding="0" cellspacing="0"><tr>
<td valign="top" style="width:30px;height:30px;border-radius:15px;background:#14142b;color:#fff;text-align:center;font-size:14px;font-weight:700;font-family:${FONT};">${n}</td>
<td style="padding-left:14px;font-family:${FONT};"><div style="font-size:15px;font-weight:600;color:#14142b;">${t}</div><div style="font-size:14px;line-height:1.6;color:#5a5a7a;">${d}</div></td></tr></table></td></tr>`;
  const html = shell('Your account is ready. Here is how to start.', `
<tr><td style="padding:18px 40px 4px 40px;">
<h1 style="margin:0 0 10px 0;font-size:28px;line-height:1.25;color:#14142b;letter-spacing:-.5px;">${hi} 👋</h1>
<p style="margin:0 0 24px 0;font-size:15px;line-height:1.7;color:#4b4b6b;">Your Nuru Console account is ready. Nuru speaks, listens and translates in real African languages, with the warmth people expect from someone who actually knows their language.</p>
<table role="presentation" cellpadding="0" cellspacing="0" width="100%">
${step(1, 'Pick a language and write a line', 'Open <b>Voice Studio</b>, choose Yoruba, Swahili, Hausa, Pidgin and more, then press Generate.')}
${step(2, 'Listen, then change the feeling', 'Switch the delivery to excited or whisper, or try another voice.')}
${step(3, 'Bring your own voice', 'Clone a voice with its owner’s permission, or transcribe an interview in minutes.')}
</table>
<table role="presentation" cellpadding="0" cellspacing="0" style="margin:10px 0 24px 0;"><tr><td style="border-radius:12px;background:#14142b;"><a href="${esc(appUrl)}" style="display:inline-block;padding:14px 26px;font-size:15px;font-weight:600;color:#ffffff;text-decoration:none;font-family:${FONT};">Open Nuru Console</a></td></tr></table>
<p style="margin:0 0 6px 0;font-size:13px;line-height:1.65;color:#6b6b8a;">Igbo and Nigerian Pidgin are marked <b>Experimental</b> while native speakers review them. Your feedback shapes what we fix first.</p>
</td></tr>`);
  return { subject: 'Welcome to Nuru Console', html, text: `${hi}!\n\nYour Nuru Console account is ready: ${appUrl}\n\n1. Open Voice Studio, pick a language and write a line.\n2. Change the delivery or the voice.\n3. Clone a voice (with permission) or transcribe audio.\n\nIgbo and Nigerian Pidgin are marked Experimental while native speakers review them.` };
}

export async function send(to: string, m: { subject: string; html: string; text: string }): Promise<boolean> {
  const { SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS } = process.env;
  if (!SMTP_HOST || !SMTP_USER || !SMTP_PASS) {
    console.warn('email skipped: SMTP not configured');
    return false;
  }
  const port = Number(SMTP_PORT || 587);
  try {
    const t = nodemailer.createTransport({ host: SMTP_HOST, port, secure: port === 465, requireTLS: port !== 465, auth: { user: SMTP_USER, pass: SMTP_PASS }, connectionTimeout: 8000, greetingTimeout: 8000, socketTimeout: 10000 });
    await t.sendMail({ from: process.env.MAIL_FROM || `Nuru <${SMTP_USER}>`, replyTo: SMTP_USER, to, ...m });
    return true;
  } catch (e) {
    console.error('email failed', (e as Error).message);
    return false;
  }
}
