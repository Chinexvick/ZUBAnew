import { motion } from 'framer-motion';
import { Link } from 'react-router-dom';
import { JoinButton } from '../components/JoinButton';
import { useWaitlist } from '../waitlist';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { usePageMeta } from '../lib/usePageMeta';
import { NuruOrb, useNuruVoice } from '../components/NuruOrb';

type Pose = 'wave' | 'teach' | 'thumbs' | 'think' | 'jump' | 'call' | 'guide' | 'phone' | 'sit';

const POSES: Record<Pose, { w: number; h: number; alt: string }> = {
  wave: { w: 528, h: 621, alt: 'Nuru, the Zualingo AI robot, waving' },
  teach: { w: 494, h: 620, alt: 'Nuru holding a book and teaching' },
  thumbs: { w: 471, h: 620, alt: 'Nuru giving a thumbs-up' },
  think: { w: 390, h: 620, alt: 'Nuru thinking with a hand on its chin' },
  jump: { w: 572, h: 620, alt: 'Nuru jumping for joy' },
  call: { w: 479, h: 620, alt: 'Nuru wearing a headset and answering a call' },
  guide: { w: 378, h: 620, alt: 'Nuru reading a travel map like a guide' },
  phone: { w: 474, h: 620, alt: 'Nuru showing a phone screen' },
  sit: { w: 500, h: 620, alt: 'Nuru sitting cross-legged and waving' },
};

function src(pose: Pose) {
  if (pose === 'wave') return { src: '/assets/nuru/nuru-cut.webp', srcSet: '/assets/nuru/nuru-cut-270.webp 270w, /assets/nuru/nuru-cut.webp 540w' };
  return { src: `/assets/nuru/pose-${pose}.webp`, srcSet: `/assets/nuru/pose-${pose}-300.webp 240w, /assets/nuru/pose-${pose}.webp 480w` };
}

function Nuru({ pose = 'wave', className = '', sizes = '(min-width: 1024px) 320px, 60vw', lazy = true }: { pose?: Pose; className?: string; sizes?: string; lazy?: boolean }) {
  const p = POSES[pose];
  return (
    <img className={`nuru-fig ${className}`} {...src(pose)} sizes={sizes} width={p.w} height={p.h} alt={p.alt}
      loading={lazy ? 'lazy' : undefined} decoding="async" />
  );
}

const moods: { pose: Pose; title: string; text: string }[] = [
  { pose: 'jump', title: 'Celebrates with you', text: 'Every new word and every streak.' },
  { pose: 'sit', title: 'Here any time', text: 'Morning, midnight, on the bus.' },
  { pose: 'think', title: 'Patient every time', text: 'Explains again until it clicks.' },
  { pose: 'thumbs', title: 'Always encouraging', text: 'Mistakes are how we learn.' },
];

function Chip({ children, className = '' }: { children: string; className?: string }) {
  return (
    <span className={`nchip ${className}`}>
      <i aria-hidden /> {children}
    </span>
  );
}

function Prompt({ text }: { text: string }) {
  return (
    <span className="nprompt" aria-hidden>
      <span>{text}</span>
      <b>
        <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round">
          <path d="M5 12h14M13 6l6 6-6 6" />
        </svg>
      </b>
    </span>
  );
}

const jobs: { title: string; text: string; chip: string; prompt: string; pose: Pose }[] = [
  { title: 'I teach', text: 'Any African language, out loud. I listen to you speak, correct you kindly and build every lesson around you.', chip: 'Yoruba lesson ready', prompt: 'Teach me to greet my grandma in Yoruba', pose: 'teach' },
  { title: 'I translate', text: 'Meaning, not just words. Proverbs, respect forms and humour arrive the way they were meant.', chip: 'Swahili proverb translated', prompt: 'What does “Haraka haraka haina baraka” mean?', pose: 'phone' },
  { title: 'I guide', text: 'Where to eat, what to wear and how to greet your host. I know the places behind every language.', chip: 'Lagos trip planned', prompt: 'Plan 3 days in Lagos for me', pose: 'guide' },
];

const prompts = [
  '“How do I say thank you in Igbo?”',
  '“Practise a market conversation in Hausa with me”',
  '“Tell me the story behind Lalibela’s churches”',
  '“Translate this Zulu song for my kids”',
  '“What should I eat first in Accra?”',
  '“Correct my Swahili pronunciation”',
  '“Help me write a birthday message in Amharic”',
];

const voices = [
  { id: 'yo', lang: 'Yorùbá', url: '/assets/nuru/voice/yo.mp3', native: 'Ẹ káàbọ̀! Inú mi dùn púpọ̀ láti pàdé yín. Ẹ jẹ́ ká jọ sọ̀rọ̀.', en: 'Welcome! I’m so happy to meet you. Let’s talk together.' },
  { id: 'ha', lang: 'Hausa', url: '/assets/nuru/voice/ha.mp3', native: 'Sannu, barka da zuwa! Ina farin ciki da haduwa da ku.', en: 'Hello, welcome! I’m happy to meet you.' },
  { id: 'sw', lang: 'Kiswahili', url: '/assets/nuru/voice/sw.mp3', native: 'Karibu! Habari za asubuhi? Tuzungumze pamoja.', en: 'Welcome! Good morning? Let’s talk together.' },
];

function HearNuru() {
  const { level, playing, play } = useNuruVoice();
  const active = voices.find((v) => v.id === playing) ?? null;
  const shown = active ?? voices[0];
  return (
    <section className="nx-sec nx-hear" aria-labelledby="hear-h">
      <div className="nx-head">
        <h2 className="nx-h2" id="hear-h">Hear Nuru speak.</h2>
        <p className="nx-sub">Pick a language and listen. Watch the colours move with the voice.</p>
      </div>
      <div className="nx-hear__card">
        <NuruOrb level={level} speaking={!!active} className="nx-hear__orb" />
        <div className="nx-hear__tabs" role="group" aria-label="Choose a language to hear">
          {voices.map((v) => (
            <button key={v.id} type="button" className={`nx-hear__tab ${playing === v.id ? 'is-on' : ''}`} aria-pressed={playing === v.id} onClick={() => play(v.id, v.url)}>
              <span aria-hidden>{playing === v.id ? '■' : '▶'}</span> {v.lang}
            </button>
          ))}
        </div>
        <p className="nx-hear__native" lang={shown.id}>{shown.native}</p>
        <p className="nx-hear__en">{shown.en}</p>
        <p className="nx-hear__note" aria-live="polite">{active ? `Nuru is speaking ${active.lang}…` : 'Tap a language to hear Nuru.'}</p>
      </div>
    </section>
  );
}

const languages = ['Yoruba', 'Swahili', 'Hausa', 'Igbo', 'Zulu', 'Amharic'];

export default function NuruPage() {
  usePageMeta();
  const { open } = useWaitlist();
  return (
    <>
      {/* Hero */}
      <section className="nx-hero">
        <div className="nx-hero__inner">
          <motion.div className="nx-hero__copy" variants={stagger(0.08, 0.05)} initial="hidden" animate="show">
            <motion.h1 className="nx-h1" variants={fadeUp}>
              Hi, I’m Nuru.
              <br /><span className="nx-grad">I speak your language.</span>
            </motion.h1>
            <motion.p className="nx-lead" variants={fadeUp}>
              The AI that understands Africa. I speak over 500 African languages and sound like someone from home. Ask me
              anything, in any of them.
            </motion.p>
            <motion.div className="nx-actions" variants={fadeUp}>
              <JoinButton source="nuru-hero" className="nx-btn">
                Talk to Nuru first →
              </JoinButton>
              <Link to="/developers" className="nx-link">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden>
                  <circle cx="12" cy="12" r="9" />
                  <path d="m8.5 12 2.5 2.5 4.5-5" />
                </svg>
                Use the Nuru API
              </Link>
            </motion.div>
          </motion.div>

          <motion.div className="nx-stage nx-stage--hero" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.8, delay: 0.15 }}>
            <span className="nx-bubble">“How do I greet my grandma in Igbo?”</span>
            <Nuru className="nuru-fig--hero" sizes="(min-width: 1024px) 340px, 62vw" lazy={false} />
            <Chip className="nchip--a">Igbo lesson ready</Chip>
            <Chip className="nchip--b">Spoken out loud</Chip>
            <Chip className="nchip--c">Kedu, nne m!</Chip>
            <Prompt text="Ask Nuru anything…" />
          </motion.div>
        </div>
        <p className="nx-trust">
          Speaks <strong>500+</strong> African languages, including{' '}
          {languages.map((l, i) => (
            <span key={l}>
              <u>{l}</u>
              {i < languages.length - 1 ? ', ' : ' '}
            </span>
          ))}
          and many more.
        </p>
      </section>

      <HearNuru />

      {/* Three jobs */}
      <section className="nx-sec">
        <div className="nx-head">
          <h2 className="nx-h2">Three things. Just ask me.</h2>
          <p className="nx-sub">You tell me what you need. I do it in your language.</p>
        </div>
        <motion.ul className="nx-jobs" variants={stagger(0.12)} initial="hidden" whileInView="show" viewport={viewport}>
          {jobs.map((j) => (
            <motion.li key={j.title} className="nx-job" variants={fadeUp}>
              <div className="nx-stage nx-stage--card">
                <Nuru pose={j.pose} className="nuru-fig--card" sizes="(min-width: 1024px) 220px, 50vw" />
                <Chip className="nchip--top">{j.chip}</Chip>
                <Prompt text={j.prompt} />
              </div>
              <h3 className="nx-h3">{j.title}</h3>
              <p className="nx-p">{j.text}</p>
              <button type="button" className="nx-try" onClick={() => open(`nuru-${j.title.split(' ')[1]}`)}>
                Try it now →
              </button>
            </motion.li>
          ))}
        </motion.ul>
      </section>

      {/* Across Zualingo (dark) */}
      <section className="nx-dark">
        <div className="nx-head nx-head--light">
          <h2 className="nx-h2">I’m with you across all of Zualingo.</h2>
          <p className="nx-sub">Lessons, places, friends and trips. I help with every part of the app.</p>
        </div>
        <motion.div className="nx-app" initial={{ opacity: 0, y: 30 }} whileInView={{ opacity: 1, y: 0 }} viewport={viewport} transition={{ duration: 0.8 }}>
          <div className="nx-app__screens">
            <img src="/assets/app/q1sel.webp" alt="Choosing a language in the Zualingo app" loading="lazy" />
            <img src="/assets/app/intro2.webp" alt="Discovering places across Africa in Zualingo" loading="lazy" />
            <img src="/assets/app/ready.webp" alt="A personal learning path ready in Zualingo" loading="lazy" />
          </div>
          <span className="nx-tag nx-tag--1">Learn</span>
          <span className="nx-tag nx-tag--2">Explore</span>
          <span className="nx-tag nx-tag--3">Connect</span>
          <Nuru pose="thumbs" className="nuru-fig--app" sizes="(min-width: 1024px) 260px, 40vw" />
          <Chip className="nchip--app">Helping across the app</Chip>
        </motion.div>
        <div className="nx-center">
          <JoinButton source="nuru-dark" className="nx-btn nx-btn--light">
            Try it now
          </JoinButton>
        </div>
      </section>

      {/* Things you can tell me */}
      <section className="nx-sec">
        <div className="nx-head">
          <h2 className="nx-h2">Things you can tell me.</h2>
        </div>
        <div className="nx-tell">
          <Nuru pose="think" className="nuru-fig--tell" sizes="(min-width: 1024px) 200px, 40vw" />
          <div className="nx-tell__box" aria-label="Example requests for Nuru">
            <ul className="nx-tell__list">
              {[...prompts, ...prompts].map((p, i) => (
                <li key={i} aria-hidden={i >= prompts.length}>
                  {p}
                </li>
              ))}
            </ul>
          </div>
        </div>
      </section>

      {/* Moods */}
      <section className="nx-sec nx-sec--tint">
        <div className="nx-head">
          <h2 className="nx-h2">A friend in every mood.</h2>
          <p className="nx-sub">Patient, cheerful and always on your side.</p>
        </div>
        <motion.ul className="nx-moods" variants={stagger(0.1)} initial="hidden" whileInView="show" viewport={viewport}>
          {moods.map((m) => (
            <motion.li key={m.pose} className="nx-mood" variants={fadeUp}>
              <div className="nx-mood__stage">
                <Nuru pose={m.pose} className="nuru-fig--mood" sizes="(min-width: 1024px) 200px, 40vw" />
              </div>
              <h3 className="nx-h3">{m.title}</h3>
              <p className="nx-p">{m.text}</p>
            </motion.li>
          ))}
        </motion.ul>
      </section>

      {/* Quote */}
      <section className="nx-quote">
        <blockquote>
          <p>“Ẹ káàbọ̀. Karibu. Sannu da zuwa. Wherever you’re from, welcome home.”</p>
          <footer>
            <img src="/assets/nuru/pose-jump-300.webp" alt="" width={36} height={36} /> <strong>Nuru</strong> · speaks 500+ African languages
          </footer>
        </blockquote>
      </section>

      {/* API band */}
      <section className="section wrap">
        <div className="nbuild">
          <img className="nbuild__img" src="/assets/nuru/studio.webp" srcSet="/assets/nuru/studio-900.webp 900w, /assets/nuru/studio.webp 1600w" sizes="(min-width: 1024px) 1100px, 100vw" alt="Nuru in a studio surrounded by glowing sound waves" loading="lazy" />
          <div className="nbuild__copy">
            <p className="eyebrow eyebrow--light">FOR DEVELOPERS · NOT AVAILABLE TO THE PUBLIC YET</p>
            <h2>Bring Nuru into your app</h2>
            <p>
              The Nuru API is not available to the public yet. When it opens, developers will be able to add natural African
              voices, speech recognition, translation and cultural knowledge to their own products.
            </p>
            <p>
              Build voice agents that answer customer calls, tutors that teach in a child’s mother tongue, support desks,
              dubbing and voice-overs, or farming and health information read aloud in local languages.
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
        </div>
      </section>
    </>
  );
}
