# Data and licences

Nuru voices will be sold, so every hour of training audio needs a licence that allows it. Status as checked on 30 Nov 2026. Always re-read the dataset card before a production run.

| Source | What it is | Licence | Commercial use | Role |
|---|---|---|---|---|
| [Google WaxalNLP](https://huggingface.co/datasets/google/WaxalNLP), TTS | Studio reads of phonetically balanced scripts, 48 kHz, 17 languages; several speakers per language | **University of Ghana** (Twi, Fante, Baoulé, Ewe): CC-BY-4.0. Makerere, Media Trust, Loud and Clear, AIMS Senegal (Yoruba, Hausa, Igbo, Pidgin, Swahili, Luganda, Kikuyu, Luo, Wolof, Fula, …): CC-BY-SA-4.0 | CC-BY: **yes**. CC-BY-SA: **review** | First voices |
| WaxalNLP, ASR | Many speakers, natural recordings, 19 languages | CC-BY-4.0 (Ghana) / CC-BY-SA-4.0 (others) | Yes / review | Accents, ASR |
| [Meta Omnilingual ASR corpus](https://huggingface.co/datasets/facebook/omnilingual-asr-corpus) | **Spontaneous** speech across many African languages | CC-BY-4.0 | **Yes** | Natural intonation (Phase 3) |
| [Mozilla Common Voice](https://mozilladatacollective.com/organization/cmfh0j9o10006ns07jq45h7xk) (Mozilla Data Collective) | Crowd-sourced read speech, many speakers | CC0-1.0 | **Yes** | Accents, ASR; strict QC needed |
| [Open Bible Speech (African)](https://huggingface.co/datasets/AfriSpeech/open-bible-speech-african) | Bible narration, one narrator per language | CC-BY-SA-4.0 | Review | Extra hours, narration style |
| [AfriSpeech public v1](https://huggingface.co/datasets/AfriSpeech/african-speech-public_v1) | Short read speech, 142 language subsets | Not stated on the card | **No**, until confirmed | Research only |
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
