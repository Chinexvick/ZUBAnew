import { FeatureGrid } from './ui';
import { SectionHead } from './SectionHead';

const features = [
  { icon: 'spark', title: 'AI language tutor', text: 'Lessons that adapt to your level and pace, from your very first greeting to confident conversation.' },
  { icon: 'flag', title: 'History & heritage', text: 'Kingdoms, heroes, festivals and traditions, told in a way that makes you proud to know them.' },
  { icon: 'camera', title: 'Movies & folktales', text: 'Animated African folktales and hero stories that bring the language to life.' },
  { icon: 'star', title: 'Quizzes & challenges', text: 'Quick games and challenges that make practice feel like play, every single day.' },
  { icon: 'users', title: 'Live rooms & groups', text: 'Go live, host rooms, join groups and chat with people who share your roots or your curiosity.' },
  { icon: 'wallet', title: 'ZUBA wallet', text: 'Earn as you learn, receive gifts and tips, and keep it all in the wallet built into the app.' },
] as const;

export function Features() {
  return (
    <section className="section section--features wrap" id="features">
      <SectionHead
        eyebrow="ONE APP, ENDLESS JOURNEYS"
        title="More than a language app"
        subtitle="Zualingo brings together everything you need to learn, explore and belong."
      />
      <div className="features__grid">
        <FeatureGrid items={[...features]} cols={3} />
      </div>
    </section>
  );
}
