// Languages, voices and categories. Mirrors nuru-voice/nuru/platform/providers.py.
export type Lang = {
  code: string; name: string; native: string; region: string;
  el?: string;            // ElevenLabs language code
  aw?: string;            // Awarri language name
  primary: 'elevenlabs' | 'awarri';
  experimental?: boolean;
};

export const LANGS: Lang[] = [
  { code: 'swa', name: 'Swahili', native: 'Kiswahili', region: 'East Africa', el: 'sw', primary: 'elevenlabs' },
  { code: 'yor', name: 'Yoruba', native: 'Èdè Yorùbá', region: 'West Africa', el: 'yo', aw: 'yoruba', primary: 'elevenlabs' },
  { code: 'hau', name: 'Hausa', native: 'Harshen Hausa', region: 'West Africa', el: 'ha', aw: 'hausa', primary: 'elevenlabs' },
  { code: 'ibo', name: 'Igbo', native: 'Asụsụ Igbo', region: 'West Africa', el: 'ig', aw: 'igbo', primary: 'awarri', experimental: true },
  { code: 'pcm', name: 'Nigerian Pidgin', native: 'Naijá', region: 'West Africa', aw: 'pidgin', primary: 'awarri', experimental: true },
  { code: 'eng', name: 'Nigerian English', native: 'English (Nigeria)', region: 'West Africa', el: 'en', aw: 'english', primary: 'elevenlabs' },
  { code: 'zul', name: 'Zulu', native: 'isiZulu', region: 'Southern Africa', el: 'zu', primary: 'elevenlabs' },
  { code: 'afr', name: 'Afrikaans', native: 'Afrikaans', region: 'Southern Africa', el: 'af', primary: 'elevenlabs' },
  { code: 'sna', name: 'Shona', native: 'chiShona', region: 'Southern Africa', el: 'sn', primary: 'elevenlabs' },
  { code: 'amh', name: 'Amharic', native: 'አማርኛ', region: 'East Africa', el: 'am', primary: 'elevenlabs' },
  { code: 'som', name: 'Somali', native: 'Soomaali', region: 'East Africa', el: 'so', primary: 'elevenlabs' },
  { code: 'lug', name: 'Luganda', native: 'Oluganda', region: 'East Africa', el: 'lg', primary: 'elevenlabs' },
  { code: 'kam', name: 'Kamba', native: 'Kikamba', region: 'East Africa', el: 'kam', primary: 'elevenlabs' },
  { code: 'lin', name: 'Lingala', native: 'Lingála', region: 'Central Africa', el: 'ln', primary: 'elevenlabs' },
  { code: 'wol', name: 'Wolof', native: 'Wolof', region: 'West Africa', el: 'wo', primary: 'elevenlabs' },
  { code: 'ful', name: 'Fula (Pulaar)', native: 'Pulaar', region: 'West Africa', el: 'ff', primary: 'elevenlabs' },
];
export const lang = (code: string) => LANGS.find((l) => l.code === code);

// Voices from our ElevenLabs workspace. Awarri languages use Awarri's own voice.
export const VOICES = [
  { id: 'C0KiHtVXjYRdjHRQE461', name: 'Ifeoma', style: 'Bold, upbeat, Nigerian', for: ['eng', 'yor', 'ibo', 'hau'] },
  { id: 'JMwQvjJt08OhYlPBWeyc', name: 'Tolani', style: 'Calm, clear, Nigerian', for: ['eng', 'yor', 'ibo', 'hau'] },
  { id: 'MHRTqlfOS52k295qTnau', name: 'Fatima', style: 'Kind, calm, Hausa', for: ['hau'] },
  { id: 'i5oE89JoUCpIgvSOemWx', name: 'Halima', style: 'Warm, unhurried, Swahili', for: ['swa'] },
  { id: 'Z7AcxChWJEFai8hz5vYZ', name: 'Marty', style: 'Warm, confident narrator', for: ['*'] },
  { id: 'CwhRBWXzGAHq8TQ4Fs17', name: 'Roger', style: 'Laid-back, resonant', for: ['*'] },
  { id: 'EXAVITQu4vr4xnSDxMaL', name: 'Sarah', style: 'Reassuring, confident', for: ['*'] },
  { id: 'JBFqnCBsd6RMkjVDRZzb', name: 'George', style: 'Warm storyteller', for: ['*'] },
];
export const DEFAULT_VOICE: Record<string, string> = { hau: 'MHRTqlfOS52k295qTnau', swa: 'i5oE89JoUCpIgvSOemWx' };
export const FALLBACK_VOICE = 'Z7AcxChWJEFai8hz5vYZ';

// Eleven v4 audio tags: spoken delivery, not read aloud.
export const DELIVERY: Record<string, string> = { natural: '', excited: '[excited] ', whisper: '[whispers] ', warm_laugh: '[laughs] ' };

export const CATEGORIES = [
  'creator', 'founder', 'developer', 'educator', 'student', 'business', 'healthcare', 'ngo', 'researcher', 'government', 'other',
] as const;
export const SCOPES = ['tts', 'asr', 'translate', 'clone'] as const;
