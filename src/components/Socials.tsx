import { SectionHead } from './SectionHead';

/** Zualingo social profiles. */
export const SOCIALS = [
  {
    name: 'X',
    handle: '@zualingo',
    href: 'https://x.com/zualingo',
    path: 'M17.75 3h3.07l-6.7 7.66L22 21h-6.17l-4.83-6.32L5.47 21H2.4l7.17-8.2L2 3h6.33l4.37 5.78L17.75 3Zm-1.08 16.2h1.7L7.4 4.7H5.58l11.09 14.5Z',
  },
  {
    name: 'Instagram',
    handle: '@zualingo',
    href: 'https://www.instagram.com/zualingo',
    path: 'M12 7.3A4.7 4.7 0 1 0 12 16.7 4.7 4.7 0 0 0 12 7.3Zm0 7.75a3.05 3.05 0 1 1 0-6.1 3.05 3.05 0 0 1 0 6.1ZM17 5.9a1.1 1.1 0 1 0 0 2.2 1.1 1.1 0 0 0 0-2.2ZM12 2c-2.7 0-3.05.01-4.1.06C4.6 2.2 2.2 4.6 2.06 7.9 2.01 8.95 2 9.3 2 12s.01 3.05.06 4.1c.15 3.3 2.55 5.7 5.85 5.84 1.05.05 1.4.06 4.1.06s3.05-.01 4.1-.06c3.3-.15 5.7-2.55 5.84-5.85.05-1.05.06-1.4.06-4.1s-.01-3.05-.06-4.1C21.8 4.6 19.4 2.2 16.1 2.06 15.05 2.01 14.7 2 12 2Zm0 1.8c2.67 0 2.98.01 4.03.06 2.4.11 3.99 1.7 4.1 4.1.05 1.05.06 1.37.06 4.04s-.01 2.98-.06 4.03c-.11 2.4-1.7 4-4.1 4.1-1.05.05-1.36.06-4.03.06s-2.99-.01-4.04-.06c-2.4-.11-3.99-1.7-4.1-4.1C3.81 14.98 3.8 14.67 3.8 12s.01-2.99.06-4.04c.11-2.4 1.7-3.99 4.1-4.1C9.01 3.81 9.33 3.8 12 3.8Z',
  },
  {
    name: 'TikTok',
    handle: '@zualingo',
    href: 'https://www.tiktok.com/@zualingo',
    path: 'M16.6 2h-3.3v13.3a2.9 2.9 0 1 1-2.9-2.9c.3 0 .6 0 .9.1V9.1a6.3 6.3 0 1 0 5.3 6.2V8.6a7.6 7.6 0 0 0 4.4 1.4V6.7a4.4 4.4 0 0 1-4.4-4.4V2Z',
  },
  {
    name: 'YouTube',
    handle: '@zualingo',
    href: 'https://www.youtube.com/@zualingo',
    path: 'M23 7.2a3 3 0 0 0-2.1-2.1C19 4.6 12 4.6 12 4.6s-7 0-8.9.5A3 3 0 0 0 1 7.2 31 31 0 0 0 .5 12a31 31 0 0 0 .5 4.8 3 3 0 0 0 2.1 2.1c1.9.5 8.9.5 8.9.5s7 0 8.9-.5a3 3 0 0 0 2.1-2.1 31 31 0 0 0 .5-4.8 31 31 0 0 0-.5-4.8ZM9.75 15.02V8.98L15.5 12l-5.75 3.02Z',
  },
];

export function SocialIcon({ path, size = 20 }: { path: string; size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
      <path d={path} />
    </svg>
  );
}

/** Row of round social buttons, used in the footer. */
export function SocialLinks({ className = '' }: { className?: string }) {
  return (
    <ul className={`socials ${className}`}>
      {SOCIALS.map((s) => (
        <li key={s.name}>
          <a href={s.href} target="_blank" rel="noopener noreferrer" aria-label={`Zualingo on ${s.name}`}>
            <SocialIcon path={s.path} />
          </a>
        </li>
      ))}
    </ul>
  );
}

/** Larger cards for the Community page. */
export function SocialCards() {
  return (
    <section className="section wrap" id="follow">
      <SectionHead
        eyebrow="FOLLOW ZUALINGO"
        title="Join the conversation"
        subtitle="Daily words, stories from across Africa and first looks at the app. Follow us everywhere you scroll."
      />
      <ul className="social-cards">
        {SOCIALS.map((s) => (
          <li key={s.name}>
            <a className="social-card" href={s.href} target="_blank" rel="noopener noreferrer">
              <span className="social-card__icon">
                <SocialIcon path={s.path} size={26} />
              </span>
              <span className="social-card__text">
                <strong>{s.name}</strong>
                <span>{s.handle}</span>
              </span>
              <span className="social-card__arrow" aria-hidden>
                ↗
              </span>
            </a>
          </li>
        ))}
      </ul>
    </section>
  );
}
