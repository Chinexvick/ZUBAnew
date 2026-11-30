"""Text normalisation that respects African orthographies.

Rules:
- Unicode NFC, so "ẹ́" is always the same code points (tone + underdot survive).
- Never strip diacritics: in Yoruba, Igbo, Ewe etc. they change the word.
- Remove transcription debris (stray '=' '#' '*', bracketed notes, double spaces).
- Normalise quotes/dashes/ellipses so the model sees one form.
- Utterances with digits are flagged: numbers must be spoken out in the language,
  and a wrong verbalisation teaches the model the wrong words.
"""
from __future__ import annotations

import re
import unicodedata

_QUOTES = {"‘": "'", "’": "'", "ʼ": "'", "“": '"', "”": '"', "«": '"', "»": '"'}
_DASHES = {"–": "-", "—": "-", "−": "-"}
_DEBRIS = re.compile(r"[=#*_~^|<>\\{}]")
_BRACKETS = re.compile(r"\[[^\]]*\]|\{[^}]*\}|<[a-z_]+>")
# "méjìdínláàádóje (128)": the number is already written out; the narrator does not read the digits
_PAREN_NUM = re.compile(r"\s*\(\s*\d[\d,.\s]*\)")
_SPACE_PUNCT = re.compile(r"\s+([,.;:!?])")
_MULTI_PUNCT = re.compile(r"([,.;:!?])\1+")
_WS = re.compile(r"\s+")
_DIGIT = re.compile(r"\d")
_CTRL = re.compile(r"[\u0000-\u0008\u000b-\u001f\u007f​-‏ - ﻿]")


def normalise(text: str) -> str:
    t = unicodedata.normalize("NFC", text or "")
    t = _CTRL.sub(" ", t)
    for a, b in {**_QUOTES, **_DASHES}.items():
        t = t.replace(a, b)
    t = t.replace("…", "...")
    t = _BRACKETS.sub(" ", t)
    t = _PAREN_NUM.sub("", t)
    t = _DEBRIS.sub(" ", t)
    t = _WS.sub(" ", t).strip()
    t = _SPACE_PUNCT.sub(r"\1", t)
    t = _MULTI_PUNCT.sub(r"\1", t)
    t = t.strip(" -")
    return t


def has_digits(text: str) -> bool:
    return bool(_DIGIT.search(text))


def letters(text: str) -> int:
    return sum(1 for c in text if unicodedata.category(c).startswith("L"))


def charset(texts) -> dict[str, int]:
    out: dict[str, int] = {}
    for t in texts:
        for c in t:
            out[c] = out.get(c, 0) + 1
    return dict(sorted(out.items(), key=lambda kv: -kv[1]))


def verbalise_numbers(text: str, lang: str = "en") -> str:
    """Spell out digits (only for languages where num2words is correct, e.g. Pidgin -> English)."""
    try:
        from num2words import num2words
    except Exception:  # pragma: no cover
        return text

    def rep(m):
        raw = m.group(0).replace(",", "")
        try:
            return num2words(float(raw) if "." in raw else int(raw), lang=lang)
        except Exception:
            return m.group(0)

    return re.sub(r"\d+(?:[.,]\d+)*", rep, text)
