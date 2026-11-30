"""Text engine service: lazy access to Nuru's text models.

NURU_TEXT_MODELS (default ../models relative to the repo) holds:
    langid-v1/           language identifier
    restore-v1/<lang>/   orthography restorers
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
    p = _ROOT / os.getenv("NURU_LANGID", "langid-v1")
    return LangID.load(p) if (p / "langid.npz").exists() else None


def _restore_dir() -> Path:
    return _ROOT / os.getenv("NURU_RESTORE", "restore-v1")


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
    m = langid()
    if m is None:
        raise RuntimeError("language identifier not installed")
    return [{"language": code, "name": resolve(code).name, "confidence": round(p, 4)}
            for code, p in m.predict(text, k)]


def restore(text: str, lang: str) -> str | None:
    r = restorer(lang)
    return r.restore(text) if r else None
