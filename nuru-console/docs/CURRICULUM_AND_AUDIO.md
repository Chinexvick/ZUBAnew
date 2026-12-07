# Nuru curriculum and lesson audio

Built from *Nuru AI + Zualingo Technical Product Specification* (7 Dec 2026). Section numbers refer to that document.

## 1. Audit (§12)

| Area | Found | Gap against the spec |
|---|---|---|
| Zualingo app lessons | `LessonScreen` calls `POST /ai/lesson` (afrit-api); the server writes the lesson with an LLM the first time anyone opens it | §3.3 and §4: content must be authored, reviewed and published before learners see it |
| Zualingo lesson audio | Each tap calls `POST /ai/speak`, which generates speech on demand | §4: audio must be pre-generated; playback must never trigger generation |
| Levels | 5 stages, 8 topics each, no placement | §3.1: A0–C2, placement optional, any level selectable |
| Voices | One default voice per language | §4.1: five selectable voice slots per language, with fallback |
| Language support | One flag per language; Igbo wrongly mapped to ElevenLabs | §6: separate STT / TTS / live flags, quality status |
| App database | afrit-api Neon DB is not reachable from this project; schema applied by hand | Curriculum and audio live in the Nuru database (the control plane, §2) |
| Awarri | Present in nuru-voice, admin and console | Removed |

The app UI is untouched (designer still working). Wiring the app to these endpoints is milestone 4.

## 2. What is built

- `sql/002_curriculum_audio.sql`: every table in §4.4 plus `audio_manifests`. Backward compatible (create only).
- `api/_lib/catalog.ts`: capability registry for 24 languages, from the official ElevenLabs model and STT pages:
  - TTS on Eleven v4: English, French, Swahili, Hausa, Zulu, Afrikaans, Shona, Amharic, Somali, Luganda, Kamba, Lingala, Wolof, Fula.
  - TTS on Eleven v3 only: Yoruba, Chichewa.
  - No ElevenLabs TTS (text lessons only): Igbo, Xhosa, Twi, Oromo, Kinyarwanda, Sesotho, Setswana, Malagasy.
  - Every language starts `experimental`; `live_supported` is false everywhere until the live gateway is validated.
- Five voice slots (`nuru_female_01..03`, `nuru_male_01..02`). Swahili maps four real voices; `nuru_female_03` has no suitable voice yet and falls back to `nuru_female_01`.
- `content/blueprint.json`: A0–C2 for every language, each level a course of 4 units × (3 lessons + review checkpoint) = 16 lessons, with outcomes, prerequisites, vocabulary and grammar scope and assessment criteria.
- `content/swa/A0.json`: the pilot course, written in full (12 lessons + 4 reviews, 216 spoken items, placement test). Status: AI draft, needs native review.
- Exercises are generated from each lesson's own items: listen-and-select, listen-and-type, match, order, fill-gap, translate, comprehension, speak.
- Audio factory (`api/_lib/audio.ts`, `api/factory.ts`): manifest + estimate, idempotent jobs keyed by content hash, bounded concurrency, exponential backoff, dead-letter, validation (MP3 format, duration range, STT round trip), private Blob storage, signed URLs, `audio_ready` only when every required approved asset exists.
- Delivery (`api/learn.ts`): never generates audio. Learners see only published lessons.

## 3. Pilot status (7 Dec 2026)

- 24 languages × 7 levels imported: 2,688 lessons (Swahili A0 authored; the rest awaiting authoring).
- Swahili A0 audio: 832 files (208 unique texts × 4 voices), about 9,400 characters, 0 dead jobs.
- 793 passed automatic checks, 39 flagged. Most flags are checker false alarms (numbers written as digits, short or Arabic-origin words). Sarah (`nuru_female_02`, non-native) has twice the flags of the others, including whole phrases misheard as another language: native reviewers should decide whether to keep her.
- `complete` 12/12 lessons, `ready` 0/12: ready requires approved voices and approved assets.

## 4. Running the factory (admin only)

Courses are written by hand-authored content files in `content/<language>/<level>.json` (compact format, expanded by
`node scripts/content-ts.mjs`). OpenAI is reserved for the live conversation brain; it does not write courses.

Background generation: `{"action":"pump"}` processes one batch and hands off to a fresh server invocation until the
queue is empty, the factory is paused (`pause` / `resume`), or ElevenLabs credits drop below 1,500 characters. With
`auto_approve` on (owner decision), each course is approved and published as soon as all its audio exists.

```
{"action":"account"}                                     ElevenLabs plan, credits left, pause state
{"action":"discover_voices","language":"zul","max_library":1}   fill five slots (native library first, then default voices)
{"action":"set_voice","language":"hau","slot":"nuru_male_01","voice_id":"<id>","name":"<name>","gender":"male","native":true}
{"action":"enqueue_language","language":"hau"}          queue audio for every written course of a language
{"action":"pump"} / {"action":"pause"} / {"action":"resume"}
{"action":"approve_course","course":"hau.A0","reviewer":"<name>"}
```


Every call: `POST /api/factory` with `Authorization: Bearer $NURU_FACTORY_TOKEN` (Sensitive env; never commit it).

```
{"action":"registry"}                                    seed languages and voices
{"action":"import","language":"swa"}                     import blueprint + authored content (idempotent)
{"action":"add_library_voices","language":"swa"}         add mapped library voices to the workspace
{"action":"check_voices","language":"swa"}               mark unavailable voices before queuing
{"action":"estimate","language":"swa","courses":["swa.A0"]}   characters and item counts, no spend
{"action":"enqueue","language":"swa","courses":["swa.A0"]}    create manifest and jobs
{"action":"work","max":30,"concurrency":2}               run one batch (repeat until claimed = 0)
{"action":"status","language":"swa"}                     jobs, assets, flagged list, lesson readiness
{"action":"sample","assets":["<id>"]}                    24 h signed URLs for listening
{"action":"review","assets":[...],"decision":"approve","reviewer":"<name>"}
{"action":"review_voice","language":"swa","slot":"nuru_male_01","decision":"approve"}
{"action":"review_lesson","lessons":[...],"to":"published","reviewer":"<name>"}
```

Concurrency 2 stays inside the current ElevenLabs plan limit; 4 caused 429 `concurrent_limit_exceeded`.

## 5. Delivery API

```
GET  /api/learn?op=languages
GET  /api/learn?op=voices&language=swa
GET  /api/learn?op=courses&language=swa
GET  /api/learn?op=lesson&id=swa.A0.u1.l1&voice=nuru_female_01   content, segments, exercises, signed audio URLs
GET  /api/learn?op=placement&language=swa                         questions without answers
POST /api/learn?op=placement_score&language=swa  {"answers":[...]}
POST /api/learn?op=progress   (x-api-key)  {"user_id","language","selected_level",...}
POST /api/learn?op=attempt    (x-api-key)  {"user_id","lesson_id","score"}   returns spaced-review days
```

## 6. Manual QA checklist

- [ ] Native Swahili reviewer reads all 12 lessons (spelling, naturalness, pronunciation notes, culture notes).
- [ ] Reviewer listens to the 39 flagged assets first, then a sample of at least 10% per voice.
- [ ] Decide each Swahili voice: approve or disable (especially `nuru_female_02`).
- [ ] Approve assets, then `review_lesson` to `published`; confirm `audio_ready` turns true.
- [ ] Learner view shows the course only after publishing; switching voice changes audio without generation.
- [ ] Missing slot (`nuru_female_03`) plays the fallback voice and says so.
- [ ] Signed URLs expire after 1 hour; unsigned blob paths return 403.
- [ ] Re-import and re-enqueue change and charge nothing.

## 7. Blockers and assumptions

- Writing the remaining 2,672 lessons needs either authors or an LLM drafting job (cost to be approved) followed by native review. §11: scale after the pilot passes.
- Live conversation (§5), the developer realtime API and latency reporting are later milestones.
- Igbo has no ElevenLabs voice: Igbo lessons are text only until Nuru's own model is ready.

## 8. Voice policy (owner decision, 7 Dec 2026)

- Every course voice must sound African. No American, British or European voices in any slot, English and French included.
- Accent origin is never a reason to exclude a voice: Nigerian, Kenyan, South African, Ghanaian or francophone African voices
  can serve any language when no native voice exists.
- Current line-up:
  - Swahili: Halima, Sarah*, Laura*, Daniel (TZ), Mohammed (TZ)  (*to be replaced with African voices at next re-record)
  - Hausa: Fatima, Ifeoma, Tolani, Hameefy, Jabari
  - Yoruba: Adunni, Ifeoma, Tolani, Kabiyesi, Jabari
  - English: Chinasa (NG), Maryanne (KE), Ifeoma (NG), Keith (KE), Sebotsa (ZA)
  - French: Sandra, Keli (TG), Abi, Thibaut, Malick (SN)
- Approved by the owner after listening: the Swahili and Hausa recordings stay as they are.

## 9. Live conversation behaviour (to build next)

- OpenAI is the brain (reasoning, research, memory); ElevenLabs is the voice. Keys stay server-side.
- Nuru converses in English by default, with an African-accented voice.
- When the user asks to speak a supported language, or asks how something sounds in one, Nuru switches to that
  language's African voice for the reply.
- For an unsupported language, Nuru answers playfully that support is coming very soon (no robotic error).
- Natural acknowledgements come from pre-generated, context-picked cues; never a loop to hide delays (spec §5.2).
