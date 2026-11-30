import { Community } from '../components/Community';
import { Connect } from '../components/Connect';
import { PageHero } from '../components/PageHero';
import { PoweredByZuba } from '../components/PoweredByZuba';
import { CtaBand } from '../components/ui';
import { usePageMeta } from '../lib/usePageMeta';

export default function CommunityPage() {
  usePageMeta();
  return (
    <>
      <PageHero
        eyebrow="COMMUNITY"
        title="A home for everyone who loves Africa."
        lead="Meet people who share your roots or your curiosity. Ask locals, make friends across the continent and the diaspora, go live, and earn when people love the moments you share."
        photo={{ pexels: 3569601, alt: 'Three friends laughing together around a laptop' }}
      />
      <Connect />
      <Community />
      <PoweredByZuba />
      <CtaBand title="Your people are waiting." text="Join the waitlist and be part of the Zualingo community from day one." />
    </>
  );
}
