import { motion } from 'framer-motion';
import { fadeUp, stagger, viewport } from '../lib/motion';
import { SectionHead } from './SectionHead';

const premium = ['✓ Every lesson and level unlocked', '✓ Gift Premium to any username', '✓ Pay by card or ZUBA'];

const plans = [
  { name: 'Free', price: '$0', per: '/forever', features: ['✓ Starter lessons', '✓ Explore places and history', '✓ Earn ZUBA points'] },
  { name: 'Monthly', price: '$4', per: '/month', features: premium },
  { name: '6 months', price: '$16', per: '/6 months', features: premium },
  { name: 'Yearly', price: '$30', per: '/year', features: ['✓ Best value', ...premium], featured: true },
];

export function Pricing() {
  return (
    <section className="section section--pricing wrap wrap--narrow" id="pricing">
      <SectionHead eyebrow="PLANS" gap={16} title="Pricing plans" subtitle="Start free. Go Premium to unlock every lesson, level and story." />

      <motion.div
        className="plans"
        variants={stagger(0.12)}
        initial="hidden"
        whileInView="show"
        viewport={viewport}
      >
        {plans.map((p) => (
          <motion.article
            key={p.name}
            className={`plan ${p.featured ? 'plan--featured' : ''}`}
            variants={fadeUp}
          >
            <h3 className="plan__name">{p.name}</h3>
            <div className="plan__price-row">
              <span className="plan__price">{p.price}</span>
              <span className="plan__per">{p.per}</span>
            </div>
            <ul className="plan__features">
              {p.features.map((f) => (
                <li key={f}>{f}</li>
              ))}
            </ul>
          </motion.article>
        ))}
      </motion.div>
    </section>
  );
}
