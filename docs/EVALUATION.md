# How we judge a Nuru voice

## Automatic (every training run): `eval/evaluate.py`

| Metric | Meaning | Ship gate |
|---|---|---|
| CER (ASR round-trip) | Does Nuru say the right words? Compared with the same ASR on the real human recordings (`cer_human`) | `cer` ≤ 1.5 × `cer_human` |
| Speaker similarity | Does every sentence sound like the same person? | ≥ 0.75 |
| Real-time factor | Speed of generation | < 0.5 on the serving GPU |

## Native listeners (before any voice ships)

Automatic metrics can't hear whether a tone is wrong, whether the rhythm is "foreign", or whether the voice sounds tired, robotic or rude. Only native speakers can.

**Panel:** 10 or more native speakers per language, from more than one region. None of them should have worked on the voice.

**Material:** 30 held-out sentences, presented in random order:

- 10 human recordings, as a hidden reference;
- 10 from the current Nuru voice;
- 10 from the previous best Nuru voice, or a commercial voice if no previous Nuru voice exists.

**Each listener rates every clip (1–5):**

1. **Naturalness:** "Does this sound like a real person from home?"
2. **Pronunciation and tone:** "Are the words and tones right?"
3. **Warmth:** "Would you enjoy learning from this voice?"

Listeners can also flag a clip as `robotic`, `wrong tone`, `foreign accent` or `mispronounced`, and add a comment.

**Pass:**

- Naturalness MOS ≥ 4.0.
- Pronunciation MOS ≥ 4.2.
- Fewer than 10% of ratings flagged `robotic`.
- No word mispronounced by more than 2 listeners.
- The human reference must score ≥ 4.5; otherwise the panel or setup is off and the test is repeated.

Record every result in `runs/<voice>/listening_test.md`, with the date, the panel and the scores.

## Tone accuracy test (tonal languages)

`eval/tone_pairs/<lang>.tsv` lists minimal pairs: words that differ only in tone or vowel
quality, read inside the same carrier sentence. Nuru speaks each word; at least 10 native
listeners write down which word they heard. **Gate: ≥ 95 % correct for every pair.** A
voice that fails is retrained after fixing the text front-end or adding recordings of the
confused words. The language reviewer owns and extends each list (40+ pairs).
