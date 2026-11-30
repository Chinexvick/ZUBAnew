export default function Privacy() {
  return (
    <article className="legal">
      <p className="eyebrow">LEGAL</p>
      <h1>Privacy Policy</h1>
      <p className="legal__date">Last updated November 2026</p>
      <p>
        This page explains what Zualingo collects when you join our waitlist and how we use it. We keep it short because we collect very little.
      </p>
      <h2>What we collect</h2>
      <ul>
        <li>Your email address, which you enter in the waitlist form.</li>
        <li>The part of the site you joined from (for example the top of the page or the footer), and the time you joined.</li>
      </ul>
      <h2>How we use it</h2>
      <p>We use your email only to tell you when Zualingo opens and to share important updates about the launch. We do not sell your email or share it for advertising.</p>
      <h2>Where it is stored</h2>
      <p>Waitlist emails are stored in a managed Postgres database. Access is limited to the Zualingo team.</p>
      <h2>Your choices</h2>
      <p>You can ask us to remove your email at any time by writing to the address we email you from, and we will delete it.</p>
      <h2>Changes</h2>
      <p>If we change how we use waitlist data, we will update this page.</p>
    </article>
  );
}
