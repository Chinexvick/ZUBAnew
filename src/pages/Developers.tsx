import { motion } from 'framer-motion';
import { Link } from 'react-router-dom';
import { Icon } from '../components/Icon';
import { JoinButton } from '../components/JoinButton';
import { FaqList, FeatureGrid, Section } from '../components/ui';
import { ease, fadeUp, stagger, viewport } from '../lib/motion';
import { usePageMeta } from '../lib/usePageMeta';

const access = [
  { icon: 'chat', title: 'Nuru conversation model', text: 'Chat and reasoning in over 500 African languages, with an understanding of local culture, slang and code-switching.' },
  { icon: 'spark', title: 'Natural African voices', text: 'Text to speech that sounds like a real person from home, with authentic accents, tones and rhythm.' },
  { icon: 'users', title: 'Speech recognition', text: 'Speech to text that understands African accents, tonal languages and mixed-language conversation.' },
  { icon: 'link', title: 'Translation with meaning', text: 'Translate between African languages and English, French or Arabic while keeping tone, respect and idiom.' },
  { icon: 'book', title: 'Learning content', text: 'Lessons, quizzes and phrasebooks you can drop straight into your education product.' },
  { icon: 'pin', title: 'Culture & places knowledge', text: 'History, food, festivals and etiquette for places across Africa, ready to power travel and media apps.' },
] as const;

const useCases = [
  { icon: 'spark', title: 'AI apps & assistants', text: 'Build chatbots, tutors and assistants that talk to people in Yoruba, Swahili, Amharic, Zulu and hundreds more.' },
  { icon: 'phone', title: 'AI voice agents for calls', text: 'Answer and make phone calls with a natural African voice for bookings, reminders, sales and support, day and night.' },
  { icon: 'briefcase', title: 'African businesses', text: 'Serve every customer in their own language, from a Lagos bank to a Nairobi hospital or a Kigali online store.' },
  { icon: 'users', title: 'Global companies entering Africa', text: 'Launch in new African markets with support, onboarding and marketing that sound local from day one.' },
  { icon: 'card', title: 'Fintech & banking', text: 'Voice banking, payment help and fraud alerts in the language your customers actually speak.' },
  { icon: 'chat', title: 'Customer support & call centres', text: 'Multilingual agents, live call translation and transcripts that understand African accents.' },
  { icon: 'school', title: 'Education & edtech', text: 'Mother-tongue tutoring, reading support and language courses for schools and learning apps.' },
  { icon: 'heart', title: 'Health & public services', text: 'Clear health information, outreach and hotlines that reach people in their own language.' },
  { icon: 'leaf', title: 'Agriculture', text: 'Weather, market prices and farming advice delivered by voice to farmers in their local language.' },
  { icon: 'camera', title: 'Media & entertainment', text: 'Dubbing, subtitles and voice-overs for films, podcasts, games and ads in African languages.' },
  { icon: 'truck', title: 'Travel & hospitality', text: 'Guides, bookings and concierge support that greet every traveller like a local.' },
  { icon: 'store', title: 'E-commerce & delivery', text: 'Product search, order updates and delivery calls that work in the languages people shop in.' },
] as const;

const faqs = [
  { q: 'When will the Nuru API be available?', a: 'The Nuru API is not available to the public yet. Join the API waitlist and we will email you as soon as access opens.' },
  { q: 'Which languages does Nuru support?', a: 'Nuru understands and speaks over 500 African languages, from widely spoken languages like Swahili, Hausa, Yoruba, Amharic and Zulu to many smaller languages.' },
  { q: 'Can I get a custom voice or higher limits?', a: 'Yes. We work with teams on custom voices, fine-tuning and higher volumes. Contact our team to tell us what you need.' },
  { q: 'How do I get access?', a: 'Join the API waitlist. Early access opens to waitlist members first, and our team will be in touch with everything you need to get started.' },
];

export default function Developers() {
  usePageMeta();
  return (
    <>
      <section className="dhero">
        <img className="dhero__img" src="/assets/nuru/studio.webp" srcSet="/assets/nuru/studio-900.webp 900w, /assets/nuru/studio.webp 1600w" sizes="100vw" alt="" />
        <div className="dhero__inner">
          <motion.div className="dhero__copy" variants={stagger(0.08, 0.1)} initial="hidden" animate="show">
            <motion.p className="eyebrow eyebrow--light" variants={fadeUp}>
              NURU API · NOT AVAILABLE TO THE PUBLIC YET
            </motion.p>
            <motion.h1 className="dhero__title" variants={fadeUp}>
              Give your product an African voice.
            </motion.h1>
            <motion.p className="dhero__lead" variants={fadeUp}>
              The Nuru API is not available to the public yet. When it opens, you will be able to integrate Nuru, the AI that understands and speaks over 500 African languages, into your app, website or
              service. Natural voices that sound like real Africans, speech recognition that understands our accents, and
              translation that keeps the meaning.
            </motion.p>
            <motion.div className="dhero__actions" variants={fadeUp}>
              <JoinButton source="api-hero" className="btn btn--green dhero__btn">
                Join the API waitlist →
              </JoinButton>
              <Link to="/contact?topic=api" className="btn dhero__btn dhero__btn--ghost">
                Contact our team
              </Link>
            </motion.div>
          </motion.div>
        </div>
      </section>

      <Section eyebrow="WHAT YOU GET ACCESS TO" title="Everything that makes Nuru sound like home">
        <FeatureGrid items={[...access]} cols={3} />
      </Section>

      <Section eyebrow="SIMPLE TO INTEGRATE" title="A few lines of code">
        <div className="dcode">
          <motion.div className="dcode__copy" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
            <motion.p variants={fadeUp}>
              Send text or audio, choose a language and a voice, and get back a natural reply. Nuru handles tone marks,
              clicks, respect forms and mixed-language speech for you.
            </motion.p>
            <motion.ul variants={fadeUp}>
              <li>
                <Icon name="check" size={16} /> REST API with simple JSON
              </li>
              <li>
                <Icon name="check" size={16} /> Streaming voice replies
              </li>
              <li>
                <Icon name="check" size={16} /> SDKs for web and mobile
              </li>
            </motion.ul>
          </motion.div>
          <motion.pre
            className="dcode__block"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={viewport}
            transition={{ duration: 0.7, ease }}
            aria-label="Example request to the Nuru API"
          >
            <code>{`POST /v1/nuru/speak
{
  "language": "yo",
  "voice": "lagos-warm",
  "text": "Ẹ káàárọ̀, ẹ kú àbọ̀ sí Èkó!"
}

→ 200 OK
{
  "audio_url": "https://…/reply.mp3",
  "transcript": "Ẹ káàárọ̀, ẹ kú àbọ̀ sí Èkó!",
  "translation": "Good morning, welcome to Lagos!"
}`}</code>
          </motion.pre>
        </div>
      </Section>

      <Section eyebrow="USE CASES" title="What you can build with Nuru">
        <FeatureGrid items={[...useCases]} cols={3} />
      </Section>

      <Section eyebrow="QUESTIONS" title="Nuru API FAQ">
        <FaqList items={faqs} />
      </Section>
    </>
  );
}
