import type { PhotoSource } from '../components/Photo';

/**
 * Blog content. Kept as structured data (not HTML) so it can be swapped for a CMS / backend
 * later: the API only needs to return posts in this same shape.
 */
export type Block =
  | { type: 'p'; text: string }
  | { type: 'h2'; text: string }
  | { type: 'h3'; text: string }
  | { type: 'ul'; items: string[] }
  | { type: 'ol'; items: string[] }
  | { type: 'quote'; text: string }
  | { type: 'callout'; title: string; text: string };

export type Post = {
  slug: string;
  title: string;
  excerpt: string;
  category: 'Learning' | 'Culture' | 'Travel' | 'Inside Zualingo';
  date: string; // ISO date
  author: string;
  image: PhotoSource;
  body: Block[];
};

const px = (pexels: number, alt: string): PhotoSource => ({ pexels, alt });

export const posts: Post[] = [
  {
    slug: 'how-to-say-hello-in-six-african-languages',
    title: 'How to say hello in six African languages',
    excerpt:
      'Yoruba, Hausa, Igbo, Swahili, Zulu and Amharic. One greeting in each, how to say it, and when to use it.',
    category: 'Learning',
    date: '2026-11-24',
    author: 'Zualingo Team',
    image: px(22711558, 'A busy covered market street in Marrakech'),
    body: [
      {
        type: 'p',
        text: 'A greeting is the smallest piece of a language and the one you will use most. Say it right and people relax, smile and often answer you with a few more words. These are the six languages you can choose when you start Zualingo, with one greeting for each.',
      },
      { type: 'h2', text: 'Yoruba: Báwo ni?' },
      {
        type: 'p',
        text: '“Báwo ni?” means “How is it?” and works as a friendly hello across south-west Nigeria, Benin and Togo. To an elder, greet with “Ẹ káàrọ̀” in the morning instead. The “Ẹ” at the start shows respect.',
      },
      { type: 'h2', text: 'Hausa: Sannu' },
      {
        type: 'p',
        text: '“Sannu” is a simple hello you will hear across northern Nigeria, Niger and parts of Ghana. In the morning people often ask “Ina kwana?”, which means “How did you sleep?”.',
      },
      { type: 'h2', text: 'Igbo: Ndewo' },
      {
        type: 'p',
        text: '“Ndewo” means hello in Igbo, spoken in south-east Nigeria. Follow it with “Kedu?” to ask how someone is. A common reply is “Ọ dị mma”, which means “It is fine”.',
      },
      { type: 'h2', text: 'Swahili: Habari?' },
      {
        type: 'p',
        text: '“Habari?” means “What news?” and is the everyday greeting in Kenya, Tanzania and Uganda. You will also hear “Jambo”, which is mostly used with visitors. Answer “Nzuri”, meaning “Good”.',
      },
      { type: 'h2', text: 'Zulu: Sawubona' },
      {
        type: 'p',
        text: '“Sawubona” is the Zulu hello used in South Africa. It literally means “I see you”. The usual reply is “Yebo, sawubona”, meaning “Yes, I see you too”.',
      },
      { type: 'h2', text: 'Amharic: Selam' },
      {
        type: 'p',
        text: '“Selam” (ሰላም) means peace and is the most common hello in Ethiopia. It works with friends, shopkeepers and strangers alike.',
      },
      {
        type: 'callout',
        title: 'Try it today',
        text: 'Pick one greeting and use it with someone who speaks the language. One real conversation teaches more than an hour of reading.',
      },
    ],
  },
  {
    slug: 'yoruba-greetings-for-every-time-of-day',
    title: 'Yoruba greetings for every time of day',
    excerpt: 'In Yoruba, how you greet someone depends on the time of day and who you are talking to. Here is the short version.',
    category: 'Culture',
    date: '2026-11-17',
    author: 'Zualingo Team',
    image: px(37405043, 'Lagos lagoon with a speedboat and the city behind'),
    body: [
      {
        type: 'p',
        text: 'Yoruba greetings change with the time of day. They also change with respect. When you greet an elder or someone you do not know well, you start with “Ẹ”. With a friend or someone younger, you use “O” instead, or drop it.',
      },
      {
        type: 'ul',
        items: [
          'Morning: “Ẹ káàrọ̀” (to an elder) or “Káàrọ̀” (to a friend).',
          'Afternoon: “Ẹ káàsán” or “Káàsán”.',
          'Evening: “Ẹ kú alẹ́” or “Kú alẹ́”.',
          'How are you?: “Báwo ni?”',
          'Thank you: “Ẹ ṣé” (to an elder) or “O ṣé” (to a friend).',
        ],
      },
      { type: 'h2', text: 'Why respect matters in a greeting' },
      {
        type: 'p',
        text: 'In many Yoruba homes, children kneel or bow when greeting their parents in the morning. You do not need to do that as a learner, but using “Ẹ” with older people shows that you understand the culture, not just the words.',
      },
      {
        type: 'quote',
        text: 'Getting the greeting right is the first sign that you are really learning the language.',
      },
      {
        type: 'p',
        text: 'Yoruba is one of the six languages you can pick when you start Zualingo. Lessons begin with greetings like these, then move to phrases used at home, at the market and at work.',
      },
    ],
  },
  {
    slug: 'swahili-phrases-for-your-first-trip-to-east-africa',
    title: 'Swahili phrases for your first trip to East Africa',
    excerpt: 'Ten words that will help you get around Nairobi, Zanzibar or Dar es Salaam, and make people smile while you do.',
    category: 'Travel',
    date: '2026-11-10',
    author: 'Zualingo Team',
    image: px(14408604, 'A beach with palm trees in Zanzibar'),
    body: [
      {
        type: 'p',
        text: 'Swahili is spoken by millions of people across Kenya, Tanzania, Uganda and beyond. You can travel without it, but a few words go a long way at markets, in taxis and with the people you meet.',
      },
      {
        type: 'ol',
        items: [
          'Habari? – How are you?',
          'Nzuri – Good / fine',
          'Asante (sana) – Thank you (very much)',
          'Karibu – Welcome / you are welcome',
          'Tafadhali – Please',
          'Ndiyo / Hapana – Yes / No',
          'Bei gani? – How much is it?',
          'Pole pole – Slowly, take it easy',
          'Hakuna matata – No worries',
          'Kwa heri – Goodbye',
        ],
      },
      { type: 'h2', text: 'Use them at the market' },
      {
        type: 'p',
        text: 'Start with “Habari?”, ask “Bei gani?”, and finish with “Asante sana”. Even if the rest of the conversation is in English, sellers notice the effort.',
      },
      {
        type: 'callout',
        title: 'Before you go',
        text: 'In Zualingo you can explore places like Zanzibar and Nairobi, read their history and learn the phrases you will need there.',
      },
    ],
  },
  {
    slug: 'build-a-language-habit-in-ten-minutes-a-day',
    title: 'Build a language habit in ten minutes a day',
    excerpt: 'You do not need hours. You need a small, fixed time and a reason to come back tomorrow.',
    category: 'Learning',
    date: '2026-11-03',
    author: 'Zualingo Team',
    image: px(11568265, 'A Maasai woman in traditional beads, Kilimanjaro Region'),
    body: [
      {
        type: 'p',
        text: 'Most people stop learning a language because they try to do too much at once. Short, daily practice is easier to keep and works better over time.',
      },
      { type: 'h2', text: 'Pick a fixed time' },
      {
        type: 'p',
        text: 'Tie your lesson to something you already do every day: your morning tea, the bus ride to work, or the ten minutes before you sleep.',
      },
      { type: 'h2', text: 'Learn phrases, not lists' },
      {
        type: 'p',
        text: 'Learn “How much is this?” instead of a list of numbers. Phrases you can use right away are easier to remember.',
      },
      { type: 'h2', text: 'Say it out loud' },
      {
        type: 'p',
        text: 'Many African languages are tonal, so the same word can mean different things depending on how you say it. Listen, repeat and record yourself.',
      },
      { type: 'h2', text: 'Use it with a real person' },
      {
        type: 'p',
        text: 'Greet a friend, a colleague or a shop owner in their language. Their reply is the best lesson you will get all day.',
      },
      {
        type: 'callout',
        title: 'How Zualingo helps',
        text: 'When you sign up you tell us your level, and we pick short lessons to match. You also earn ZUBA points as you go.',
      },
    ],
  },
  {
    slug: 'what-we-are-building-at-zualingo',
    title: 'What we are building at Zualingo',
    excerpt: 'One app to learn African languages, explore places across the continent and meet the people who speak them.',
    category: 'Inside Zualingo',
    date: '2026-10-27',
    author: 'Zualingo Team',
    image: px(20131678, 'Independence Arch in Accra, Ghana'),
    body: [
      {
        type: 'p',
        text: 'Most language apps treat African languages as an afterthought, if they include them at all. We are building Zualingo for people who want to speak Yoruba, Hausa, Igbo, Swahili, Zulu, Amharic and more, and to understand the places and people behind them.',
      },
      { type: 'h2', text: 'Learn' },
      {
        type: 'p',
        text: 'Lessons go from beginner to pro, with phrases used at home, at the market and at work. You choose your language and your level when you sign up.',
      },
      { type: 'h2', text: 'Explore' },
      {
        type: 'p',
        text: 'Discover Africa place by place: 700 places in 55 countries, each with its history and photos.',
      },
      { type: 'h2', text: 'Connect' },
      {
        type: 'p',
        text: 'Meet people, share trips, go live, host rooms and send gifts. Your wallet is built in and powered by ZUBA.',
      },
      {
        type: 'callout',
        title: 'Join the waitlist',
        text: 'We are opening Zualingo to people on the waitlist first. Add your email on this page to be one of them.',
      },
    ],
  },
];

export const findPost = (slug: string) => posts.find((p) => p.slug === slug);

/** Rough reading time based on ~220 words per minute. */
export function readingTime(post: Post) {
  const words = post.body
    .map((b) => ('text' in b ? b.text : 'items' in b ? b.items.join(' ') : '') + ('title' in b ? ` ${b.title}` : ''))
    .join(' ')
    .split(/\s+/).length;
  return Math.max(1, Math.round(words / 220));
}

export const formatDate = (iso: string) =>
  new Date(`${iso}T12:00:00`).toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' });
