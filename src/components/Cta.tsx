import { useRef } from 'react';
import { motion, useScroll, useTransform } from 'framer-motion';
import { useWaitlist } from '../waitlist';

export function Cta() {
  const ref = useRef<HTMLElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start end', 'start 0.6'] });
  const scale = useTransform(scrollYProgress, [0, 1], [0.92, 1]);
  const opacity = useTransform(scrollYProgress, [0, 0.6], [0.4, 1]);
  const { open } = useWaitlist();
  const btnY = useTransform(scrollYProgress, [0, 1], [30, 0]);

  return (
    <section className="section section--cta wrap" id="join" ref={ref}>
      <motion.div className="cta" style={{ scale, opacity }}>
        <h2 className="cta__title">Your roots are calling</h2>
        <p className="cta__text">Join the waitlist and be among the first to learn with Zualingo.</p>
        <motion.button
          type="button"
          onClick={() => open('cta')}
          className="btn btn--white cta__btn"
          style={{ y: btnY }}
          whileHover={{ scale: 1.05 }}
          whileTap={{ scale: 0.97 }}
        >
          Join the waitlist →
        </motion.button>
      </motion.div>
    </section>
  );
}
