/** Waitlist welcome email. All links and images use the official domain, zualingo.app. */
const SITE = 'https://zualingo.app';
const IMG = `${SITE}/email`;

const C = {
  green: '#0d5318',
  greenText: '#008515',
  mint: '#caffd2',
  navy: '#0b1930',
  slate: '#34445b',
  muted: '#68778a',
  bg: '#f3f6f4',
  border: '#e3eae7',
};
const FONT = "'Inter','Segoe UI',Roboto,Helvetica,Arial,sans-serif";

const btn = (href: string, label: string, outline = false) => `
<table role="presentation" cellpadding="0" cellspacing="0" border="0" align="center" style="margin:0 auto;">
  <tr><td align="center" bgcolor="${outline ? '#ffffff' : C.green}" style="border-radius:999px;${outline ? `border:2px solid ${C.green};` : ''}">
    <a href="${href}" target="_blank" style="display:inline-block;padding:15px 34px;font-family:${FONT};font-size:16px;font-weight:700;color:${outline ? C.green : '#ffffff'};text-decoration:none;border-radius:999px;">${label}</a>
  </td></tr>
</table>`;

const tile = (img: string, title: string, text: string, href: string) => `
<td class="stack" width="33.33%" valign="top" style="padding:0 6px;">
  <a href="${href}" target="_blank" style="text-decoration:none;">
    <img src="${IMG}/${img}" width="168" alt="${title}" style="display:block;width:100%;max-width:168px;height:auto;border-radius:14px;border:0;" />
  </a>
  <p style="margin:12px 0 4px;font-family:${FONT};font-size:16px;font-weight:700;color:${C.navy};">${title}</p>
  <p style="margin:0 0 18px;font-family:${FONT};font-size:14px;line-height:21px;color:${C.slate};">${text}</p>
</td>`;

const social = (name: string, file: string, href: string) =>
  `<a href="${href}" target="_blank" style="display:inline-block;margin:0 6px;"><img src="${IMG}/${file}" width="36" height="36" alt="Zualingo on ${name}" style="display:block;border:0;" /></a>`;

export function welcomeEmail(position?: number): { subject: string; html: string; text: string } {
  const pos = position && position > 0 ? position.toLocaleString('en-US') : '';
  const subject = 'You’re in! Welcome to Zualingo 🎉';
  const preheader = 'Your place on the Zualingo waitlist is saved. Meet Nuru, the AI that speaks over 500 African languages.';

  const html = `<!DOCTYPE html>
<html lang="en" xmlns="http://www.w3.org/1999/xhtml">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<meta name="x-apple-disable-message-reformatting" />
<meta name="color-scheme" content="light only" />
<title>${subject}</title>
<style>
  body { margin:0; padding:0; background:${C.bg}; }
  a { color:${C.greenText}; }
  @media (max-width: 620px) {
    .card { border-radius:0 !important; }
    .pad { padding-left:22px !important; padding-right:22px !important; }
    .h1 { font-size:26px !important; line-height:33px !important; }
    .stack { display:block !important; width:100% !important; padding:0 !important; }
    .stack img { max-width:100% !important; }
  }
</style>
</head>
<body style="margin:0;padding:0;background:${C.bg};">
<div style="display:none;max-height:0;overflow:hidden;opacity:0;">${preheader}&#8202;&zwnj;&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="${C.bg}">
<tr><td align="center" style="padding:24px 10px;">

  <table role="presentation" class="card" width="600" cellpadding="0" cellspacing="0" border="0" bgcolor="#ffffff" style="width:100%;max-width:600px;border-radius:20px;overflow:hidden;">
    <!-- Header -->
    <tr><td class="pad" style="padding:26px 36px 22px;">
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr>
        <td align="left"><a href="${SITE}" target="_blank"><img src="${IMG}/logo.png" width="130" alt="Zualingo" style="display:block;border:0;width:130px;height:auto;" /></a></td>
        <td align="right" style="font-family:${FONT};font-size:14px;"><a href="${SITE}/community" target="_blank" style="color:${C.muted};text-decoration:none;">Join the community</a></td>
      </tr></table>
    </td></tr>

    <!-- Hero -->
    <tr><td class="pad" style="padding:0 36px;">
      <a href="${SITE}" target="_blank"><img src="${IMG}/hero.jpg" width="528" alt="Friends laughing together while exploring Zualingo" style="display:block;width:100%;max-width:528px;height:auto;border-radius:16px;border:0;" /></a>
    </td></tr>

    <!-- Welcome -->
    <tr><td class="pad" style="padding:34px 36px 8px;font-family:${FONT};">
      <h1 class="h1" style="margin:0 0 18px;font-size:30px;line-height:38px;font-weight:800;color:${C.navy};letter-spacing:-0.5px;">You’re in! Welcome to the Zualingo family.</h1>
      <p style="margin:0 0 16px;font-size:16px;line-height:26px;color:${C.slate};">Thank you for joining the waitlist. You’re now part of a growing community of people falling in love with Africa again: its languages, its places and, most of all, its people.</p>
      <p style="margin:0 0 16px;font-size:16px;line-height:26px;color:${C.slate};">Soon you’ll greet your grandmother in her own language, find your way around a market in Lagos or Zanzibar, and make friends who feel like home.</p>
      ${pos ? `<table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:6px 0 22px;"><tr><td bgcolor="${C.mint}" style="border-radius:14px;padding:14px 18px;font-family:${FONT};font-size:15px;line-height:22px;color:${C.green};">🎉 You are <strong>#${pos}</strong> on the waitlist. We’ll email you the moment Zualingo opens its doors.</td></tr></table>` : `<p style="margin:0 0 22px;font-size:16px;line-height:26px;color:${C.slate};">We’ll email you the moment Zualingo opens its doors.</p>`}
      ${btn(`${SITE}/explore`, 'Explore Zualingo →')}
    </td></tr>

    <!-- Nuru -->
    <tr><td class="pad" style="padding:40px 36px 0;font-family:${FONT};">
      <p style="margin:0 0 8px;font-size:12px;font-weight:700;letter-spacing:2px;color:${C.greenText};">MEET NURU</p>
      <h2 style="margin:0 0 16px;font-size:24px;line-height:31px;font-weight:800;color:${C.navy};">The AI that understands Africa</h2>
      <a href="${SITE}/nuru" target="_blank"><img src="${IMG}/nuru.jpg" width="528" alt="Nuru, the Zualingo AI, waving on a beach in Zanzibar" style="display:block;width:100%;max-width:528px;height:auto;border-radius:16px;border:0;" /></a>
      <p style="margin:18px 0 12px;font-size:16px;line-height:26px;color:${C.slate};">Nuru understands and speaks over 500 African languages, and sounds like someone from home. Ask how to greet an elder in Yoruba, translate a Swahili proverb, or practise a conversation before your trip. Nuru answers out loud, patiently, any hour of the day.</p>
      <p style="margin:0;font-size:16px;line-height:26px;"><a href="${SITE}/nuru" target="_blank" style="color:${C.greenText};font-weight:700;text-decoration:none;">Meet Nuru →</a></p>
    </td></tr>

    <!-- What's waiting -->
    <tr><td class="pad" style="padding:40px 30px 6px;font-family:${FONT};">
      <p style="margin:0 6px 16px;font-size:20px;line-height:27px;font-weight:800;color:${C.navy};">What’s waiting for you</p>
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr>
        ${tile('learn.jpg', 'Learn', 'Any African language, with lessons built around real conversations.', `${SITE}/nuru`)}
        ${tile('explore.jpg', 'Explore', 'Beaches, cities and kingdoms, with the stories behind them.', `${SITE}/explore`)}
        ${tile('connect.jpg', 'Connect', 'Ask locals, meet new friends and share your best moments.', `${SITE}/community`)}
      </tr></table>
    </td></tr>

    <!-- Sign-off -->
    <tr><td class="pad" style="padding:22px 36px 36px;font-family:${FONT};">
      <table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>
        <td valign="middle" style="padding-right:14px;"><img src="${IMG}/mark.png" width="48" height="46" alt="" style="display:block;border:0;" /></td>
        <td valign="middle" style="font-size:15px;line-height:22px;color:${C.slate};">With love,<br /><strong style="color:${C.navy};">The Zualingo Team</strong></td>
      </tr></table>
    </td></tr>
  </table>

  <!-- Below the card -->
  <table role="presentation" width="600" cellpadding="0" cellspacing="0" border="0" style="width:100%;max-width:600px;">
    <tr><td class="pad" style="padding:30px 36px 8px;">${btn(`${SITE}/community`, 'Follow our journey', true)}</td></tr>
    <tr><td align="center" style="padding:22px 20px 6px;">
      ${social('X', 'x.png', 'https://x.com/zualingo')}${social('Instagram', 'instagram.png', 'https://www.instagram.com/zualingo')}${social('TikTok', 'tiktok.png', 'https://www.tiktok.com/@zualingo')}${social('YouTube', 'youtube.png', 'https://www.youtube.com/@zualingo')}
    </td></tr>
    <tr><td align="center" class="pad" style="padding:18px 36px 30px;font-family:${FONT};font-size:12px;line-height:19px;color:${C.muted};">
      <p style="margin:0 0 8px;">© 2026 Zualingo · <a href="${SITE}" target="_blank" style="color:${C.muted};">zualingo.app</a> · Powered by <a href="https://zubatoken.com" target="_blank" style="color:${C.muted};">ZUBA token</a></p>
      <p style="margin:0 0 8px;">You’re receiving this email because you joined the Zualingo waitlist at zualingo.app. Questions? Just reply or write to <a href="mailto:info@zubatoken.com" style="color:${C.muted};">info@zubatoken.com</a>.</p>
      <p style="margin:0;"><a href="${SITE}/privacy" target="_blank" style="color:${C.muted};">Privacy Policy</a> · <a href="${SITE}/terms" target="_blank" style="color:${C.muted};">Terms</a></p>
    </td></tr>
  </table>

</td></tr>
</table>
</body>
</html>`;

  const text = `You’re in! Welcome to the Zualingo family.

Thank you for joining the waitlist. You’re now part of a growing community of people falling in love with Africa again: its languages, its places and its people.
${pos ? `\nYou are #${pos} on the waitlist. ` : '\n'}We’ll email you the moment Zualingo opens its doors.

Explore Zualingo: ${SITE}/explore

MEET NURU, THE AI THAT UNDERSTANDS AFRICA
Nuru understands and speaks over 500 African languages, and sounds like someone from home.
Meet Nuru: ${SITE}/nuru

Join the community: ${SITE}/community
X: https://x.com/zualingo | Instagram: https://www.instagram.com/zualingo | TikTok: https://www.tiktok.com/@zualingo | YouTube: https://www.youtube.com/@zualingo

With love,
The Zualingo Team

© 2026 Zualingo · ${SITE} · Powered by ZUBA token (https://zubatoken.com)
You’re receiving this email because you joined the Zualingo waitlist at zualingo.app.
Privacy Policy: ${SITE}/privacy`;

  return { subject, html, text };
}
