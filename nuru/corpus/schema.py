from __future__ import annotations

import hashlib
from dataclasses import asdict, dataclass


@dataclass
class TextRecord:
    id: str
    doc_id: str          # split unit: all sentences of one document share a split
    language: str        # Nuru code (nuru.lang registry)
    text: str
    source: str          # e.g. smol_sent, smol_doc, gatitos, wikipedia
    licence: str
    commercial: str      # yes | review | no
    en: str | None = None    # English side when parallel
    kind: str = "sentence"   # sentence | term
    split: str = ""

    def to_dict(self) -> dict:
        return {k: v for k, v in asdict(self).items() if v is not None}


def split_of(doc_id: str, dev: float = 0.05, test: float = 0.05) -> str:
    """Stable split from the document id (same doc -> same split on every machine)."""
    h = int(hashlib.sha1(doc_id.encode("utf-8")).hexdigest()[:8], 16) / 0xFFFFFFFF
    if h < test:
        return "test"
    if h < test + dev:
        return "dev"
    return "train"
