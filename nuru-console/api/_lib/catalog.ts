// Language capability registry (spec §6) and voices. One place for every surface: console, /v1 API,
// lesson factory and delivery. Separate STT / TTS / live flags; never one generic "supported" flag.
//
// Source: ElevenLabs official docs, checked 2026-12-07:
//   TTS  elevenlabs.io/docs/overview/models          (Eleven v4 / v4 Turbo list, Eleven v3 list)
//   STT  elevenlabs.io/docs/capabilities/speech-to-text (Scribe v3 list)
// "Listed by the provider" is not "approved": every language starts experimental until native speakers
// pass it (spec §1, §9). live is false everywhere until the live gateway is validated end to end.
export type Lang = {
  code: string; name: string; native: string; region: string;
  el?: string;                       // ElevenLabs language code (only when TTS or STT is listed)
  tts: boolean; ttsModel?: 'eleven_v4' | 'eleven_v3';
  stt: boolean;
  live: false;
  quality: 'experimental' | 'beta' | 'approved' | 'disabled';
  experimental?: boolean;            // kept for older UI code; true unless quality is approved
  notes?: string;
};

const L = (code: string, name: string, native: string, region: string, el: string | undefined, tts: '' | 'v4' | 'v3', stt: boolean, notes = ''): Lang => ({
  code, name, native, region, el, tts: !!tts, ttsModel: tts === 'v4' ? 'eleven_v4' : tts === 'v3' ? 'eleven_v3' : undefined,
  stt, live: false, quality: 'experimental', experimental: true, notes,
});

export const LANGS: Lang[] = [
  L('eng', 'English', 'English', 'Global', 'en', 'v4', true),
  L('fra', 'French', 'Français', 'Global', 'fr', 'v4', true),
  L('swa', 'Swahili', 'Kiswahili', 'East Africa', 'sw', 'v4', true, 'Pilot language.'),
  L('hau', 'Hausa', 'Harshen Hausa', 'West Africa', 'ha', 'v4', true),
  L('yor', 'Yoruba', 'Èdè Yorùbá', 'West Africa', 'yo', 'v3', false, 'TTS in Eleven v3 only. STT status unclear in provider docs.'),
  L('ibo', 'Igbo', 'Asụsụ Igbo', 'West Africa', 'ig', '', true, 'No ElevenLabs TTS model. Text lessons only; transcription listed.'),
  L('zul', 'Zulu', 'isiZulu', 'Southern Africa', 'zu', 'v4', true),
  L('xho', 'Xhosa', 'isiXhosa', 'Southern Africa', 'xh', '', true, 'No ElevenLabs TTS model. Transcription listed.'),
  L('afr', 'Afrikaans', 'Afrikaans', 'Southern Africa', 'af', 'v4', true),
  L('sna', 'Shona', 'chiShona', 'Southern Africa', 'sn', 'v4', true),
  L('nya', 'Chichewa', 'Chichewa', 'Southern Africa', 'ny', 'v3', true, 'TTS in Eleven v3 only.'),
  L('amh', 'Amharic', 'አማርኛ', 'East Africa', 'am', 'v4', true, "Ge'ez script."),
  L('som', 'Somali', 'Soomaali', 'East Africa', 'so', 'v4', true),
  L('lug', 'Luganda', 'Oluganda', 'East Africa', 'lg', 'v4', true),
  L('kam', 'Kamba', 'Kikamba', 'East Africa', 'kam', 'v4', false),
  L('lin', 'Lingala', 'Lingála', 'Central Africa', 'ln', 'v4', true),
  L('wol', 'Wolof', 'Wolof', 'West Africa', 'wo', 'v4', true),
  L('ful', 'Fula (Pulaar)', 'Pulaar', 'West Africa', 'ff', 'v4', true),
  L('twi', 'Twi', 'Twi', 'West Africa', undefined, '', false, 'No ElevenLabs TTS or STT. Text lessons only.'),
  L('orm', 'Oromo', 'Afaan Oromoo', 'East Africa', undefined, '', false, 'No ElevenLabs TTS or STT. Text lessons only.'),
  L('kin', 'Kinyarwanda', 'Ikinyarwanda', 'East Africa', undefined, '', false, 'No ElevenLabs TTS or STT. Text lessons only.'),
  L('sot', 'Sesotho', 'Sesotho', 'Southern Africa', undefined, '', false, 'No ElevenLabs TTS or STT. Text lessons only.'),
  L('tsn', 'Setswana', 'Setswana', 'Southern Africa', undefined, '', false, 'No ElevenLabs TTS or STT. Text lessons only.'),
  L('mlg', 'Malagasy', 'Malagasy', 'Indian Ocean', undefined, '', false, 'No ElevenLabs TTS or STT. Text lessons only.'),
];
export const lang = (code: string) => LANGS.find((l) => l.code === code);

// Studio voices from our ElevenLabs workspace (console tools).
export const VOICES = [
  { id: 'C0KiHtVXjYRdjHRQE461', name: 'Ifeoma', style: 'Bold, upbeat, Nigerian', for: ['eng', 'yor', 'hau'] },
  { id: 'JMwQvjJt08OhYlPBWeyc', name: 'Tolani', style: 'Calm, clear, Nigerian', for: ['eng', 'yor', 'hau'] },
  { id: 'MHRTqlfOS52k295qTnau', name: 'Fatima', style: 'Kind, calm, Hausa', for: ['hau'] },
  { id: 'i5oE89JoUCpIgvSOemWx', name: 'Halima', style: 'Warm, unhurried, Swahili', for: ['swa'] },
  { id: 'Z7AcxChWJEFai8hz5vYZ', name: 'Marty', style: 'Warm, confident narrator', for: ['*'] },
  { id: 'CwhRBWXzGAHq8TQ4Fs17', name: 'Roger', style: 'Laid-back, resonant', for: ['*'] },
  { id: 'EXAVITQu4vr4xnSDxMaL', name: 'Sarah', style: 'Reassuring, confident', for: ['*'] },
  { id: 'JBFqnCBsd6RMkjVDRZzb', name: 'George', style: 'Warm storyteller', for: ['*'] },
];
export const DEFAULT_VOICE: Record<string, string> = { hau: 'MHRTqlfOS52k295qTnau', swa: 'i5oE89JoUCpIgvSOemWx' };
export const FALLBACK_VOICE = 'Z7AcxChWJEFai8hz5vYZ';

// Five-voice lesson catalogue (spec §4.1). The slots are product IDs, not a claim that five suitable voices
// exist for every language: each language maps only the voices it really has. Every mapping starts as a
// candidate until a native speaker approves it. A missing slot falls back to the same-gender primary.
export const VOICE_SLOTS = ['nuru_female_01', 'nuru_female_02', 'nuru_female_03', 'nuru_male_01', 'nuru_male_02'] as const;
export type Slot = (typeof VOICE_SLOTS)[number];
export type SlotVoice = { slot: Slot; name: string; gender: 'female' | 'male'; provider_voice_id: string; native: boolean; note: string };
export const LESSON_VOICES: Record<string, SlotVoice[]> = {
  swa: [
    { slot: 'nuru_female_01', name: 'Halima', gender: 'female', provider_voice_id: 'i5oE89JoUCpIgvSOemWx', native: false, note: 'Designed Swahili voice, Tanga cadence. Needs native approval.' },
    { slot: 'nuru_female_02', name: 'Sarah', gender: 'female', provider_voice_id: 'EXAVITQu4vr4xnSDxMaL', native: false, note: 'Multilingual voice, non-native accent. Keep only if native reviewers accept it.' },
    { slot: 'nuru_male_01', name: 'Daniel', gender: 'male', provider_voice_id: 'wH8tqJ1kiosLqV6XzghP', native: true, note: 'Library voice, Tanzanian standard accent.' },
    { slot: 'nuru_male_02', name: 'Mohammed', gender: 'male', provider_voice_id: 'ezWcjzmShLr2IarIA07u', native: true, note: 'Library voice, native Tanzanian speaker.' },
    // nuru_female_03: no third suitable female Swahili voice found yet (one library voice has no stated gender).
  ],
};
export function slotFallback(language: string, slot: string): SlotVoice | undefined {
  const vs = LESSON_VOICES[language] || [];
  const exact = vs.find((v) => v.slot === slot);
  if (exact) return exact;
  const gender = slot.includes('female') ? 'female' : 'male';
  return vs.find((v) => v.gender === gender) || vs[0];
}

// Eleven v4 audio tags: spoken delivery, not read aloud.
export const DELIVERY: Record<string, string> = { natural: '', excited: '[excited] ', whisper: '[whispers] ', warm_laugh: '[laughs] ' };

export const CATEGORIES = [
  'creator', 'founder', 'developer', 'educator', 'student', 'business', 'healthcare', 'ngo', 'researcher', 'government', 'other',
] as const;
export const SCOPES = ['tts', 'asr', 'translate', 'clone'] as const;
