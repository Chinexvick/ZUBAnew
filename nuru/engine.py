"""Text engine service: lazy access to Nuru's text models.

NURU_TEXT_MODELS (default ../models relative to the repo) holds:
    langid-v*/           language identifier (latest version wins; NURU_LANGID to pin)
    restore-v*/<lang>/   orthography restorers (latest; NURU_RESTORE to pin; '-wiki' research variants skipped)
"""
from __future__ import annotations

import os
import threading
from functools import lru_cache
from pathlib import Path

from .lang import resolve

_ROOT = Path(os.getenv("NURU_TEXT_MODELS", Path(__file__).resolve().parents[2] / "models"))
_lock = threading.Lock()


def models_dir() -> Path:
    return _ROOT


@lru_cache(maxsize=1)
def langid():
    from .models.langid import LangID
    name = os.getenv("NURU_LANGID") or (sorted(d.name for d in _ROOT.glob("langid-v*") if d.is_dir()) or ["langid-v1"])[-1]
    p = _ROOT / name
    return LangID.load(p) if (p / "langid.npz").exists() else None


def _restore_dir() -> Path:
    name = os.getenv("NURU_RESTORE") or (sorted(d.name for d in _ROOT.glob("restore-v*")
                                                if d.is_dir() and not d.name.endswith("-wiki")) or ["restore-v1"])[-1]
    return _ROOT / name


@lru_cache(maxsize=32)
def restorer(lang: str):
    lg = resolve(lang)
    if lg is None:
        return None
    p = _restore_dir() / lg.code
    if not ((p / "model.pt").exists() and (p / "meta.json").exists()):
        return None
    with _lock:
        from .models.restore import Restorer
        return Restorer.load(p)


def restorable() -> list[str]:
    d = _restore_dir()
    return sorted(p.name for p in d.glob("*") if (p / "model.pt").exists() and (p / "meta.json").exists()) if d.exists() else []


def detect(text: str, k: int = 3) -> list[dict]:
    """Top-k languages. `reliable` is False for very short input (< 2 words or < 8 letters),
    where any language identifier is guessing; callers should ask the user or use context."""
    m = langid()
    if m is None:
        raise RuntimeError("language identifier not installed")
    letters = sum(ch.isalpha() for ch in text)
    reliable = len(text.split()) >= 2 and letters >= 8
    return [{"language": code, "name": resolve(code).name, "confidence": round(p, 4), "reliable": reliable}
            for code, p in m.predict(text, k)]


def restore(text: str, lang: str) -> str | None:
    r = restorer(lang)
    return r.restore(text) if r else None
