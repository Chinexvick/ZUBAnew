# Native recording kit — from 0 to a native Nuru voice in any African language

Open data covers about 210 African languages, most of them thinly
([reports/speech_coverage.md](reports/speech_coverage.md)). Getting to 500 languages, each
sounding like a real native speaker, means recording native speakers ourselves. This kit
makes every recording usable for training on day one.

## 1. Who records

| Role | Per language | Notes |
|---|---|---|
| Lead voice talents | 2 (1 female, 1 male) | Flagship voices. Studio or a quiet treated room. See [VOICE_TALENT.md](VOICE_TALENT.md). |
| Community speakers | 20–50 (balanced gender, ages 18–70, main dialect regions) | Phone or laptop. Gives Nuru accents, ASR data and more voices. |
| Language reviewer | 1–2 native linguists or teachers | Writes/corrects scripts with full tone marks, checks transcripts, signs off number readers and listening tests. |

Every person signs the **voice and data release** (template below) before recording. They are
paid fairly and told plainly that the recordings train AI voices sold through Zualingo and the
Nuru API. A named voice is only offered with that person's explicit, separate permission.

## 2. What they record

Generate the script per language from the text factory:

```bash
python -m nuru.speech.scripts --corpus data/text --lang yor --n 1500 --out data/scripts
```

`<lang>_script.csv` has three sections:

* `read_balanced`: sentences chosen to cover every sound, tone pattern, word start/end and
  question/exclamation intonation the corpus shows (Yoruba: 800 sentences cover ≈ 75 % of
  sound units, Twi/Hausa ≥ 94 %). No English words carried over, no brackets, no digits.
* `conversation_free_speech`: prompts ("greet a friend you have not seen for a long time…")
  answered **freely, 1–2 minutes each**. This is the material that makes Nuru sound like a
  person talking, not reading. We transcribe it afterwards (ASR + reviewer).
* `app_line_translate_then_read`: product lines the reviewer translates naturally first.

Before recording, the reviewer checks every `read_balanced` line, fixes any spelling or tone
marks, and deletes anything that sounds unnatural. **The talent reads exactly what is written;
if they say it differently, the text is changed to match what they said.**

| Talent type | Read | Free speech | Total finished audio |
|---|---|---|---|
| Lead voice | 1,500–2,500 lines | 60–90 min | 3–5 h |
| Community speaker | 150–300 lines | 15–20 min | 30–45 min |

## 3. How to record

**Studio / lead voices:** 48 kHz, 24-bit, mono WAV; treated room (noise floor < −60 dBFS);
large-diaphragm condenser ≈ 20 cm with pop filter; peaks ≈ −6 dBFS; no compression, EQ or
noise reduction; 0.3–0.5 s silence before and after each line; break every 45 minutes.

**Phone / community:** a quiet indoor room with curtains or soft furniture, not a bathroom or
kitchen; fan, TV and generator off; phone 20–30 cm from the mouth, held still, case not
covering the mic; voice-memo app in the highest WAV/lossless setting (never WhatsApp voice
notes, which compress heavily); one line per file, or one long file per section with a
2-second pause between lines (our segmenter splits at pauses).

**Delivery:** talk the way you talk at home with family. Not a news voice, not a church voice
(unless the line is a prayer). Natural speed, natural tones, natural laughs.

## 4. File layout and ingestion

```
data/studio/<lang>/<speaker_id>/wavs/<line_id>.wav
data/studio/<lang>/<speaker_id>/metadata.csv        # <line_id>|<exact text as spoken>
data/studio/<lang>/<speaker_id>/speaker.json        # {"gender","age_band","region","dialect","consent_id"}
```

Phone sessions recorded as one long file per section are split into lines automatically
(the N−1 longest pauses for N lines; refuses to write anything if the count does not match):

```bash
python -m nuru.speech.split_session --audio session3.wav --script data/scripts/yor_script.csv \
    --first yor_r0201 --lines 100 --speaker spk07 --out data/studio/yor
python -m nuru.cli build --local data/studio/yor --local-lang yor --out data/own_yor
```

The same QC gates as public data apply (clipping, noise, bandwidth, silence, speaking-rate
outliers). The build report lists every rejected file and why, so the producer can re-record
the same day.

## 5. Acceptance per language

1. Reviewer signs off the script.
2. QC keeps ≥ 90 % of a lead talent's lines (otherwise fix the room or mic).
3. The trained voice passes [EVALUATION.md](EVALUATION.md): ASR intelligibility, MOS ≥ 4.0 from
   10 native listeners, tone accuracy ≥ 95 % on a tone-minimal-pair list written by the reviewer.
4. Only then is the voice published in the API.

## 6. Voice and data release (template, to be reviewed by Zualingo's lawyer)

> I, ______ (the "Speaker"), agree that Zualingo may record my voice and use the recordings
> and any transcripts to research, train, evaluate and improve artificial intelligence models,
> including synthetic voices that sound like me, and to offer products built from them
> commercially worldwide, including through the Zualingo app and the Nuru API. Zualingo will
> not use my name or say that a voice is mine without my separate written permission. I have
> been paid ______ for this work. I confirm I am 18 or older and a native speaker of ______.
> Signed / date / consent ID.

## 7. Scaling to hundreds of languages

* Waves follow the coverage map: Tier S/S* languages train now, Tier A next (best speakers
  selected automatically), Tier B and C are recording-led.
* Community recording can later move into the Zualingo app ("Teach Nuru your language"),
  with the same release shown in-app, payment in ZUBA points, the same scripts, and the same QC
  run automatically on upload.
