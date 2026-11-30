import { motion } from 'framer-motion';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { Photo } from './Photo';
import { SectionHead } from './SectionHead';

/** Ask a local, and share your moments (and earn). Photos from Pexels. */
export function Connect() {
  return (
    <section className="section section--connect wrap" id="people">
      <SectionHead
        eyebrow="PEOPLE"
        title="Connect with people who live there"
        subtitle="Ask locals before you travel, make friends on the way, and share the best parts with people around the world."
      />

      <motion.div className="connect" variants={stagger(0.12)} initial="hidden" whileInView="show" viewport={viewport}>
        <motion.article className="connect__card" variants={fadeUp}>
          <div className="connect__media">
            <Photo pexels={6569952} alt="A smiling young woman in Ghana" sizes="(min-width: 1024px) 600px, 100vw" maxWidth={1200} />
            <div className="chat" aria-hidden>
              <p className="chat__msg chat__msg--me">Landing in Accra on Friday. Where should I eat on my first night?</p>
              <p className="chat__msg">Akwaaba! Come to Osu, I’ll show you my favourite kelewele spot 😄</p>
            </div>
          </div>
          <div className="connect__body">
            <p className="eyebrow">ASK LOCALS</p>
            <h3>Ask someone who lives there</h3>
            <p>
              Planning a trip or stuck on a word? Ask people who live in the city you’re visiting. Get real tips on where
              to eat, what to wear and how to say it, then meet up when you land.
            </p>
          </div>
        </motion.article>

        <motion.article className="connect__card" variants={fadeUp}>
          <div className="connect__media">
            <Photo pexels={5050488} alt="Two friends lying on a picnic blanket taking a selfie" sizes="(min-width: 1024px) 600px, 100vw" maxWidth={1200} />
            <div className="earn" aria-hidden>
              <img src="/brand/zuba-coin.png" alt="" width={28} height={28} />
              <span>
                <strong>+250 ZUBA</strong> gift received
              </span>
            </div>
          </div>
          <div className="connect__body">
            <p className="eyebrow">SHARE &amp; EARN</p>
            <h3>Share your moments with amazing people worldwide</h3>
            <p>
              Post photos and videos from your trips, go live and join rooms with people across the world. When people
              love what you share, they send gifts and tips, so you earn money while sharing your best moments.
            </p>
          </div>
        </motion.article>
      </motion.div>
    </section>
  );
}
