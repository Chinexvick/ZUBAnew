# Nuru Voice: plan

## Goal

Nuru should speak African languages the way people actually speak them: with the right tones, rhythm and warmth, without the flat, over-smooth "AI voice". The voices power the Zualingo app and are sold through the Nuru API.

## Why fine-tune instead of training from zero

Training a TTS model from nothing takes tens of thousands of hours of speech and a GPU cluster, and the first results still sound robotic. Modern open models have already learned how human speech works from millions of hours. Fine-tuning one teaches it our languages and voices in hours of GPU time.

### Choosing the base model

The deciding factor is the licence of the **weights**, not the code.

| Model | Weights licence | Usable for Nuru API? |
|---|---|---|
| **Qwen3-TTS 0.6B / 1.7B** | Apache-2.0 | **Yes**: chosen |
| Chatterbox Multilingual | MIT | Yes, but retired by its maker in 2026 (no fixes) |
| Orpheus 3B / CSM-1B | Apache-2.0 plus the Llama licence | Possible; English-first |
| Kokoro-82M | Apache-2.0 | Yes, but small, with no fine-tuning path for new languages |
| F5-TTS | CC-BY-NC | No |
| XTTS-v2 | Coqui non-commercial | No |
| Meta MMS-TTS | CC-BY-NC | No (used only as an evaluation tool) |

We start with Qwen3-TTS:

- Apache-2.0 weights.
- An official fine-tuning script.
- A 12 Hz speech codec that handles any language, since it encodes sound rather than words.
- A byte-level text tokenizer that reads any script, including tone-marked Yoruba and Ethiopic.

We found and fixed a mismatch in the upstream fine-tuning script: it skipped the text projection that inference uses. See `training/train_voice.py`.

## Data strategy

"Real African intonation" comes from three ingredients:

1. **Clean studio voices** to build each Nuru voice: WaxalNLP TTS, plus our own recordings.
2. **Natural, spontaneous speech**, so the foundation model learns how people actually talk rather than how they read: Omnilingual (CC-BY-4.0), WaxalNLP ASR and Common Voice (CC0).
3. **Native speakers in the loop**, writing scripts and judging the results.

The licence for every source is in [DATA_LICENSES.md](DATA_LICENSES.md).

## Phases

### Phase 0: foundation (done, 30 Nov 2026)

- Repository, data pipeline, QC, long-read splitting, speaker selection and reports.
- Real run on WaxalNLP: the first voice dataset (**twi-kumasi-warm**: 129 clean minutes, CC-BY-4.0).
- Codec encoding and the training loop verified end to end on CPU.

### Phase 1: first voices (weeks 1–2, needs one GPU)

| Step | Output |
|---|---|
| Build full training sets for Twi, Ewe (CC-BY-4.0); Yoruba, Hausa, Igbo, Pidgin, Swahili (after licence review) | `data/build_*`, reports |
| Fine-tune one voice per language on Qwen3-TTS-1.7B-Base | `runs/<voice>/best` |
| Automatic evaluation: ASR round-trip CER versus the human recordings, speaker similarity | `scores.json` |
| Native-speaker listening test, 10+ listeners per language | MOS report (docs/EVALUATION.md) |
| Deploy the passing voices behind `/v1/nuru/speak` (staging) | private API |

**Compute:** about 1–3 GPU-hours per voice on a single A100 / H100 (80 GB), including codec encoding and evaluation. About 20 GPU-hours covers all seven voices with retries.

**Ship gate per voice:**
- CER within 1.5× of the ASR's CER on the real recordings;
- speaker similarity of 0.75 or more;
- native-listener MOS of 4.0 or more;
- no listener calling it "robotic" in more than 10% of ratings.

### Phase 2: flagship Nuru voices we own (weeks 3–6)

Public datasets make good starter voices, but the flagship voices should be ours. That gives clear commercial rights, consistent quality and the personality we want: warm, playful, respectful.

- Cast 1–2 native voice talents per launch language: Yoruba, Hausa, Igbo, Pidgin, Swahili, Twi, Zulu and Amharic.
- Record 3–5 hours each. Mix read sentences with **conversational and expressive** material: greetings, questions, jokes, proverbs and storytelling. That's where natural intonation comes from. See [VOICE_TALENT.md](VOICE_TALENT.md).
- Run the same pipeline: `nuru-data build --local data/studio/<lang> --local-lang <lang>`.

### Phase 3: one multilingual Nuru model (months 2–4)

- Continue pretraining Qwen3-TTS on every commercially safe hour, with explicit language IDs for each African language. Sources: Omnilingual spontaneous speech, Common Voice, WaxalNLP CC-BY and our own studio data. Warm-start each new language embedding from the average of existing ones; this has already been shown to work for a new language.
- Result: one model, many languages and voices, zero-shot voice design, and smoother code-switching (for example Yoruba + English, Swahili + English, Pidgin).
- Distil to 0.6B for low-latency streaming in the API.
- Compute: roughly 200–800 GPU-hours, depending on hours of data and target quality.

### Phase 4: Nuru listens (parallel track)

Speech recognition tuned for African accents and tonal languages, trained on WaxalNLP ASR, Omnilingual and Common Voice. This powers the API's speech-to-text and lets Zualingo grade a learner's pronunciation.

## Risks and how we handle them

| Risk | Mitigation |
|---|---|
| Share-alike (CC-BY-SA) data and model weights | Legal review before shipping. Build commercial voices first on CC-BY / CC0 / owned data. |
| Text in the data with numbers or English names read differently | Number policy per language; drop until a verbaliser exists; native review of the transcript samples in each report |
| Mixed speakers under one speaker ID | Pitch-spread check in the speaker table (`f0_spread`); listen before training |
| Long passages misaligned after splitting | Splits accepted only when every sentence boundary lands on a real pause; speaking-rate outlier gate |
| Voice misuse (impersonation) | Only consented voices; no open voice cloning in the public API; watermarking before public launch |
