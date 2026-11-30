import { motion } from 'framer-motion';
import { ease, fadeUp, stagger, viewport } from '../lib/motion';
import { JoinButton } from './JoinButton';

const points = [
  'Understands and speaks over 500 African languages',
  'Talk or type, and it answers out loud',
  'Translations that keep the tone, respect and meaning',
  'A patient personal tutor, any hour of the day',
];

/** ZUBA AI: the assistant inside Zualingo. */
export function ZubaAI() {
  return (
    <section className="section section--ai wrap" id="ai">
      <div className="ai">
        <motion.div
          className="ai__media"
          initial={{ opacity: 0, scale: 0.94 }}
          whileInView={{ opacity: 1, scale: 1 }}
          viewport={viewport}
          transition={{ duration: 0.9, ease }}
        >
          <img
            src="/assets/shared/zuba-ai.webp"
            srcSet="/assets/shared/zuba-ai-960.webp 960w, /assets/shared/zuba-ai.webp 1280w"
            sizes="(min-width: 1024px) 640px, 100vw"
            alt="A friendly white AI robot, powered by ZUBA, waving with speech bubbles saying Bawo ni, Jambo and Sawubona"
            width={1280}
            height={720}
            loading="lazy"
            decoding="async"
          />
        </motion.div>

        <motion.div className="ai__copy" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
          <motion.p className="eyebrow" variants={fadeUp}>
            ZUBA AI
          </motion.p>
          <motion.h2 className="ai__title" variants={fadeUp}>
            An AI that speaks your language. All 500+ of them.
          </motion.h2>
          <motion.p className="ai__text" variants={fadeUp}>
            ZUBA AI understands and speaks over 500 African languages. Ask it how to greet your grandmother, translate a
            proverb, rehearse a conversation before your trip or uncover the story behind a word. It listens, answers out
            loud and adapts to the way you learn.
          </motion.p>
          <motion.ul className="ai__list" variants={stagger(0.08, 0.1)}>
            {points.map((p) => (
              <motion.li key={p} variants={fadeUp}>
                <span aria-hidden>✓</span>
                {p}
              </motion.li>
            ))}
          </motion.ul>
          <motion.div variants={fadeUp}>
            <JoinButton source="ai" className="btn btn--green ai__btn">
              Meet ZUBA AI first →
            </JoinButton>
          </motion.div>
        </motion.div>
      </div>
    </section>
  );
}
