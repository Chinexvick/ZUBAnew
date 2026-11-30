import { Flights } from '../components/Flights';
import { ItemMarquee } from '../components/ItemMarquee';
import { PageHero } from '../components/PageHero';
import { Travel } from '../components/Travel';
import { CtaBand, Section } from '../components/ui';
import { posts } from '../content/blog';
import { PostCard } from './Blog';
import { usePageMeta } from '../lib/usePageMeta';

export default function Explore() {
  usePageMeta();
  const stories = posts.slice(0, 3);
  return (
    <>
      <PageHero
        eyebrow="EXPLORE"
        title="See Africa through the eyes of the people who live there."
        lead="White-sand islands and rock-hewn churches, roaring waterfalls and markets that never sleep. Discover the places behind every language, learn their history and plan the journey of a lifetime."
        photo={{ pexels: 27878404, alt: 'Aerial view of Victoria Falls and the Zambezi river' }}
      />
      <Travel />
      <ItemMarquee />
      <Flights />
      <Section eyebrow="STORIES" title="Long reads from across the continent">
        <ul className="bgrid">
          {stories.map((p) => (
            <li key={p.slug}>
              <PostCard post={p} />
            </li>
          ))}
        </ul>
      </Section>
      <CtaBand title="Your next adventure starts with hello." text="Join the waitlist and start learning the language of the place you dream of." />
    </>
  );
}
