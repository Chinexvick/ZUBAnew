import { motion } from 'framer-motion';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { SectionHead } from './SectionHead';

/** The three intro screens of the app, with the same words the app uses. */
const screens = [
  {
    screen: 'intro1',
    title: 'Learn any African language',
    text: 'Lessons from beginner to pro with phrases used at home, at the market and at work.',
  },
  {
    screen: 'intro2',
    title: 'Discover Africa, place by place',
    text: '700 places in 55 countries, each with its history and photos.',
  },
  {
    screen: 'intro3',
    title: 'Meet people. Share the moment',
    text: 'Share trips, go live, host rooms and send gifts. Your wallet is built in.',
  },
];

export function Community() {
  return (
    <section className="section section--inside wrap wrap--narrow" id="inside">
      <SectionHead eyebrow="INSIDE THE APP" title="Everything in one app" />

      <motion.div className="inside" variants={stagger(0.13)} initial="hidden" whileInView="show" viewport={viewport}>
        {screens.map((s) => (
          <motion.figure key={s.screen} className="inside__card" variants={fadeUp}>
            <div className="inside__screen">
              <img src={`/assets/app/${s.screen}.webp`} alt={`Zualingo app screen: ${s.title}`} width={480} height={1040} loading="lazy" decoding="async" />
            </div>
            <figcaption>
              <strong>{s.title}</strong>
              <span>{s.text}</span>
            </figcaption>
          </motion.figure>
        ))}
      </motion.div>
    </section>
  );
}
