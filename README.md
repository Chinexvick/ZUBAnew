# Nuru Engine (voice + language AI)

> The engine now covers more than voice: language identification, orthography restoration, translation, listening (ASR) and the Nuru brain share one language core. Start with [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/ROADMAP.md](docs/ROADMAP.md); the text engine is described in [docs/TEXT_ENGINE.md](docs/TEXT_ENGINE.md).

## Nuru Voice

Nuru Voice is the speech model behind Nuru, the Zualingo AI. The goal is African voices with real intonation that don't sound synthetic, sold through the Nuru API.

This branch holds everything needed to turn public African speech data into fine-tuned Nuru voices:

- data download
- cleaning and quality control
- speaker selection
- training
- evaluation
- serving

## How it works

```
public corpora ─┐
own recordings ─┼─> nuru-data build ──> clean 24 kHz clips ──> one voice = one speaker
Common Voice ───┘     (QC, normalise,      + report               │
                       split long reads)                          ▼
                                       training/prepare_codes.py (Qwen3-TTS 12 Hz codec)
                                                                  │
                                       training/train_voice.py  (fine-tune Qwen3-TTS-Base)
                                                                  │
                                       eval/evaluate.py (ASR round-trip, speaker similarity)
                                                                  │
                                       serve/app.py  POST /v1/nuru/speak
```

**Base model: [Qwen3-TTS](https://github.com/QwenLM/Qwen3-TTS) 12 Hz Base, 1.7B or 0.6B parameters.**

- Its code and weights are Apache-2.0, so we can sell what we build on it.
- It was trained on more than 5 million hours of speech, so fine-tuning starts from human-level naturalness.

Alternatives were ruled out because their weights forbid commercial use. F5-TTS, XTTS-v2 and Meta MMS-TTS are all non-commercial. See [docs/PLAN.md](docs/PLAN.md).

## Quick start

```bash
python -m venv .venv && . .venv/bin/activate
pip install torch torchaudio --index-url https://download.pytorch.org/whl/cu124   # or /cpu
pip install -r requirements.txt

# 1. Build a dataset: WaxalNLP Twi (CC-BY-4.0), all training shards
python -m nuru.cli build --waxal twi --split train --out data/build_twi

# 2. Encode audio into codec tokens (GPU recommended)
python training/prepare_codes.py --voice-dir data/build_twi/voices/twi-kumasi-warm

# 3. Fine-tune (one GPU, bf16)
accelerate launch training/train_voice.py --voice-dir data/build_twi/voices/twi-kumasi-warm \
    --speaker-name twi-kumasi-warm --out runs/twi-kumasi-warm

# 4. Evaluate
python eval/evaluate.py --checkpoint runs/twi-kumasi-warm/best \
    --voice-dir data/build_twi/voices/twi-kumasi-warm --asr-lang aka --out runs/twi-kumasi-warm/eval

# 5. Serve
NURU_VOICES=runs/serving uvicorn serve.app:app --port 8000
```

**Google Colab (Pro):** open [`notebooks/nuru_colab.ipynb`](notebooks/nuru_colab.ipynb) in Colab. It picks settings for the GPU you get (A100, L4 or T4), saves checkpoints to Google Drive, and lets you listen to the data and the new voice.

You can also run steps 1–4 in one go: `bash scripts/run_voice.sh twi twi-kumasi-warm aka`. To run on a rented GPU, see [infra/Dockerfile](infra/Dockerfile).

## What has been run and verified (30 Nov 2026)

- **Data pipeline on real WaxalNLP audio.**
  - Twi training split: 1,077 of 1,225 recordings kept (88%), giving 4.99 h of clean audio.
  - The pipeline picked speaker `waxal_twi_2` for **twi-kumasi-warm**: a female voice with 129 clean minutes, licensed CC-BY-4.0, so commercial use is fine. 407 clips are for training and 12 are held back.
  - Report: [docs/reports/twi_train.md](docs/reports/twi_train.md).
- **Validation splits for Yoruba, Hausa, Twi and Pidgin.** 716 of 933 clips kept. Report: [docs/reports/sample_4_languages.md](docs/reports/sample_4_languages.md).
- **Codec round-trip on Twi.** Twi audio was encoded and decoded with the Qwen3-TTS 12 Hz tokenizer on CPU.
- **Training loop on CPU, 0.6B model, last 2 layers only.** Loss went 15.10 → 13.92 → 12.76 over 3 steps, and validation loss was 11.80. This proves the data feeds the model correctly. Real training needs a GPU.
- **Tests:** `pytest tests` passes 7 tests.

## Layout

| Path | What it is |
|---|---|
| `configs/sources.yaml` | Every corpus with its licence and whether we may use it commercially |
| `configs/languages.yaml` | Per-language text rules (tone marks, number policy) |
| `configs/qc.yaml` | Quality thresholds |
| `configs/voices.yaml` | Voices to build, and which speaker or source each uses |
| `nuru/` | Data pipeline: sources, audio QC, text normalisation, long-read splitting, speaker selection, report |
| `training/` | Codec encoding and fine-tuning (adapted from Qwen3-TTS, Apache-2.0) |
| `eval/` | Automatic scoring |
| `serve/` | FastAPI server for `/v1/nuru/speak` |
| `third_party/afrispeech-selector` | AfriSpeech selector (CC-BY-4.0) for pulling from its 4-corpus catalogue |
| `docs/` | Plan, licences, voice-talent recording guide, evaluation protocol |

## Rules we don't break

1. **Licences come first.** No production weights are trained on data marked `no`. Data marked `review` needs a written legal sign-off first.
2. **Text keeps its meaning.** Tone marks and special letters (ẹ ọ ɛ ɔ ɓ ɗ ŋ …) are never stripped.
3. **Native speakers decide.** Automatic scores catch broken audio. Only native listeners can say a voice sounds real.
4. **Voices of real people need consent.** Our own voice talents sign a release before recording. No cloning of anyone without written permission.
