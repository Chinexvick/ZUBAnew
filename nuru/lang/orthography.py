"""Orthography helpers.

*Keyboard folding* turns correctly written text into what people type on a plain
keyboard: combining marks removed (tones, underdots, tildes, diaereses) and special
letters mapped to their ASCII look-alikes per language (ɛ->e, ɓ->b ...). Folding is
character-aligned: one output character per input character, which lets the
restoration model tag each typed character with its correct form.
"""
from __future__ import annotations

import unicodedata
from functools import lru_cache

from .registry import resolve


def nfc(text: str) -> str:
    return unicodedata.normalize("NFC", text or "")


def is_mark(ch: str) -> bool:
    return unicodedata.category(ch) == "Mn"


def split_marks(ch: str) -> tuple[str, str]:
    """'ọ́' -> ('o', '̣́'): base letter and its combining marks (canonical order)."""
    d = unicodedata.normalize("NFD", ch)
    base = "".join(c for c in d if not is_mark(c))
    marks = "".join(c for c in d if is_mark(c))
    return base, marks


def strip_marks(text: str) -> str:
    d = unicodedata.normalize("NFD", text or "")
    return unicodedata.normalize("NFC", "".join(c for c in d if not is_mark(c)))


@lru_cache(maxsize=64)
def _fold_map(lang: str | None) -> dict:
    lg = resolve(lang) if lang else None
    return dict(lg.fold) if lg else {}


@lru_cache(maxsize=65536)
def _fold_char(ch: str, lang: str | None) -> str:
    base, _ = split_marks(ch)
    if len(base) != 1:          # e.g. a lone combining mark
        return base or ""
    return _fold_map(lang).get(base, base)


def fold_char(ch: str, lang: str | None = None) -> str:
    return _fold_char(ch, lang)


def clusters(text: str) -> list[str]:
    """Split into letter clusters: one base character plus its combining marks, each NFC.
    'ẹ́' is one cluster even though NFC needs two code points for it."""
    out: list[str] = []
    for c in unicodedata.normalize("NFD", text or ""):
        if is_mark(c) and out:
            out[-1] += c
        else:
            out.append(c)
    return [unicodedata.normalize("NFC", x) for x in out]


def fold(text: str, lang: str | None = None) -> str:
    """Keyboard folding, aligned to clusters: len(fold(t)) == len(clusters(t))."""
    return "".join(_fold_char(c, lang) or c for c in clusters(text))
