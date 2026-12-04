# External providers

External APIs sit behind the same router as Nuru's own models. The router prefers Nuru's models
when quality is equal, rests a provider that fails, and each provider has a dashboard switch
(`/v1/admin/switches`, source name below). Keys are read from the environment only.

| Provider | Source switch | Does | Languages | Key (env) | Status |
|---|---|---|---|---|---|
| 9jaLingo | `9jalingo` | Text-to-speech, native speakers, 240+ voices | Yoruba, Igbo, Hausa, Pidgin | `NAIJALINGO_API_KEY` | Adapter built (`nuru/platform/providers.py`); key already in Vercel project `afrit-api` |

## 9jaLingo

- Endpoint: `POST https://api.9jalingo.org/v1/audio/speech`, header `X-API-Key`.
- Body: `input`, `voice` (speaker ID such as `adeola_yo`), `language` (`yo`/`ig`/`ha`/`pcm`),
  `response_format` (`mp3`, `wav`, ...).
- Voices used in AfriT Hub: lessons `adeola_yo`, `adaeze_ig`, `aisha_ha`; guides `babatunde_yo`,
  `chinedu_ig`, `abdullahi_ha`. Pidgin: `ada_pcm`.
- Plan limit answers HTTP 429. The router then rests 9jaLingo for 10 minutes and uses the next
  voice, as AfriT Hub did with its Gemini backup.
- Also: their Hugging Face org (`9jaLingo`) publishes Spark-TTS African checkpoints; check each
  model card's licence before using them for training.
