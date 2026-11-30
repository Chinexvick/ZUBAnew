import { useState } from 'react';
import { motion } from 'framer-motion';
import { destinations, regions, type Region } from '../content/destinations';
import { useWaitlist } from '../waitlist';
import { Photo } from './Photo';
import { SectionHead } from './SectionHead';

/** Filterable grid of destinations across Africa. "Explore more" opens the waitlist. */
export function Destinations() {
  const [region, setRegion] = useState<Region | 'All'>('All');
  const { open } = useWaitlist();
  const list = region === 'All' ? destinations : destinations.filter((d) => d.region === region);

  return (
    <section className="section wrap" id="destinations">
      <SectionHead
        eyebrow="DESTINATIONS"
        title="Places you will fall in love with"
        subtitle="From desert dunes to island lagoons, discover what makes each place special, the language people speak there and what it is known for."
      />
      <div className="dest__filters" role="tablist" aria-label="Filter destinations by region">
        {(['All', ...regions] as const).map((r) => (
          <button
            key={r}
            type="button"
            role="tab"
            aria-selected={region === r}
            className={`dest__chip ${region === r ? 'is-active' : ''}`}
            onClick={() => setRegion(r)}
          >
            {r}
          </button>
        ))}
      </div>
      <ul className="dest__grid">
        {list.map((d) => (
          <motion.li
            key={d.name}
            className="dest__card"
            layout
            initial={{ opacity: 0, y: 16 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true, margin: '-40px' }}
            transition={{ duration: 0.45 }}
          >
            <div className="dest__media">
              <Photo pexels={d.pexels} alt={d.alt} sizes="(min-width: 1024px) 380px, (min-width: 640px) 50vw, 100vw" maxWidth={800} />
              <span className="dest__region">{d.region}</span>
            </div>
            <div className="dest__body">
              <h3 className="dest__name">{d.name}</h3>
              <p className="dest__meta">
                {d.country} · {d.language}
              </p>
              <p className="dest__text">{d.text}</p>
              <ul className="dest__tags" aria-label="Known for">
                {d.knownFor.map((k) => (
                  <li key={k}>{k}</li>
                ))}
              </ul>
              <button type="button" className="dest__btn" onClick={() => open(`destination-${d.name.toLowerCase().replace(/[^a-z]+/g, '-')}`)}>
                Explore more →
              </button>
            </div>
          </motion.li>
        ))}
      </ul>
    </section>
  );
}
