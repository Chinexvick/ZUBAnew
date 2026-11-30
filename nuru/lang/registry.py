"""Language registry loaded from configs/lang/registry.yaml."""
from __future__ import annotations

from dataclasses import dataclass, field
from functools import lru_cache
from pathlib import Path

import yaml

_PATH = Path(__file__).resolve().parents[2] / "configs" / "lang" / "registry.yaml"


@dataclass(frozen=True)
class Language:
    code: str
    name: str
    family: str
    script: str
    countries: tuple[str, ...]
    tone: str
    tone_marks: str
    letters: str
    fold: dict = field(hash=False, compare=False)
    codes: dict = field(hash=False, compare=False)

    @property
    def tonal(self) -> bool:
        return self.tone == "lexical"

    def ext(self, resource: str) -> str | None:
        """Code used by an external resource (smol, wiki, waxal, madlad, omni, iso1)."""
        return self.codes.get(resource)


@lru_cache(maxsize=1)
def _load() -> dict[str, Language]:
    raw = yaml.safe_load(_PATH.read_text(encoding="utf-8"))
    out = {}
    for code, d in raw.items():
        out[code] = Language(code=code, name=d["name"], family=d["family"], script=d["script"],
                             countries=tuple(d.get("countries") or ()), tone=d["tone"],
                             tone_marks=d["tone_marks"], letters=d.get("letters") or "",
                             fold=dict(d.get("fold") or {}), codes=dict(d.get("codes") or {}))
    return out


def all_languages() -> list[Language]:
    return list(_load().values())


def get(code: str) -> Language:
    lang = resolve(code)
    if lang is None:
        raise KeyError(f"unknown language: {code!r}")
    return lang


@lru_cache(maxsize=512)
def resolve(code: str) -> Language | None:
    """Accept a Nuru code, ISO 639-1, or any external code (e.g. 'yo', 'ak', 'bm-Nkoo', 'yor_Latn')."""
    if not code:
        return None
    reg = _load()
    c = code.strip()
    if c in reg:
        return reg[c]
    low = c.lower()
    if low in reg:
        return reg[low]
    for lang in reg.values():
        if c in lang.codes.values() or low in (str(v).lower() for v in lang.codes.values()):
            return lang
    return None


def by_code(resource: str) -> dict[str, Language]:
    """Map external code -> Language for one resource, e.g. by_code('smol')['ak'] -> Twi."""
    return {lang.codes[resource]: lang for lang in _load().values() if resource in lang.codes}
