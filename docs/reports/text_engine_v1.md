# Text engine v1 — results

All numbers are on held-out test documents never seen in training (document-level split).

## Language identification (`langid-v2`)

Previous version `langid-v1`: sentences 96.9%, first 3 words 57.8%. v2 adds random 1-4 word snippets to training so very short inputs are recognised.

48 classes (47 African languages + English), character n-gram linear model, CPU.

| Test | Examples | Accuracy |
|---|---|---|
| Full sentences, correct orthography | 9581 | 98.9% |
| Full sentences typed without marks/special letters | 9581 | 98.8% |
| Only the first 3 words | 9522 | 92.5% |
| Single words/terms | 4222 | 76.8% |

Macro-F1 over languages: **0.987**.

Most frequent confusions (true → predicted, count): Kirundi → Kinyarwanda (29), Nigerian Pidgin → English (14), Dyula → Bambara (5), Bambara → Dyula (4), Xhosa → Zulu (4), Zulu → Swati (4), English → Nigerian Pidgin (4), Northern Sotho → Setswana (3).
These are closely related, partly mutually intelligible pairs.

## Orthography restoration (`restore-v1`)

Input: the sentence as typed on a plain keyboard (no tones, dots, hooks or special letters). Output compared letter by letter with the correctly written sentence.

* **Letter accuracy (restored)** — of the letters that need a mark or special form, share restored exactly right.
* **Word accuracy** — share of words written exactly right.
* **Dictionary baseline** — most frequent written form of each typed word in the training data.

| Language | What is restored | Test sentences | Word acc. as typed | Dictionary baseline | **Nuru restorer** | Letter acc. (restored) |
|---|---|---|---|---|---|---|
| Ewe | ɖ ƒ ɣ ŋ ʋ ɛ ɔ + nasal | 316 | 61.9% | 87.1% | **87.2%** | 85.9% |
| Fon | tones + ɖ ɛ ɔ | 220 | 23.4% | 62.0% | **62.4%** | 68.1% |
| Ga | ɛ ɔ ŋ + nasal | 216 | 52.1% | 90.4% | **91.9%** | 93.6% |
| Hausa | ɓ ɗ ƙ ƴ | 516 | 93.6% | 97.8% | **97.6%** | 82.2% |
| Igbo | ị ọ ụ ṅ | 226 | 61.9% | 94.9% | **95.0%** | 94.1% |
| Twi (Akan) | ɛ ɔ | 223 | 64.4% | 91.9% | **92.3%** | 89.3% |
| Wolof | à é ó ë ñ ŋ | 434 | 80.7% | 96.0% | **95.3%** | 87.1% |
| Yoruba | tones + ẹ ọ ṣ | 385 | 19.7% | 74.1% | **76.5%** | 85.5% |

**Reading these numbers honestly:** v1 learns from only 3,000–8,000 sentences per language, so on frequent words it is about as good as a dictionary lookup (it already includes one). Its edge is on words it never saw (higher letter accuracy). The next jumps come from data: 5–20× more correctly marked text (Wikipedia and BibleTTS transcripts, reviewed native text) and the larger GPU model. Fon is weakest: tones are marked inconsistently in its text.

### Yoruba with Wikipedia (research variant)

Adds 42,725 well-marked Yoruba Wikipedia sentences to training (CC-BY-SA → research only until legal review). Same SMOL test set.

Word accuracy **78.0%**, letter accuracy (restored) 88.5% (v1: 76.5% / 85.5%), after only 5 epochs on CPU with dev loss still falling — the GPU run goes further.

