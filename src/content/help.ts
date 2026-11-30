import type { IconName } from '../components/Icon';

export type HelpTopic = {
  id: string;
  icon: IconName;
  title: string;
  blurb: string;
  faqs: { q: string; a: string }[];
};

export const helpTopics: HelpTopic[] = [
  {
    id: 'getting-started',
    icon: 'spark',
    title: 'Getting started',
    blurb: 'What Zualingo is and how to get in early.',
    faqs: [
      {
        q: 'What is Zualingo?',
        a: 'Zualingo is an app for learning African languages and reconnecting with the cultures behind them. You get AI-powered lessons from beginner to fluent, stories of history and heritage, places to explore across Africa, people to meet and share moments with, and flights you can book when you are ready to go.',
      },
      {
        q: 'Is the app out yet?',
        a: 'Not yet. We are opening it to people on the waitlist first. Join the waitlist on this site and we will email you when it is ready.',
      },
      {
        q: 'How do I join the waitlist?',
        a: 'Enter your email in any “Join the waitlist” box on this site and press Join. You will see your place in line straight away.',
      },
      {
        q: 'Who is Nuru?',
        a: 'Nuru is the AI inside Zualingo. It understands and speaks over 500 African languages, so you can ask questions, translate phrases, practise conversations out loud and get lessons that adapt to you.',
      },
      {
        q: 'Is Zualingo free?',
        a: 'Yes. You can start learning for free. Premium unlocks every lesson and level.',
      },
    ],
  },
  {
    id: 'languages',
    icon: 'book',
    title: 'Languages & lessons',
    blurb: 'Which languages you can learn and how lessons work.',
    faqs: [
      {
        q: 'Which languages can I learn?',
        a: 'You can start with Yoruba, Hausa, Igbo, Swahili, Zulu and Amharic, and we keep adding more languages from across the continent.',
      },
      {
        q: 'I already speak a little. Do I start from zero?',
        a: 'No. When you sign up you tell us your level, from “I’m new here” to “I can discuss most topics in detail”, and we pick lessons to match.',
      },
      {
        q: 'What else is in the app besides lessons?',
        a: 'You can explore places across Africa with their history and photos, meet people, join groups and chats, share trips and go live.',
      },
    ],
  },
  {
    id: 'premium',
    icon: 'star',
    title: 'Premium',
    blurb: 'Plans, prices and what you unlock.',
    faqs: [
      {
        q: 'How much is Premium?',
        a: '$4 a month, $16 for 6 months or $30 a year.',
      },
      {
        q: 'What does Premium unlock?',
        a: 'Every lesson and level in the app. You can also gift Premium to any username.',
      },
      {
        q: 'What is ZUBA?',
        a: 'ZUBA is the official token that powers Zualingo. You earn ZUBA points for free while using the app or the API, and your points can become ZUBA tokens you can use in real life.',
      },
    ],
  },
  {
    id: 'waitlist-privacy',
    icon: 'lock',
    title: 'Waitlist & privacy',
    blurb: 'What happens to your email.',
    faqs: [
      {
        q: 'What do you do with my email?',
        a: 'We only use it to tell you when Zualingo opens and to share important launch news. We do not sell it or share it for advertising.',
      },
      {
        q: 'Can I remove my email from the waitlist?',
        a: 'Yes. Reply to any email from us, or write to us from the Contact page, and we will delete it.',
      },
    ],
  },
];
