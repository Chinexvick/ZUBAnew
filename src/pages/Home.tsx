import { Hero } from '../components/Hero';
import { Categories } from '../components/Categories';
import { HowItWorks } from '../components/HowItWorks';
import { Utility } from '../components/Utility';
import { Pricing } from '../components/Pricing';
import { ItemMarquee } from '../components/ItemMarquee';
import { Community } from '../components/Community';
import { Cta } from '../components/Cta';
import { Travel } from '../components/Travel';
import { Flights } from '../components/Flights';
import { Connect } from '../components/Connect';
import { PoweredByZuba } from '../components/PoweredByZuba';
import { Features } from '../components/Features';
import { ZubaAI } from '../components/ZubaAI';
import { ApiTeaser } from '../components/ApiTeaser';
import { usePageMeta } from '../lib/usePageMeta';

export default function Home() {
  usePageMeta();
  return (
    <>
      <Hero />
      <Categories />
      <ZubaAI />
      <HowItWorks />
      <Utility />
      <Features />
      <Travel />
      <ItemMarquee />
      <Flights />
      <Connect />
      <Community />
      <Pricing />
      <PoweredByZuba />
      <ApiTeaser />
      <Cta />
    </>
  );
}
