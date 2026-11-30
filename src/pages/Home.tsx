import { Hero } from '../components/Hero';
import { Categories } from '../components/Categories';
import { ZubaAI } from '../components/ZubaAI';
import { HowItWorks } from '../components/HowItWorks';
import { Features } from '../components/Features';
import { Travel } from '../components/Travel';
import { ItemMarquee } from '../components/ItemMarquee';
import { Cta } from '../components/Cta';
import { usePageMeta } from '../lib/usePageMeta';

export default function Home() {
  usePageMeta();
  return (
    <>
      <Hero />
      <Categories />
      <ZubaAI />
      <HowItWorks />
      <Features />
      <Travel more />
      <ItemMarquee />
      <Cta />
    </>
  );
}
