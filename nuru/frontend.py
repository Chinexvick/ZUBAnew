"""Text front-end for inference: what the user types -> what Nuru should read.

Pronunciation accuracy depends on the text as much as the model:
- Lexicon overrides (configs/lexicon/<lang>.tsv: written<TAB>spoken) for names, brands and loanwords.
- Number handling per language (configs/languages.yaml).
- Tone-mark check: Yoruba/Igbo typed without tone marks is ambiguous ("oko" = husband, hoe,
  vehicle, spear...). We flag it so the app can ask for marked text, and a diacritic-restoration
  model can be plugged in here (planned, see docs/PLAN.md).
"""
from __future__ import annotations

import re
import unicodedata
from functools import lru_cache
from pathlib import Path

from . import config
from .text import normalise, verbalise_numbers

TONAL = {"yor", "ibo", "ewe", "twi"}
_COMBINING_TONES = {"̀", "́", "̄", "̌", "̂"}


@lru_cache(maxsize=None)
def lexicon(lang: str) -> list[tuple[re.Pattern, str]]:
    p = config.CONFIGS / "lexicon" / f"{lang}.tsv"
    if not p.exists():
        return []
    out = []
    for line in p.read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.startswith("#") and "\t" in line:
            w, s = line.split("\t", 1)
            out.append((re.compile(rf"\b{re.escape(w)}\b", re.IGNORECASE), s.strip()))
    return out


def tone_coverage(text: str) -> float:
    """Share of vowels carrying a tone mark (after NFD). ~0 means the text was typed without tones."""
    d = unicodedata.normalize("NFD", text.lower())
    vowels = marked = 0
    for i, ch in enumerate(d):
        if ch in "aeiouɛɔ":
            vowels += 1
            j = i + 1
            while j < len(d) and unicodedata.combining(d[j]):
                if d[j] in _COMBINING_TONES:
                    marked += 1
                    break
                j += 1
    return marked / vowels if vowels else 1.0


def prepare(text: str, lang: str) -> tuple[str, list[str]]:
    warnings = []
    t = normalise(text)
    for pat, spoken in lexicon(lang):
        t = pat.sub(spoken, t)
    policy = config.languages().get(lang, {}).get("numbers", "drop")
    if policy not in ("drop", "keep"):
        t = verbalise_numbers(t, policy)
    elif re.search(r"\d", t):
        warnings.append("digits: write numbers out in words for correct pronunciation")
    if lang in {"yor", "ibo"} and tone_coverage(t) < 0.15 and len(t) > 12:
        warnings.append("tones: text has few or no tone marks; pronunciation may be ambiguous")
    return t, warnings
