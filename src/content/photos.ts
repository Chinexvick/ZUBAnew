import type { PhotoSource } from '../components/Photo';

/** Stock photos (Pexels licence: free for commercial use, no attribution required). */
export const photos = {
  lagos: { pexels: 32656347, alt: 'Lagos city by the ocean', credit: 'onaopemipo Rufus / Pexels' },
  accra: { pexels: 6374574, alt: 'Black Star Square in Accra, Ghana', credit: 'Pexels' },
  nairobi: { pexels: 9833514, alt: 'Nairobi skyline from Uhuru Park', credit: 'Pexels' },
} satisfies Record<string, PhotoSource>;
