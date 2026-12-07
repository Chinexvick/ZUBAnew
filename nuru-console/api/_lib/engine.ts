// Speech provider: ElevenLabs only, behind this adapter. Keys never leave the server.
import { LANGS, lang, DEFAULT_VOICE, FALLBACK_VOICE, DELIVERY, type Lang } from './catalog.js';
import { HttpError, bad, seal, sql } from './server.js';

const EL = 'https://api.elevenlabs.io';
const EL_MODEL = process.env.ELEVENLABS_MODEL || 'eleven_v4';
const EL_STT = process.env.ELEVENLABS_STT_MODEL || 'scribe_v3';

const needKey = (name: string) => {
  const v = process.env[name];
  if (!v) throw new HttpError(503, 'provider_unavailable', 'This voice engine is not connected yet.');
  return v;
};

async function call(url: string, init: RequestInit, ms = 45_000): Promise<Response> {
  const r = await fetch(url, { ...init, signal: AbortSignal.timeout(ms) });
  if (r.status === 429) throw new HttpError(429, 'provider_busy', 'The voice engine is busy. Try again in a moment.');
  if (r.status === 400 || r.status === 402) {
    const t = await r.text().catch(() => '');
    if (/INSUFFICIENT_CREDITS|credit/i.test(t)) throw new HttpError(503, 'provider_credits', 'This engine has run out of credits for now.');
    throw bad('The engine could not process that request.');
  }
  if (!r.ok) throw new HttpError(502, 'provider_error', 'The voice engine did not answer. Please try again.');
  return r;
}

export type Audio = { audio: Buffer; mime: string; engine: string; experimental: boolean };

// ---- text to speech ------------------------------------------------------------------------------
async function elevenSpeak(l: Lang, text: string, voice: string | undefined, delivery: string): Promise<Audio> {
  const key = needKey('ELEVENLABS_API_KEY');
  const v = voice || DEFAULT_VOICE[l.code] || FALLBACK_VOICE;
  const model = l.ttsModel === 'eleven_v3' ? 'eleven_v3' : EL_MODEL;
  const tag = model.includes('v4') ? DELIVERY[delivery] ?? '' : '';
  const r = await call(`${EL}/v1/text-to-speech/${encodeURIComponent(v)}?output_format=mp3_44100_128`, {
    method: 'POST', headers: { 'xi-api-key': key, 'content-type': 'application/json' },
    body: JSON.stringify({ text: tag + text, model_id: model, ...(model === 'eleven_v3' ? {} : { language_code: l.el }) }),
  });
  return { audio: Buffer.from(await r.arrayBuffer()), mime: 'audio/mpeg', engine: model === 'eleven_v3' ? 'ElevenLabs v3' : 'ElevenLabs v4', experimental: l.quality !== 'approved' };
}

export async function speak(code: string, text: string, voice?: string, delivery = 'natural'): Promise<Audio> {
  const l = lang(code);
  if (!l) throw bad('That language is not available.');
  if (!l.tts) throw new HttpError(503, 'no_engine', 'Speech for this language is not available yet.');
  return elevenSpeak(l, text, voice, delivery);
}

// ---- speech to text ------------------------------------------------------------------------------
export async function transcribe(code: string, audio: Buffer, filename = 'audio'): Promise<{ text: string; engine: string; experimental: boolean }> {
  const l = lang(code);
  if (!l) throw bad('That language is not available.');
  if (!l.stt || !l.el) throw new HttpError(503, 'no_engine', 'Transcription for this language is not available yet.');
  const f = new FormData();
  f.append('file', new Blob([new Uint8Array(audio)]), filename);
  f.append('model_id', EL_STT);
  f.append('language_code', l.el);
  const r = await call(`${EL}/v1/speech-to-text`, { method: 'POST', headers: { 'xi-api-key': needKey('ELEVENLABS_API_KEY') }, body: f }, 90_000);
  return { text: ((await r.json()) as any).text ?? '', engine: 'ElevenLabs Scribe', experimental: l.quality !== 'approved' };
}

// ---- speech translation: not available until our own model is trained --------------------------
export async function translate(_s: string, _t: string, _a: Buffer): Promise<never> {
  throw new HttpError(503, 'coming_soon', 'Speech translation is coming soon.');
}

// ---- voice cloning (ElevenLabs instant clone) ----------------------------------------------------
export async function cloneVoice(name: string, audio: Buffer): Promise<string> {
  const f = new FormData();
  f.append('name', name);
  f.append('files', new Blob([new Uint8Array(audio)]), 'sample.wav');
  f.append('remove_background_noise', 'true');
  const r = await call(`${EL}/v1/voices/add`, { method: 'POST', headers: { 'xi-api-key': needKey('ELEVENLABS_API_KEY') }, body: f }, 90_000);
  return ((await r.json()) as { voice_id: string }).voice_id;
}
export async function deleteVoice(voiceId: string) {
  await fetch(`${EL}/v1/voices/${encodeURIComponent(voiceId)}`, { method: 'DELETE', headers: { 'xi-api-key': needKey('ELEVENLABS_API_KEY') }, signal: AbortSignal.timeout(20_000) }).catch(() => undefined);
}

// ---- bookkeeping ---------------------------------------------------------------------------------
export async function record(userId: string, tool: string, code: string | null, engine: string, chars: number, ms: number, ok: boolean, source = 'console') {
  await sql`insert into usage (user_id, tool, language, provider, chars, ok, latency_ms, source)
            values (${userId}, ${tool}, ${code}, ${engine}, ${chars}, ${ok}, ${ms}, ${source})`;
}

export async function keepGeneration(userId: string, tool: string, code: string, a: { engine: string; experimental: boolean; mime: string; audio: Buffer | null }, input: string, output?: string) {
  const [g] = (await sql`insert into generations (user_id, tool, language, provider, experimental, mime) values (${userId}, ${tool}, ${code}, ${a.engine}, ${a.experimental}, ${a.mime}) returning id`) as { id: string }[];
  const aad = `g:${g.id}`;
  await sql`update generations set input_enc = ${seal(input, aad)}, output_enc = ${output ? seal(output, aad) : null}, audio_enc = ${a.audio ? seal(a.audio, aad) : null} where id = ${g.id}`;
  // keep the newest 40 per user
  await sql`delete from generations where user_id = ${userId} and id not in (select id from generations where user_id = ${userId} order by created_at desc limit 40)`;
  return g.id;
}

export const publicLangs = () => LANGS.map((l) => ({
  code: l.code, name: l.name, native: l.native, region: l.region, experimental: l.quality !== 'approved',
  tts: l.tts, asr: l.stt, live: l.live, translate: false, quality_status: l.quality, notes: l.notes || '',
}));
