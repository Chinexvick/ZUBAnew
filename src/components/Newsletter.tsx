import { motion } from 'framer-motion';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { WaitlistForm } from './WaitlistForm';

/** Waitlist band shown above the footer on every page. */
export function Newsletter() {
  return (
    <section className="section section--newsletter wrap" id="waitlist">
      <motion.div className="newsletter" variants={stagger(0.1)} initial="hidden" whileInView="show" viewport={viewport}>
        <motion.div className="newsletter__copy" variants={fadeUp}>
          <p className="eyebrow">WAITLIST</p>
          <h2 className="newsletter__title">Be first in line</h2>
          <p className="newsletter__text">Join the waitlist and we’ll send you one email the moment Zualingo opens its doors.</p>
        </motion.div>

        <motion.div className="newsletter__action" variants={fadeUp}>
          <WaitlistForm source="waitlist-section" />
        </motion.div>
      </motion.div>
    </section>
  );
}
