import { motion } from 'framer-motion';
import { PageHero } from '../components/PageHero';
import { Photo } from '../components/Photo';
import { CtaBand, FeatureGrid, Section } from '../components/ui';
import { photos } from '../content/photos';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { usePageMeta } from '../lib/usePageMeta';

const offer = [
  { icon: 'book', title: 'Learn', text: 'AI-powered lessons in African languages, from your first greeting to fluent conversation.' },
  { icon: 'pin', title: 'Explore', text: 'Places across the continent, with the history, food and festivals behind them.' },
  { icon: 'users', title: 'Connect', text: 'Meet people, join groups and chats, share trips and go live.' },
  { icon: 'wallet', title: 'Earn', text: 'Earn ZUBA points as you learn. Your wallet is built in.' },
] as const;

export default function About() {
  usePageMeta();
  return (
    <>
      <PageHero
        eyebrow="ABOUT ZUALINGO"
        title="Every language carries a home. We help you find yours."
        lead="Zualingo is where language meets culture: learn African languages, discover the stories behind them, connect with the people who speak them and travel to the places they come from."
        photo={photos.lagos}
      />

      <Section eyebrow="OUR STORY" title="Why we are building Zualingo">
        <div className="split">
          <motion.div className="prose" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
            <motion.p variants={fadeUp}>
              Millions of people grow up hearing an African language at home but never learn to speak it well. Others
              move to a new city, marry into a new family or travel across the continent and wish they could say more
              than hello.
            </motion.p>
            <motion.p variants={fadeUp}>
              Most language apps leave these languages out. Zualingo puts them first, with lessons built around the
              phrases people actually use at home, at the market and at work.
            </motion.p>
            <motion.p variants={fadeUp}>
              Because a language is more than words, the app also takes you to the places where it is spoken and
              connects you with the people who speak it.
            </motion.p>
          </motion.div>
          <motion.div
            className="split__media"
            initial={{ opacity: 0, y: 30 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={viewport}
            transition={{ duration: 0.8 }}
          >
            <Photo {...photos.accra} sizes="(min-width: 1024px) 520px, 100vw" />
          </motion.div>
        </div>
      </Section>

      <Section eyebrow="WHAT YOU CAN DO" title="One app, four ways to grow">
        <FeatureGrid items={[...offer]} cols={4} />
      </Section>

      <CtaBand title="Be first to learn with Zualingo." text="Join the waitlist and we’ll let you in when the app opens." secondary={{ label: 'Contact us', to: '/contact' }} />
    </>
  );
}
