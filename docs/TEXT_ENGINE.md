# Text engine

The text engine makes every other engine more accurate: it decides which language a
text is in and writes it in its correct orthography before Nuru speaks, translates or
learns from it. Results: [reports/text_engine_v1.md](reports/text_engine_v1.md).

## Build it from scratch

```bash
# 1. Text corpus: 47 African languages, licence-tagged, document-split (≈ 1 min)
python -m nuru.corpus.build --out ../data/text --sources smol --cache ../raw
#    (+ waxal transcripts if WaxalNLP shards are cached: --sources smol,waxal)
#    research-only Wikipedia variant: --sources wiki --out ../data/text_wiki

# 2. Language identification (≈ 3 min on 2 CPUs)
python training/train_langid.py --corpus ../data/text --out ../models/langid-v1

# 3. Orthography restoration (CPU: conv tagger; GPU: --kind lstm --hidden 256 --layers 3)
python training/train_restore.py --corpus ../data/text --out ../models/restore-v1 \
    --langs yor,ibo,hau,twi,ewe,wol,fon,gaa --kind conv --hidden 192 --epochs 12

# 4. Report + registry cards
python training/report_text.py --models ../models
```

## Use it

```python
from nuru import engine
engine.detect("E kaaro, se daadaa ni?")          # [{'language': 'yor', 'confidence': ...}, ...]
engine.restore("E kaaro, se daadaa ni?", "yor")  # 'Ẹ káàrọ̀, ṣé dáadáa ni?'
```

API (same server as `/v1/nuru/speak`, models from `NURU_TEXT_MODELS`):

| Endpoint | Body | Returns |
|---|---|---|
| `POST /v1/nuru/detect` | `{"text"}` | top languages with confidence |
| `POST /v1/nuru/restore` | `{"text", "language"?}` | correct orthography (language detected if omitted) |
| `POST /v1/nuru/normalize` | `{"text", "language"}` | the exact text Nuru will read aloud, with warnings |
| `GET /v1/nuru/languages` | — | the registry and which engines support each language |

## Design decisions

* **Keyboard folding is the contract.** A restorer only adds marks and turns plain letters
  into special letters (`e → ẹ/é/è/ẹ́/ẹ̀`, `b → ɓ`); it can never change a letter into a
  different letter. This is enforced by masking, not by hoping the model learns it.
* **User marks win.** Anything the user typed with a mark is kept as typed.
* **Noise is not orthography.** Marks that are not part of a language's writing system
  (e.g. a hook-above typo in Yoruba) are dropped from training targets; forms that occur
  in less than 0.3 % of a letter's uses are treated as typos.
* **Igbo restores dots, not tones** — tone marking in available Igbo text is too sparse
  to learn reliably. Same for tones in Ewe, Twi and Hausa (standard writing leaves
  them unmarked). Yoruba and Fon restore tones.
* **Licence-clean by default.** v1 models use only CC-BY-4.0 data. Variants with
  CC-BY-SA text are kept separate and marked `review` in the registry.

## Next (GPU round)

* BiLSTM / transformer taggers on GPU, Wikipedia + WaxalNLP transcripts for more data.
* Restorers for every tonal language with enough marked text (Fon, Lingala, Bambara…).
* Language ID: snippet augmentation for very short inputs (1–3 words).
* Native spot-checks of 200 restored words per language before production use.
