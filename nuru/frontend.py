"""Text front-end for inference: what the user types -> what Nuru should read.

Pronunciation accuracy depends on the text as much as the model:
- Lexicon overrides (configs/lexicon/<lang>.tsv: written<TAB>spoken) for names, brands and loanwords.
- Number handling per language (configs/languages.yaml).
- Number reading per language (nuru.lang.numbers; reviewed readers first, drafts flagged).
- Orthography restoration: text typed on a plain keyboard ("E kaaro") is restored to the
  correct orthography ("Ẹ káàrọ̀") by Nuru's restorer before speaking. Marks the user typed
  are always kept.
"""
from __future__ import annotations

import re
import unicodedata
from functools import lru_cache
from pathlib import Path

from . import config
from .lang import numbers as numreaders
from .lang import resolve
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


def prepare(text: str, lang: str, restore: bool = True) -> tuple[str, list[str]]:
    warnings = []
    code = (resolve(lang).code if resolve(lang) else lang)
    t = normalise(text)
    for pat, spoken in lexicon(code):
        t = pat.sub(spoken, t)
    policy = config.languages().get(code, {}).get("numbers", "drop")
    if policy not in ("drop", "keep"):
        t = verbalise_numbers(t, policy)
    elif re.search(r"\d", t):
        t2, done = numreaders.verbalise(t, code, reviewed_only=True)
        if not done:
            t2, done = numreaders.verbalise(t, code, reviewed_only=False)
            if numreaders.available(code, reviewed_only=False):
                warnings.append("numbers: read with a draft number reader (native review pending)")
        t = t2
        if not done:
            warnings.append("digits: write numbers out in words for correct pronunciation")
    if restore:
        from . import engine
        r = engine.restorer(code)
        if r is not None:
            restored = r.restore(t)
            if restored != t:
                warnings.append("orthography: tones/letters restored automatically")
                t = restored
    if code in {"yor", "ibo"} and tone_coverage(t) < 0.15 and len(t) > 12:
        warnings.append("tones: text has few or no tone marks; pronunciation may be ambiguous")
    return t, warnings
