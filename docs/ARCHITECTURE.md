# Nuru Engine — Architecture

> Platform layer (data lineage, five gates, signed releases, router, trust zones, post-quantum crypto): see [platform/ADRs.md](platform/ADRs.md), [platform/THREAT_MODEL.md](platform/THREAT_MODEL.md), [platform/SECURITY_PQ.md](platform/SECURITY_PQ.md) and the brief tracker [platform/BRIEF_COVERAGE.md](platform/BRIEF_COVERAGE.md).

Nuru is Zualingo's AI for real African languages. It is not one model but a set of
engines that share one **language core**, one **data factory**, one **evaluation lab**
and one **model registry**, exposed through one API.

```
                         ┌───────────────────────────── API gateway (serve/) ─────────────────────────────┐
                         │ /v1/detect  /v1/restore  /v1/translate  /v1/transcribe  /v1/speak  /v1/chat     │
                         │ /v1/agent (stream)       auth · ZUBA credits · rate limits · logging            │
                         └───────┬──────────────┬──────────────┬───────────────┬──────────────┬────────────┘
                                 │              │              │               │              │
   ┌──────────────┐   ┌──────────▼───┐  ┌───────▼──────┐ ┌─────▼──────┐ ┌──────▼─────┐ ┌──────▼──────┐
   │ Language core│──▶│ Text engine  │  │ Translation  │ │ Listening  │ │ Voice      │ │ Nuru brain  │
   │ nuru/lang    │   │ langid,      │  │ (MT)         │ │ (ASR)      │ │ (TTS)      │ │ (LLM)       │
   │ registry,    │   │ orthography  │  │              │ │            │ │            │ │             │
   │ orthography, │   │ restoration  │  │              │ │            │ │            │ │             │
   │ numbers,     │   └──────────────┘  └──────────────┘ └────────────┘ └────────────┘ └─────────────┘
   │ lexicons     │            ▲                ▲               ▲              ▲              ▲
   └──────────────┘            └────────────────┴───── Data factory (nuru/corpus, nuru/prepare) ─────┘
                                                        Evaluation lab (eval/) · Model registry (registry/)
```

## 1. Language core — `nuru/lang/`, `configs/lang/`

Every language is described once and every engine reads the same description.

| Piece | What it holds | Why it matters |
|---|---|---|
| `registry.yaml` | ISO 639-3 code, aliases (SMOL, Wikipedia, WaxalNLP, MADLAD, Omnilingual codes), script, family, countries, tone type, special letters, keyboard folding | One source of truth. No engine invents its own language codes. |
| `orthography.py` | Unicode NFC, tone/underdot decomposition, *keyboard folding* (what a person types on a plain keyboard: `ọ̀kọ̀ → oko`, `ɛ → e`, `ɓ → b`) | Users type without marks. Folding defines the input of the restoration model and the "mark-insensitive" metrics. |
| `numbers/` | Number readers per language, each with a `reviewed` flag | A wrong number reading is a pronunciation error the user hears. Unreviewed readers are never used for training data. |
| `lexicon/` | Names, brands, loanwords, fixed pronunciations | "Zualingo", "Nuru", place names always come out right. |

## 2. Text engine — `nuru/models/langid`, `nuru/models/restore`

* **Language identification** — character n-gram classifier over 45+ African languages
  plus English. Runs in microseconds, CPU only. Routes every request.
* **Orthography restoration** — character-level neural tagger that turns keyboard text
  into correct orthography: Yoruba tones and underdots, Igbo dotted vowels, Hausa hooked
  letters, Twi/Ewe open vowels. User-typed marks are always kept; the model only fills
  the gaps. This is the single biggest lever for pronunciation accuracy in TTS and for
  translation quality.

## 3. Translation — `recipes/mt/`

* Base: **MADLAD-400 MT** (3B / 7B, Apache-2.0) — covers most of our languages.
* Fine-tune on **SMOL / GATITOS** (Google, professional translations, CC-BY-4.0).
* Restoration runs before translation into a tonal language's TTS, and after MT output
  when the MT model drops marks.
* Rejected: NLLB-200 (CC-BY-NC — not usable commercially).

## 4. Listening (ASR) — `recipes/asr/`

* Base: **Meta Omnilingual ASR** (CTC 300M–7B and LLM-ASR, Apache-2.0, 1,600+ languages).
* Fine-tune on Omnilingual ASR corpus (CC-BY-4.0), Common Voice (CC0), WaxalNLP ASR,
  and our own recordings. CTC models for real-time agent use; LLM-ASR for accuracy.
* Output goes through restoration, so transcripts carry correct tones.

## 5. Voice (TTS) — `training/`, `nuru/prepare.py`, `nuru/speech/`

Why generic TTS sounds foreign in African languages: it learned them from little or no native
audio, so it reads our words with another language's melody. Nuru is built the other way round:

1. **Native data first.** `nuru/speech/catalogue.py` maps every open native-speech source per
   language (213 African languages so far, tiers S/A/B/C); `nuru.speech.plan <lang>` turns that
   into download flags; the recording kit (`docs/RECORDING_KIT.md`) covers languages with no data.
2. **Language adaptation.** Qwen3-TTS-12Hz (Apache-2.0) is first trained on *all* clean native
   speakers of the language at once (`train_voice.py --multi-speaker`, each clip conditioned on
   its own speaker), so tones, rhythm and vowel quality come from many real speakers.
3. **Voice fine-tune.** Each Nuru voice is one native speaker, fine-tuned from the adapted model.
4. **Text front-end.** Normalisation → number reader → lexicon → orthography restoration, so the
   model is always given correctly toned text.
5. **Gates.** ASR intelligibility, speaker similarity, MOS ≥ 4.0 and the tone minimal-pair test
   with native listeners before a voice is published.

## 6. Nuru brain (LLM) — `recipes/llm/`

* Base: an open-weight Apache-2.0 instruction model (Qwen3 family at time of writing;
  re-check the newest at training time).
* Stage 1: continued pre-training on clean African-language text from the data factory.
* Stage 2: supervised fine-tuning on teaching, translation, cultural-guide and travel
  dialogues, written and reviewed by native speakers.
* Stage 3: preference tuning against native-speaker judgements.
* Tools: translate, restore, speak, transcribe, and retrieval over a curated culture /
  places knowledge base.

## 7. Voice agent — `serve/agent/` (planned)

Streaming loop: VAD → CTC ASR (partial results) → LLM (streamed tokens) → sentence
chunker → TTS (streamed audio). Target: < 1.2 s from end of user speech to first audio.

## Cross-cutting systems

### Data factory — `nuru/corpus/` (text), `nuru/prepare.py` (speech)
Every record carries `language`, `source`, `licence`, `commercial` (`yes` / `review` /
`no`). Splits are made by a stable hash of the *document* id, so sentences of one
document never sit in both train and test. Exact and near-duplicate removal across
sources. Nothing marked `no` ever enters a commercial model.

### Evaluation lab — `eval/`
| Engine | Automatic metric | Human gate |
|---|---|---|
| Language ID | accuracy, macro-F1, confusion pairs | — |
| Restoration | diacritic error rate (DER), word error rate | native spot-check of 200 words |
| Translation | chrF++, BLEU on SMOL held-out + FLORES+ (eval only) | native adequacy/fluency 1–5 |
| ASR | WER, CER (mark-sensitive and mark-insensitive) | — |
| TTS | ASR-CER of output, speaker similarity, RTF | MOS ≥ 4.0, tone accuracy ≥ 95 % |
| LLM | task suites per language, translation chrF, safety | native preference win-rate |

A model is promoted only when it beats the current production model on its gate.

### Model registry — `registry/`
Each trained artefact gets a card: base model + licence, every dataset + licence,
training config hash, metrics, date, and a `commercial` verdict computed from the
lineage (the most restrictive input wins).

### Licence policy
Commercial use requires every input to be `yes`. `review` inputs (e.g. CC-BY-SA
text, unspecified-licence data) may be used for research models only until legal
sign-off. Evaluation-only sets (FLORES+) never enter training.
