import { motion } from 'framer-motion';
import { Link } from 'react-router-dom';
import { Icon } from '../components/Icon';
import { JoinButton } from '../components/JoinButton';
import { PageHero } from '../components/PageHero';
import { FeatureGrid, Section } from '../components/ui';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { usePageMeta } from '../lib/usePageMeta';

const features = [
  { icon: 'chat', title: 'Translation & phrases', text: 'Everyday words and phrases in African languages, with the tone and respect forms that make them sound natural.' },
  { icon: 'spark', title: 'Pronunciation audio', text: 'Clear audio so your users hear how a greeting or phrase is really spoken.' },
  { icon: 'book', title: 'Lessons & quizzes', text: 'Ready-made lesson content and quiz questions you can drop into your own learning product.' },
  { icon: 'pin', title: 'Places & culture', text: 'History, food, festivals and customs for places across Africa, ready to power travel and culture features.' },
] as const;

export const apiPlans = [
  {
    name: 'Monthly',
    price: '$35',
    per: '/month',
    features: ['Full API access when we launch', 'Translation, audio and lesson content', 'Places and culture data', 'Email support'],
    cta: 'join' as const,
  },
  {
    name: 'Yearly',
    price: '$199',
    per: '/year',
    features: ['Everything in Monthly', 'Best value for growing teams', 'Early access to new languages', 'Priority email support'],
    cta: 'join' as const,
    featured: true,
  },
  {
    name: 'Enterprise',
    price: 'Custom',
    per: '',
    features: ['Custom access and limits', 'Dedicated support', 'Custom languages and content', 'Contracts and invoicing'],
    cta: 'contact' as const,
  },
];

export function ApiPlans() {
  return (
    <motion.div className="apiplans" variants={stagger(0.12)} initial="hidden" whileInView="show" viewport={viewport}>
      {apiPlans.map((p) => (
        <motion.article key={p.name} className={`apiplan ${p.featured ? 'apiplan--featured' : ''}`} variants={fadeUp}>
          <div className="apiplan__top">
            <h3>{p.name}</h3>
            {p.featured && <span className="apiplan__tag">Best value</span>}
          </div>
          <p className="apiplan__price">
            {p.price}
            {p.per && <span>{p.per}</span>}
          </p>
          <ul>
            {p.features.map((f) => (
              <li key={f}>
                <Icon name="check" size={16} /> {f}
              </li>
            ))}
          </ul>
          {p.cta === 'contact' ? (
            <Link to="/contact?topic=api" className="btn btn--outline apiplan__btn">
              Contact our team
            </Link>
          ) : (
            <JoinButton source={`api-${p.name.toLowerCase()}`} className="btn btn--green apiplan__btn">
              Join the API waitlist
            </JoinButton>
          )}
        </motion.article>
      ))}
    </motion.div>
  );
}

export default function Developers() {
  usePageMeta();
  return (
    <>
      <PageHero
        eyebrow="ZUALINGO API · COMING SOON"
        title="Build with African languages."
        lead="The Zualingo API will bring translation, pronunciation, lessons and cultural knowledge into your own app, website or classroom. Join the waitlist today, or talk to our team about custom access for your organisation."
      >
        <div className="dev__actions">
          <JoinButton source="api-hero" className="btn btn--green dev__btn">
            Join the API waitlist →
          </JoinButton>
          <Link to="/contact?topic=api" className="btn btn--outline dev__btn">
            Contact our team
          </Link>
        </div>
      </PageHero>

      <Section eyebrow="WHAT YOU’LL GET" title="Everything that powers Zualingo, ready for your product">
        <FeatureGrid items={[...features]} cols={4} />
      </Section>

      <Section eyebrow="PRICING" title="Simple plans for every team">
        <ApiPlans />
        <p className="dev__note">The API is not live yet. Prices are what we plan to charge at launch. Join the waitlist and we’ll email you first.</p>
      </Section>
    </>
  );
}
