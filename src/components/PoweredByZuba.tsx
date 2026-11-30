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
        <img className="zuba__coin" src="/brand/zuba-coin.png" alt="ZUBA token" width={88} height={88} />
        <div className="zuba__copy">
          <p className="eyebrow eyebrow--light">POWERED BY ZUBA</p>
          <h2 className="zuba__title">Your points, gifts and tips run on ZUBA</h2>
          <p className="zuba__text">
            ZUBA is the token behind Zualingo. You earn it for lessons, receive it as gifts when people enjoy your posts,
            and keep it in the wallet built into the app.
          </p>
        </div>
        <a className="btn btn--white zuba__btn" href={ZUBA_URL} target="_blank" rel="noopener noreferrer">
          Visit zubatoken.com ↗
        </a>
      </motion.div>
    </section>
  );
}
