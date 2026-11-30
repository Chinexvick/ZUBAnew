import { motion } from 'framer-motion';
import { Link } from 'react-router-dom';
import { JoinButton } from '../components/JoinButton';
import { FeatureGrid, Section } from '../components/ui';
import { ease, fadeUp, stagger, viewport } from '../lib/motion';
import { usePageMeta } from '../lib/usePageMeta';

const img = (name: string) => ({ src: `/assets/nuru/${name}.webp`, srcSet: `/assets/nuru/${name}-900.webp 900w, /assets/nuru/${name}.webp 1600w` });

const abilities = [
  { icon: 'chat', title: 'Talks like a local', text: 'Warm, natural speech with real African accents, the right tone and the respect forms elders expect.' },
  { icon: 'spark', title: 'Translates the meaning', text: 'Not just words. Nuru carries proverbs, humour and politeness across languages so nothing gets lost.' },
  { icon: 'book', title: 'Teaches at your pace', text: 'A patient tutor that listens to you speak, corrects you kindly and builds every lesson around you.' },
  { icon: 'pin', title: 'Guides your travels', text: 'Ask how to bargain in Kumasi, what to wear in Lalibela or how to greet a host in Kano.' },
  { icon: 'flag', title: 'Knows the culture', text: 'Festivals, food, history and etiquette from across the continent, explained the way a friend would.' },
  { icon: 'heart', title: 'Remembers you', text: 'Your languages, your goals and your progress, so every conversation picks up where you left off.' },
] as const;

const gallery = [
  { name: 'beach', caption: 'Learning Swahili on the shores of Zanzibar', alt: 'Nuru the AI robot waving on a white sand beach in Zanzibar' },
  { name: 'safari', caption: 'On safari in Tanzania, naming everything in Swahili', alt: 'Nuru the AI robot waving beside a safari jeep and elephants' },
  { name: 'road', caption: 'Road-tripping through the savanna', alt: 'Nuru the AI robot standing on a dusty savanna road with a safari jeep behind' },
];

const chat = [
  { me: true, text: 'How do I greet my grandmother in Swahili?' },
  { me: false, text: 'Say “Shikamoo, bibi.” It’s the respectful greeting for an elder. She’ll answer “Marahaba.” 😊' },
  { me: true, text: 'And how do I say thank you in Yoruba to an elder?' },
  { me: false, text: '“E se.” The “E” shows respect. With a friend you can just say “O se.”' },
];

export default function Nuru() {
  usePageMeta();
  return (
    <>
      <section className="nhero">
        <div className="nhero__inner">
          <motion.div className="nhero__copy" variants={stagger(0.08, 0.1)} initial="hidden" animate="show">
            <motion.p className="eyebrow" variants={fadeUp}>
              MEET NURU
            </motion.p>
            <motion.h1 className="nhero__title" variants={fadeUp}>
              The AI that understands Africa.
            </motion.h1>
            <motion.p className="nhero__lead" variants={fadeUp}>
              Nuru understands and speaks over 500 African languages, and sounds like someone from home. Ask, chat, learn
              and explore with an AI that knows the words, the accents and the stories behind them.
            </motion.p>
            <motion.div className="nhero__actions" variants={fadeUp}>
              <JoinButton source="nuru-hero" className="btn btn--green nhero__btn">
                Talk to Nuru first →
              </JoinButton>
              <Link to="/developers" className="btn btn--outline nhero__btn">
                Use the Nuru API
              </Link>
            </motion.div>
          </motion.div>
          <motion.div
            className="nhero__media"
            initial={{ opacity: 0, scale: 0.94, y: 20 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            transition={{ duration: 0.9, ease, delay: 0.2 }}
          >
            <img
              src="/assets/shared/zuba-ai.webp"
              srcSet="/assets/shared/zuba-ai-960.webp 960w, /assets/shared/zuba-ai.webp 1280w"
              sizes="(min-width: 1024px) 640px, 100vw"
              alt="Nuru, a friendly white AI robot powered by ZUBA, waving with speech bubbles in Yoruba, Swahili and Zulu"
              width={1280}
              height={720}
            />
          </motion.div>
        </div>
      </section>

      <Section eyebrow="500+ LANGUAGES" title="Sounds real. Sounds like home.">
        <div className="nvoice">
          <motion.div className="prose" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
            <motion.p variants={fadeUp}>
              Most voice assistants speak African languages like visitors reading from a phrasebook. Nuru was built to sound
              like a real African: the musical rise and fall of Yoruba tones, the clicks of isiZulu, the gentle respect of a
              Swahili greeting to an elder.
            </motion.p>
            <motion.p variants={fadeUp}>
              Speak to Nuru in the language you grew up with, or the one you’re learning, and it answers naturally, out loud,
              the way a friend from home would. It understands slang, mixed languages and Pidgin, because that is how people
              really talk.
            </motion.p>
          </motion.div>
          <motion.div className="nchat" variants={stagger(0.25)} initial="hidden" whileInView="show" viewport={viewport} aria-label="Example conversation with Nuru">
            {chat.map((m, i) => (
              <motion.p key={i} className={`nchat__msg ${m.me ? 'nchat__msg--me' : ''}`} variants={fadeUp}>
                {!m.me && <span className="nchat__who">Nuru</span>}
                {m.text}
              </motion.p>
            ))}
          </motion.div>
        </div>
      </Section>

      <Section eyebrow="WHAT NURU CAN DO" title="Your guide to languages, places and people">
        <FeatureGrid items={[...abilities]} cols={3} />
      </Section>

      <Section eyebrow="NURU GOES WHERE YOU GO" title="From the coast to the savanna">
        <motion.ul className="ngallery" variants={stagger(0.1)} initial="hidden" whileInView="show" viewport={viewport}>
          {gallery.map((g, i) => (
            <motion.li key={g.name} className={`ngallery__item ${i === 0 ? 'ngallery__item--big' : ''}`} variants={fadeUp}>
              <img {...img(g.name)} sizes={i === 0 ? '(min-width: 1024px) 760px, 100vw' : '(min-width: 1024px) 380px, 100vw'} alt={g.alt} loading="lazy" decoding="async" />
              <span className="ngallery__cap">{g.caption}</span>
            </motion.li>
          ))}
        </motion.ul>
      </Section>

      <section className="psec">
        <div className="psec__inner">
          <motion.div
            className="nbuild"
            initial={{ opacity: 0, y: 30 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={viewport}
            transition={{ duration: 0.8, ease }}
          >
            <img className="nbuild__img" {...img('studio')} sizes="(min-width: 1024px) 1200px, 100vw" alt="Nuru the AI robot surrounded by glowing sound waves" loading="lazy" decoding="async" />
            <div className="nbuild__copy">
              <p className="eyebrow eyebrow--light">FOR DEVELOPERS · COMING SOON</p>
              <h2>Bring Nuru into your app</h2>
              <p>
                The Nuru API will let you add natural African voices, speech recognition, translation and cultural knowledge
                to your own products. Plans start at $35 a month.
              </p>
              <div className="nbuild__actions">
                <Link to="/developers" className="btn btn--white nbuild__btn">
                  Explore the Nuru API →
                </Link>
                <Link to="/contact?topic=api" className="btn nbuild__btn nbuild__btn--ghost">
                  Talk to our team
                </Link>
              </div>
            </div>
          </motion.div>
        </div>
      </section>
    </>
  );
}
