import { PageHero } from '../components/PageHero';
import { Pricing } from '../components/Pricing';
import { FaqList, Section } from '../components/ui';
import { helpTopics } from '../content/help';
import { usePageMeta } from '../lib/usePageMeta';

export default function PricingPage() {
  usePageMeta();
  const faqs = helpTopics.find((t) => t.id === 'premium')?.faqs ?? [];
  return (
    <>
      <PageHero
        eyebrow="PRICING"
        title="Start free. Go further with Premium."
        lead="Learn, explore and connect for free. When you are ready, Premium unlocks every lesson, level and story, and you can even gift it to someone you love."
      />
      <Pricing />
      <Section eyebrow="QUESTIONS" title="Premium">
        <FaqList items={faqs} />
      </Section>
    </>
  );
}
