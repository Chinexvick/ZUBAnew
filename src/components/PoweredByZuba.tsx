import { motion } from 'framer-motion';
import { ease, viewport } from '../lib/motion';

export const ZUBA_URL = 'https://zubatoken.com';

/** "Powered by ZUBA" band linking to zubatoken.com. */
export function PoweredByZuba() {
  return (
    <section className="section section--zuba wrap" id="zuba">
      <motion.div
        className="zuba"
        initial={{ opacity: 0, y: 30 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={viewport}
        transition={{ duration: 0.7, ease }}
      >
        <img className="zuba__coin" src="/brand/zuba-logo@2x.png" alt="ZUBA" width={56} height={56} />
        <div className="zuba__copy">
          <p className="eyebrow eyebrow--light">POWERED BY ZUBA</p>
          <h2 className="zuba__title">Nuru, rewards and your wallet run on ZUBA</h2>
          <p className="zuba__text">
            ZUBA powers Nuru, the AI that speaks over 500 African languages, the rewards you earn for learning, and the gifts
            and tips people send when they love what you share. It all lives in the wallet built into Zualingo.
          </p>
        </div>
        <a className="btn btn--white zuba__btn" href={ZUBA_URL} target="_blank" rel="noopener noreferrer">
          Visit zubatoken.com ↗
        </a>
      </motion.div>
    </section>
  );
}
