import { posts, findPost } from './content/blog';
import { helpTopics } from './content/help';

/**
 * Single source of truth for page metadata. Used by the client (usePageMeta) and by the
 * build-time prerender (scripts/prerender.mjs) so every page ships real HTML with the right
 * <title>, description, canonical URL, social preview and structured data.
 */
export const SITE_URL = 'https://zualingo.app';
export const SITE_NAME = 'Zualingo';
export const DEFAULT_TITLE = 'Zualingo — Your gateway to everything Africa';
export const DEFAULT_DESCRIPTION =
  'Learn any African language with Nuru, an AI that speaks over 500 African languages. Explore cultures and destinations, connect with locals and join the Zualingo waitlist.';
export const DEFAULT_IMAGE = `${SITE_URL}/og-image.jpg`;

export type PageMeta = {
  title?: string;
  description?: string;
  image?: string;
  type?: 'website' | 'article';
  noindex?: boolean;
};

const pages: Record<string, PageMeta> = {
  '/': {},
  '/about': {
    title: 'About us',
    description: 'Zualingo is building an app to learn African languages, explore places across Africa and meet the people who speak them.',
  },
  '/contact': {
    title: 'Contact us',
    description: 'Get in touch with the Zualingo team about the waitlist, partnerships, press or feedback.',
  },
  '/help': {
    title: 'Help center',
    description: 'Answers to common questions about Zualingo, the waitlist, languages, Nuru and Premium.',
  },
  '/developers': {
    title: 'Nuru API',
    description: 'Integrate Nuru, the AI that understands and speaks over 500 African languages, into your product. Natural African voices, speech recognition and translation. Coming soon.',
  },
  '/nuru': {
    title: 'Meet Nuru, the AI that understands Africa',
    description: 'Nuru understands and speaks over 500 African languages and sounds like someone from home. Learn, translate, travel and explore with Nuru.',
  },
  '/explore': {
    title: 'Explore Africa',
    description: 'Discover destinations across Africa, their history and culture, and book your flight in the Zualingo app.',
  },
  '/community': {
    title: 'Community',
    description: 'Ask locals, meet people across Africa and the diaspora, and earn when people love the moments you share.',
  },
  '/pricing': {
    title: 'Pricing',
    description: 'Start free. Zualingo Premium unlocks every lesson, level and story: $4 a month, $16 for 6 months or $30 a year.',
  },
  '/blog': {
    title: 'Blog',
    description: 'Stories and tips on learning African languages, culture and places across the continent.',
  },
  '/privacy': { title: 'Privacy Policy', description: 'How Zualingo collects, uses and protects your personal data.' },
  '/terms': { title: 'Terms of Service', description: 'The terms that govern your use of the Zualingo app and website.' },
};

export const NOT_FOUND_META: PageMeta = { title: 'Page not found', noindex: true };

const pexelsImage = (id: number) =>
  `https://images.pexels.com/photos/${id}/pexels-photo-${id}.jpeg?auto=compress&cs=tinysrgb&w=1200&h=630&fit=crop`;

/** Every indexable route, used for prerendering and the sitemap. */
export const routes: string[] = [...Object.keys(pages), ...posts.map((p) => `/blog/${p.slug}`)];

export function metaFor(pathname: string): PageMeta {
  const path = normalise(pathname);
  if (pages[path]) return pages[path];
  const post = path.startsWith('/blog/') ? findPost(path.slice(6)) : undefined;
  if (post) {
    return {
      title: post.title,
      description: post.excerpt,
      image: post.image.pexels ? pexelsImage(post.image.pexels) : undefined,
      type: 'article',
    };
  }
  return NOT_FOUND_META;
}

export const fullTitle = (title?: string) => (title ? `${title} — ${SITE_NAME}` : DEFAULT_TITLE);
export const canonicalFor = (pathname: string) => `${SITE_URL}${normalise(pathname) === '/' ? '/' : normalise(pathname)}`;

function normalise(pathname: string) {
  const p = pathname.split(/[?#]/)[0].replace(/\/+$/, '');
  return p === '' ? '/' : p;
}

/** Page-specific structured data (the Organization block lives in index.html for every page). */
export function jsonLdFor(pathname: string): object[] {
  const path = normalise(pathname);
  const crumbs = (items: [string, string][]) => ({
    '@context': 'https://schema.org',
    '@type': 'BreadcrumbList',
    itemListElement: items.map(([name, url], i) => ({ '@type': 'ListItem', position: i + 1, name, item: `${SITE_URL}${url}` })),
  });

  if (path === '/') {
    return [
      { '@context': 'https://schema.org', '@type': 'WebSite', name: SITE_NAME, url: `${SITE_URL}/` },
      {
        '@context': 'https://schema.org',
        '@type': 'MobileApplication',
        name: SITE_NAME,
        operatingSystem: 'Android, iOS',
        applicationCategory: 'EducationalApplication',
        description: DEFAULT_DESCRIPTION,
        offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' },
      },
    ];
  }
  if (path === '/help') {
    return [
      {
        '@context': 'https://schema.org',
        '@type': 'FAQPage',
        mainEntity: helpTopics.flatMap((t) =>
          t.faqs.map((f) => ({ '@type': 'Question', name: f.q, acceptedAnswer: { '@type': 'Answer', text: f.a } })),
        ),
      },
      crumbs([['Home', '/'], ['Help center', '/help']]),
    ];
  }
  const post = path.startsWith('/blog/') ? findPost(path.slice(6)) : undefined;
  if (post) {
    return [
      {
        '@context': 'https://schema.org',
        '@type': 'BlogPosting',
        headline: post.title,
        description: post.excerpt,
        image: metaFor(path).image,
        datePublished: post.date,
        dateModified: post.date,
        author: { '@type': 'Organization', name: post.author },
        publisher: {
          '@type': 'Organization',
          name: SITE_NAME,
          logo: { '@type': 'ImageObject', url: `${SITE_URL}/icon-512.png` },
        },
        mainEntityOfPage: `${SITE_URL}${path}`,
      },
      crumbs([['Home', '/'], ['Blog', '/blog'], [post.title, path]]),
    ];
  }
  if (path === '/nuru' || path === '/developers') {
    return [
      {
        '@context': 'https://schema.org',
        '@type': 'SoftwareApplication',
        name: path === '/nuru' ? 'Nuru' : 'Nuru API',
        applicationCategory: path === '/nuru' ? 'EducationalApplication' : 'DeveloperApplication',
        description: pages[path].description,
        publisher: { '@type': 'Organization', name: SITE_NAME, url: `${SITE_URL}/` },
      },
      crumbs([['Home', '/'], [pages[path].title as string, path]]),
    ];
  }
  const meta = pages[path];
  return meta?.title ? [crumbs([['Home', '/'], [meta.title, path]])] : [];
}
