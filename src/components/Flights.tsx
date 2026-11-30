import { motion } from 'framer-motion';
import { ease, viewport } from '../lib/motion';
import { JoinButton } from './JoinButton';

const FLIGHT_PHOTO = 11278700; // Airplane wing above the clouds at sunset (Pexels)
const src = (w: number) => `https://images.pexels.com/photos/${FLIGHT_PHOTO}/pexels-photo-${FLIGHT_PHOTO}.jpeg?auto=compress&cs=tinysrgb&w=${w}`;

export function Flights() {
  return (
    <section className="section section--flights wrap" id="flights">
      <motion.div
        className="flights"
        initial={{ opacity: 0, y: 40 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={viewport}
        transition={{ duration: 0.8, ease }}
      >
        <img
          className="flights__img"
          src={src(1600)}
          srcSet={`${src(800)} 800w, ${src(1600)} 1600w, ${src(2200)} 2200w`}
          sizes="(min-width: 1024px) 1250px, 100vw"
          alt="Looking out of a plane window at the wing above the clouds at sunset"
          loading="lazy"
          decoding="async"
        />
        <div className="flights__copy">
          <p className="eyebrow eyebrow--light">FLIGHTS</p>
          <h2 className="flights__title">Fly to the places you’ve been dreaming about</h2>
          <p className="flights__text">
            When the lessons make you want to be there, book your flight right inside Zualingo. Land ready to greet,
            bargain, laugh and feel at home.
          </p>
          <JoinButton source="flights" className="btn btn--white flights__btn">
            Join the waitlist →
          </JoinButton>
        </div>
      </motion.div>
    </section>
  );
}
