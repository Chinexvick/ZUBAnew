import { motion } from 'framer-motion';
import { Art } from '../lib/Art';
import { fadeUp, pop, stagger, viewport } from '../lib/motion';
import { SectionHead } from './SectionHead';

type Step = { n: number; title: string; desc: string; screen: string; alt: string };

/** Each step shows the real app screen for that step of sign-up. */
const steps: Step[] = [
  {
    n: 1,
    title: 'Choose your language',
    desc: 'The language you grew up hearing, or the one you’ve always dreamed of speaking.',
    screen: 'q5',
    alt: 'Zualingo screen asking which African language you want to learn, with Yoruba selected',
  },
  {
    n: 2,
    title: 'Tell us what you want',
    desc: 'Lessons, travel, history, food, new friends. Choose everything that excites you.',
    screen: 'q1sel',
    alt: 'Zualingo screen asking what you will use Zualingo for, with Learn a language selected',
  },
  {
    n: 3,
    title: 'Get your personal path',
    desc: 'Your AI tutor shapes every lesson to your level, so each session feels made for you.',
    screen: 'ready',
    alt: 'Zualingo screen saying You’re all set, your learning path is ready',
  },
];

export function HowItWorks() {
  return (
    <section className="section section--how wrap" id="how">
      <SectionHead eyebrow="SIMPLE" gap={8} title="Start your journey in minutes" subtitle="Tell us who you are and what excites you. Zualingo builds the path around you." />

      <motion.ol className="hsteps" variants={stagger(0.14)} initial="hidden" whileInView="show" viewport={viewport}>
        {steps.map((s) => (
          <motion.li key={s.n} className="hstep" variants={fadeUp}>
            <div className="hstep__head">
              <motion.span className="step__num" variants={pop}>
                <Art name="step-circle.svg" />
                <span>{s.n}</span>
              </motion.span>
              <div className="step__body">
                <h3 className="step__title">{s.title}</h3>
                <p className="step__desc">{s.desc}</p>
              </div>
            </div>
            <div className="hstep__screen">
              <img src={`/assets/app/${s.screen}.webp`} alt={s.alt} width={480} height={1040} loading="lazy" decoding="async" />
            </div>
          </motion.li>
        ))}
      </motion.ol>
    </section>
  );
}
