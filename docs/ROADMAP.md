# Nuru Engine — Roadmap

Principle: build the foundation properly, train, measure, repeat. No engine ships until
it passes its gate in `docs/ARCHITECTURE.md`.

## Phase A — Foundations (CPU)
- [x] Speech data pipeline, QC, segmentation, per-speaker voices (TTS)
- [x] Language core: registry of 46 languages, orthography + keyboard folding
- [x] Number readers (Swahili reviewed; Hausa, Twi drafts awaiting native review)
- [x] Text data factory: SMOL, SMOL-Doc, GATITOS (CC-BY-4.0); Wikipedia (CC-BY-SA, research only)
- [x] Language identification model v1, trained and scored
- [x] Orthography restoration v1 (Yoruba, Igbo, Hausa, Twi, Ewe), trained and scored
- [x] Evaluation lab: text metrics (DER, WER, CER, chrF)
- [x] Model registry with licence lineage

## Phase B — First GPU round (Colab Pro)
- [ ] TTS: Twi voice `twi-kumasi-warm` → evaluate → native listening test
- [ ] Restoration v2: transformer tagger, all tonal languages, + Wikipedia variant
- [ ] MT: MADLAD-400-3B fine-tuned on SMOL for yo, ig, ha, sw, twi, ee, pcm, zu
- [ ] ASR: Omnilingual CTC-1B baseline scores on WaxalNLP/Common Voice held-out, then fine-tune

## Phase C — Breadth
- [ ] TTS voices for every WaxalNLP language with ≥ 45 min per speaker (male + female)
- [ ] Own voice-talent recordings (conversational, proverbs, greetings) for top 6 languages
- [ ] ASR fine-tunes for top 10 languages
- [ ] Number readers reviewed by native speakers for all top-10 languages

## Phase D — Nuru brain
- [ ] Continued pre-training corpus (cleaned, deduplicated, licence-clean)
- [ ] SFT data: teaching, translation, guide, travel — written with native speakers
- [ ] LLM SFT + preference tuning, tools wired (translate/restore/speak/transcribe)

## Phase E — Voice agent and API
- [ ] Streaming agent loop, latency < 1.2 s
- [ ] Gateway with ZUBA credit metering per endpoint
- [ ] Public API docs, SDKs
