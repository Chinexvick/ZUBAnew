import { motion } from 'framer-motion';
import { Link } from 'react-router-dom';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { Photo } from './Photo';
import { SectionHead } from './SectionHead';

/** Real photos of places and people (Pexels licence). */
const tiles = [
  { pexels: 8765693, place: 'Nungwi, Zanzibar', note: 'Swahili', alt: 'Aerial view of Nungwi beach in Zanzibar', big: true },
  { pexels: 10740862, place: 'Serengeti, Tanzania', note: 'Swahili', alt: 'Travellers in a safari jeep watching elephants' },
  { pexels: 31923982, place: 'Market, Accra', note: 'Ghana', alt: 'A woman selling spices at a market in Accra' },
  { pexels: 30690397, place: 'Lagos, Nigeria', note: 'Yoruba', alt: 'Two friends talking on a sofa in Lagos' },
  { pexels: 19752531, place: 'Stone Town, Zanzibar', note: 'Swahili', alt: 'A woman walking down a sunlit street in Stone Town' },
];

export function Travel({ more }: { more?: boolean }) {
  return (
    <section className="section section--travel wrap" id="travel">
      <SectionHead
        eyebrow="TRAVEL"
        title="Every word has a home"
        subtitle="Explore cities, coastlines and kingdoms across Africa. Discover their history, see them through real photos and plan the journey."
      />
      <motion.ul className="bento" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
        {tiles.map((t) => (
          <motion.li key={t.pexels} className={`bento__tile ${t.big ? 'bento__tile--big' : ''}`} variants={fadeUp}>
            <Photo pexels={t.pexels} alt={t.alt} sizes={t.big ? '(min-width: 1024px) 640px, 100vw' : '(min-width: 1024px) 320px, 50vw'} maxWidth={t.big ? 1200 : 800} />
            <span className="bento__label">
              <strong>{t.place}</strong>
              <span>{t.note}</span>
            </span>
          </motion.li>
        ))}
      </motion.ul>
      {more && (
        <p className="travel__more">
          <Link to="/explore#destinations" className="btn btn--outline">
            Explore destinations →
          </Link>
        </p>
      )}
    </section>
  );
}
