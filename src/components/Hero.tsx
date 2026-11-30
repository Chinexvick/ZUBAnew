import { useRef } from 'react';
import { motion, useScroll, useTransform } from 'framer-motion';
import { ease, fadeUp, stagger, wordReveal } from '../lib/motion';
import { JoinButton } from './JoinButton';

const headline = 'Learn an African language. Then go there.'.split(' ');

export function Hero() {
  const ref = useRef<HTMLElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start start', 'end start'] });
  // Image drifts up slower than the page and gently scales — subtle parallax.
  const imageY = useTransform(scrollYProgress, [0, 1], [0, -70]);
  const imageScale = useTransform(scrollYProgress, [0, 1], [1, 1.06]);
  const textY = useTransform(scrollYProgress, [0, 1], [0, 40]);
  const textOpacity = useTransform(scrollYProgress, [0, 0.9], [1, 0.2]);

  return (
    <section className="hero" ref={ref} id="top">
      <motion.div className="hero__inner" style={{ y: textY, opacity: textOpacity }}>
        <motion.h1
          className="hero__title"
          variants={stagger(0.06, 0.15)}
          initial="hidden"
          animate="show"
          style={{ perspective: 600 }}
        >
          {headline.map((word, i) => (
            <motion.span key={i} className="word" variants={wordReveal}>
              {word + (i < headline.length - 1 ? ' ' : '')}
            </motion.span>
          ))}
        </motion.h1>

        <motion.p
          className="hero__lead"
          variants={fadeUp}
          initial="hidden"
          animate="show"
          transition={{ delay: 0.75, duration: 0.7, ease }}
        >
          Short lessons in Yoruba, Hausa, Igbo, Swahili, Zulu and Amharic. Read about 700 places across Africa, meet
          the people who live there, and book your flight from the same app.
        </motion.p>

        <motion.div
          className="hero__actions"
          variants={fadeUp}
          initial="hidden"
          animate="show"
          transition={{ delay: 0.9, duration: 0.7, ease }}
        >
          <JoinButton source="hero" />
          <motion.a href="#how" className="btn btn--outline" whileHover={{ scale: 1.05 }} whileTap={{ scale: 0.97 }}>
            See how it works
          </motion.a>
        </motion.div>
      </motion.div>

      <motion.div
        className="hero__media"
        initial={{ opacity: 0, scale: 0.92, x: 40 }}
        animate={{ opacity: 1, scale: 1, x: 0 }}
        transition={{ delay: 0.3, duration: 1, ease }}
      >
        <motion.img
          src="/assets/shared/hero.webp"
          srcSet="/assets/shared/hero-960.webp 960w, /assets/shared/hero.webp 1280w"
          sizes="(min-width: 1024px) 720px, 100vw"
          alt="Young woman smiling at a language lesson on her phone, with a chat bubble, book, headphones and trophy around her"
          width={1280}
          height={720}
          style={{ y: imageY, scale: imageScale }}
          fetchPriority="high"
        />
      </motion.div>
    </section>
  );
}
