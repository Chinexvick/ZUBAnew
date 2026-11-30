# Recording the flagship Nuru voices

Public datasets make good starter voices. The voices people fall in love with will be recorded by us, with native speakers who sound warm and alive.

## Casting

- Native speaker, raised speaking the language at home; record the region and dialect.
- Natural, friendly delivery: a favourite aunt or a great radio host, not a newsreader.
- 1–2 talents per language: one female, one male.
- Signed **voice release**: Zualingo may train AI voices from the recordings and use them commercially, worldwide, including in the Nuru API. Pay fairly, and state the scope clearly. The talent's name is never used without permission.

## How much to record

3–5 hours of finished audio per talent: about 2,000–3,500 sentences across 4–6 sessions. Rest the voice every 45 minutes.

| Share | Material | Why |
|---|---|---|
| 35% | Phonetically balanced sentences (we generate these from WaxalNLP-style scripts) | Covers every sound and tone |
| 25% | **Conversation**: greetings, small talk, questions, reactions ("Ehen!", "Haba!", "Ah, sɛ ɛte saa a?") | Natural intonation |
| 15% | Storytelling: folktales, proverbs, explaining a place | Long-range melody, emotion |
| 15% | App and API lines: lessons, encouragement, directions, numbers spoken out | Product fit |
| 10% | Code-switching the way people really talk (with English, French or Pidgin) | Real-life speech |

Write scripts **with** native speakers. Mark every tone correctly; the talent reads exactly what is written, or we fix the text to match what they said.

## Studio setup

- Quiet, treated room (noise floor below −60 dBFS); large-diaphragm condenser mic, about 20 cm, with a pop filter.
- 48 kHz / 24-bit WAV, mono; peaks around −6 dBFS; no compression, EQ or noise reduction.
- One file per sentence, 0.3–0.5 s of silence at each end.

## Delivery to the pipeline

```
data/studio/<lang>/<talent_id>/wavs/<id>.wav
data/studio/<lang>/<talent_id>/metadata.csv     # <id>|<exact text>
```

Then: `python -m nuru.cli build --local data/studio/<lang> --local-lang <lang> --out data/own_<lang>`.

The report flags any clip that is noisy, clipped, cut off or mismatched against its text.
