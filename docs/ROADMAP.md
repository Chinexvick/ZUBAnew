# Nuru Engine — Roadmap

Principle: build the foundation properly, train, measure, repeat. No engine ships until
it passes its gate in `docs/ARCHITECTURE.md`. One language at a time, native speakers first.

## Phase A — Foundations (CPU) ✅
- [x] Speech data pipeline, QC, segmentation, per-speaker voices (TTS)
- [x] Language core: registry of 48 languages, orthography + keyboard folding
- [x] Number readers (Swahili, Hausa, Twi drafts + native review sheets in `tests/numbers/`)
- [x] Text factory: SMOL, SMOL-Doc, GATITOS (CC-BY-4.0) for 47 languages; Wikipedia (research)
- [x] Language identification v1/v2, trained and scored
- [x] Orthography restoration v1 (Yoruba, Igbo, Hausa, Twi, Ewe, Wolof, Fon, Ga), trained and scored
- [x] Evaluation lab: DER, WER, CER (mark-sensitive / keyboard-insensitive), chrF++, tone pairs
- [x] Model registry with licence lineage
- [x] Native-speech catalogue: 213 African languages with open native audio, tiers S/A/B/C
- [x] Sources: WaxalNLP TTS+ASR, Omnilingual, FLEURS, BibleTTS + Kallaama (OpenSLR streaming)
- [x] Language adaptation: multi-speaker native training before single-voice fine-tunes
- [x] Recording kit: script selector, studio + phone protocol, release template

## Phase B — First GPU round (Colab Pro)
- [ ] Twi: language-adapt on all native Twi speakers → `twi-kumasi-warm` + male voices → listening test
- [ ] Yoruba, Hausa, Ewe, Lingala: WaxalNLP + BibleTTS narrators → test voices (licence review pending)
- [ ] Restoration v2 (BiLSTM, GPU) + Wikipedia/BibleTTS text variants
- [ ] MT: MADLAD-400-3B LoRA on SMOL for yor, ibo, hau, swa, twi, ewe, pcm, zul
- [ ] ASR: Omnilingual CTC-1B baseline on our held-out speech, then fine-tune

## Phase C — Breadth (waves from `reports/speech_coverage.md`)
- [ ] Wave 1: all Tier S / S* languages (studio native data) — 18 languages
- [ ] Wave 2: Tier A — best native speakers from read/spontaneous corpora — 45 languages
- [ ] Gated corpora: African Next Voices (Nigeria, Kenya, South Africa), NCHLT, Common Voice packs
- [ ] Own recordings with the kit: 2 lead talents + 20–50 community speakers per language
- [ ] Wave 3+: Tier B/C languages, recording-led, toward 500

## Phase D — Nuru brain
- [ ] Continued pre-training corpus (cleaned, deduplicated, licence-clean)
- [ ] SFT data: teaching, translation, guide, travel — written with native speakers
- [ ] LLM SFT + preference tuning, tools wired (translate/restore/speak/transcribe)

## Phase E — Voice agent and API
- [ ] Streaming agent loop, latency < 1.2 s
- [ ] Gateway with ZUBA credit metering per endpoint
- [ ] Public API docs, SDKs
