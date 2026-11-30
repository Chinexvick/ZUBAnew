"""Cleaning, filtering and deduplication for text corpora."""
from __future__ import annotations

import re
import unicodedata

from ..lang import fold
from ..text import normalise

_SENT = re.compile(r"(?<=[.!?])\s+(?=[\"'(\[]?[A-ZÀ-ÖØ-ÞĀ-ſƁ-ɏḀ-ỿ])")
_URL = re.compile(r"https?://|www\.|\S+@\S+\.\w+")
_HEADING = re.compile(r"^\s*(==+.*==+|#+\s)")
_LATIN = re.compile(r"[A-Za-zÀ-ɏḀ-ỿ]")


def split_sentences(text: str) -> list[str]:
    out = []
    for para in (text or "").split("\n"):
        para = para.strip()
        if not para or _HEADING.match(para):
            continue
        out.extend(s.strip() for s in _SENT.split(para) if s.strip())
    return out


def script_share(text: str, script: str) -> float:
    """Share of letters that belong to the expected script."""
    letters = [c for c in text if unicodedata.category(c).startswith("L")]
    if not letters:
        return 0.0
    if script == "Latn":
        ok = sum(1 for c in letters if _LATIN.match(unicodedata.normalize("NFD", c)[0]) or c in "ɓɗƙƴɛɔŋɖƒɣʋɩɲƁƊƘƳƐƆŊƉƑƔƲƝ")
    elif script == "Ethi":
        ok = sum(1 for c in letters if 0x1200 <= ord(c) <= 0x139F or 0x2D80 <= ord(c) <= 0x2DDF)
    elif script == "Nkoo":
        ok = sum(1 for c in letters if 0x07C0 <= ord(c) <= 0x07FF)
    elif script == "Tfng":
        ok = sum(1 for c in letters if 0x2D30 <= ord(c) <= 0x2D7F)
    else:
        return 1.0
    return ok / len(letters)


def mark_density(text: str) -> float:
    """Share of vowels that carry any combining mark (tone/underdot/diaeresis)."""
    d = unicodedata.normalize("NFD", text.lower())
    vowels = marked = 0
    for i, ch in enumerate(d):
        if ch in "aeiouɛɔ":
            vowels += 1
            if i + 1 < len(d) and unicodedata.combining(d[i + 1]):
                marked += 1
    return round(marked / vowels, 3) if vowels else 0.0


def clean_text(text: str, script: str, kind: str = "sentence") -> tuple[str | None, str | None]:
    """Return (clean_text, None) or (None, reject_reason)."""
    t = normalise(text)
    if not t:
        return None, "empty"
    if _URL.search(t):
        return None, "url"
    words = t.split()
    if kind == "sentence" and not (2 <= len(words) <= 80):
        return None, "length"
    letters = sum(1 for c in t if unicodedata.category(c).startswith("L"))
    if letters < max(2, 0.55 * len(t.replace(" ", ""))):
        return None, "symbols"
    if script_share(t, script) < 0.9:
        return None, "script"
    return t, None


def dedup_key(text: str, lang: str) -> str:
    """Exact-duplicate key, mark-insensitive and case/punctuation-insensitive."""
    f = fold(text, lang).lower()
    return re.sub(r"[\W_]+", " ", f).strip()
