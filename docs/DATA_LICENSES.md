# Data and licences

**Rule: Nuru is trained only on recordings that native speakers agreed to give, under a licence
that allows it.** No scraped videos, no private recordings, no cloning of a person without their
written consent. Full source list with coverage per language: `configs/speech/sources.yaml` and
[reports/speech_coverage.md](reports/speech_coverage.md).

Nuru voices will be sold, so every hour of training audio needs a licence that allows it. Status as checked on 30 Nov 2026. Always re-read the dataset card before a production run.

| Source | What it is | Licence | Commercial use | Role |
|---|---|---|---|---|
| [Google WaxalNLP](https://huggingface.co/datasets/google/WaxalNLP), TTS | Studio reads of phonetically balanced scripts, 48 kHz, 17 languages; several speakers per language | **University of Ghana** (Twi, Fante, Baoulé, Ewe): CC-BY-4.0. Makerere, Media Trust, Loud and Clear, AIMS Senegal (Yoruba, Hausa, Igbo, Pidgin, Swahili, Luganda, Kikuyu, Luo, Wolof, Fula, …): CC-BY-SA-4.0 | CC-BY: **yes**. CC-BY-SA: **review** | First voices |
| WaxalNLP, ASR | Many speakers, natural recordings, 19 languages | CC-BY-4.0 (Ghana) / CC-BY-SA-4.0 (others) | Yes / review | Accents, ASR |
| [Meta Omnilingual ASR corpus](https://huggingface.co/datasets/facebook/omnilingual-asr-corpus) | **Spontaneous** speech across many African languages | CC-BY-4.0 | **Yes** | Natural intonation (Phase 3) |
| [Mozilla Common Voice](https://mozilladatacollective.com/organization/cmfh0j9o10006ns07jq45h7xk) (Mozilla Data Collective) | Crowd-sourced read speech, many speakers | CC0-1.0 | **Yes** | Accents, ASR; strict QC needed |
| [Open Bible Speech (African)](https://huggingface.co/datasets/AfriSpeech/open-bible-speech-african) | Bible narration, one narrator per language | CC-BY-SA-4.0 | Review | Extra hours, narration style |
| [AfriSpeech public v1](https://huggingface.co/datasets/AfriSpeech/african-speech-public_v1) | Short read speech, 142 language subsets | Not stated on the card | **No**, until confirmed | Research only |
| [BibleTTS](https://www.openslr.org/129) (OpenSLR 129) | Professional native narrators, studio 48 kHz, up to ~86 h per language: Yoruba, Hausa, Ewe, Lingala, Asante Twi, Akuapem Twi | CC-BY-SA-4.0 | Review | Studio voices (testing until legal review) |
| [Google FLEURS](https://huggingface.co/datasets/google/fleurs) | Read sentences, several native speakers, ~20 African languages | CC-BY-4.0 | **Yes** | Accents, ASR, evaluation |
| [Kallaama](https://www.openslr.org/151) (OpenSLR 151) | Spontaneous agricultural radio/interviews: Wolof, Pulaar, Sereer | CC-BY-4.0 | **Yes** | Natural speech, ASR |
| NCHLT / Lwazi (SADiLaR) | Read speech, ~200 speakers per language, South African languages | CC-BY-3.0 | **Yes** | Voices from best speakers, ASR |
| Swivuriso / AfriVoices-KE (African Next Voices) | ~3,000 h each, South Africa / Kenya, scripted + spontaneous, thousands of native speakers | CC-BY-4.0 (access by request) | **Yes** | Natural speech at scale |
| African Next Voices — Nigeria | Yoruba, Hausa, Igbo, Pidgin, Bambara conversations | Check the dataset card | Review | Natural speech at scale |
| Zualingo studio recordings | Our voice talents | Owned (signed release) | **Yes** | Flagship voices |

## What attribution we owe

CC-BY sources must be credited in the API docs and the app's "About" screen. For example:

> Voices trained in part on WAXAL (Google Research et al., CC-BY-4.0), Omnilingual ASR corpus (Meta, CC-BY-4.0) and Mozilla Common Voice (CC0).

## Open question for legal review

The question is whether model weights trained on CC-BY-SA-4.0 audio must themselves be released under CC-BY-SA. Legal opinion is unsettled.

Until there is a written answer:

- Voices that ship commercially are built from CC-BY, CC0 and owned data only. That means **Twi** and **Ewe** from WaxalNLP now, and our own studio voices in Phase 2.
- CC-BY-SA voices (Yoruba, Hausa, Igbo, Pidgin, Swahili from WaxalNLP) are trained for internal testing and demos.

## Evaluation-only tools

`facebook/mms-1b-all` (CC-BY-NC) is used inside `eval/evaluate.py` only to measure intelligibility. It is never shipped, never used to make training data, and never part of the product.

## Text data and model bases (Nuru Engine)

| Source | What it is | Licence | Commercial use | Role |
|---|---|---|---|---|
| [Google SMOL](https://huggingface.co/datasets/google/smol) (SMOL-Sent, SMOL-Doc, GATITOS) | Professionally translated sentences, documents and terms, English → 45+ African languages | CC-BY-4.0 | **Yes** | Main text corpus: language ID, restoration, translation, LLM skills |
| [Wikipedia](https://huggingface.co/datasets/wikimedia/wikipedia) (20231101 snapshot) | Encyclopedia text, mixed quality, tone marks often missing | CC-BY-SA-4.0 | Review | Research variants only, until legal review |
| [FLORES+](https://huggingface.co/datasets/openlanguagedata/flores_plus) | Translation benchmark | CC-BY-SA-4.0 | Evaluation only | Never trained on |
| [MADLAD-400 MT](https://huggingface.co/google/madlad400-3b-mt) 3B/7B | Translation model, 400+ languages | Apache-2.0 | **Yes** | Translation base |
| [Omnilingual ASR](https://huggingface.co/facebook/omniASR-LLM-7B) (CTC/LLM, 300M–7B) | Speech recognition, 1,600+ languages | Apache-2.0 | **Yes** | Listening base |
| NLLB-200 | Translation model | CC-BY-NC-4.0 | **No** | Not used |

Attribution line for the API docs and app: *"Nuru's text models are trained in part on SMOL and GATITOS (Google, CC-BY-4.0)."*

## Data policy switch (`NURU_DATA_POLICY` / `--policy`)

| Policy | Includes | Use |
|---|---|---|
| `commercial` | CC0, CC-BY, owned recordings | Voices cleared for sale today |
| `open` (**default**) | + CC-BY-SA and unclear-licence open datasets (BibleTTS, OpenSLR 32/86, WaxalNLP SA providers, Wikipedia, African Next Voices Nigeria) | Main builds |
| `all` | + non-commercial datasets (NaijaVoices ~1,800 h Yoruba/Igbo/Hausa, VoiceAfrica) | Separate research builds |

Every clip and sentence keeps its licence tag under every policy, and model cards list the
licences that went in. Non-commercial sets are kept in separate builds so the main voices never
need retraining whatever the legal review decides. Never included under any policy:
recordings made or collected without the speakers' consent (scraped video/audio, private
recordings).
