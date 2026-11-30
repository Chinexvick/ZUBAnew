"""Number readers: digits -> words, per language.

Every reader declares `REVIEWED`. Only reviewed readers are used to create training
text; unreviewed (draft) readers may be used at inference when explicitly allowed,
because reading a number in a slightly odd form is better than skipping it — but a
native speaker must sign off before it shapes a model. To review a reader, have a
native speaker check tests/numbers/<lang>.tsv and set REVIEWED = True.
"""
from __future__ import annotations

import re
from importlib import import_module

from ..registry import resolve

_READERS = {"swa": "swa", "hau": "hau", "twi": "twi"}
_NUM = re.compile(r"(?<![\w.])\d{1,3}(?:,\d{3})+(?![\d,])|(?<![\w.])\d+(?![\d])")


def reader(lang: str):
    lg = resolve(lang)
    if lg is None:
        return None
    if lg.code == "pcm" or lg.code == "eng":
        return _English
    mod = _READERS.get(lg.code)
    return import_module(f".{mod}", __name__) if mod else None


class _English:
    REVIEWED = True

    @staticmethod
    def to_words(n: int) -> str:
        from num2words import num2words
        return num2words(n, lang="en")


def available(lang: str, reviewed_only: bool = True) -> bool:
    r = reader(lang)
    return bool(r) and (r.REVIEWED or not reviewed_only)


def verbalise(text: str, lang: str, reviewed_only: bool = True) -> tuple[str, bool]:
    """Replace whole-number tokens with words. Returns (text, complete) where complete is
    False if digits remain (no reader, unreviewed reader, decimals, or out of range)."""
    r = reader(lang)
    if r is None or (reviewed_only and not r.REVIEWED):
        return text, not re.search(r"\d", text)

    def rep(m):
        try:
            return r.to_words(int(m.group(0).replace(",", "")))
        except (ValueError, OverflowError):
            return m.group(0)

    out = _NUM.sub(rep, text)
    return out, not re.search(r"\d", out)
