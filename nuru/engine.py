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


def _restore_candidates(code: str):
    """All trained restorers for a language allowed by the data policy, best test word accuracy first.
    Directories ending in '-wiki' contain CC-BY-SA text (licence class 'review')."""
    import json
    from .policy import allowed
    out = []
    for d in _ROOT.glob("restore-v*"):
        p = d / code
        if not (d.is_dir() and (p / "model.pt").exists() and (p / "meta.json").exists()):
            continue
        cls = "review" if d.name.endswith("-wiki") else "yes"
        from .platform.switches import is_enabled
        srcs = ["google/smol"] + (["wikimedia/wikipedia"] if d.name.endswith("-wiki") else [])
        if not is_enabled(f"{d.name}/{code}", cls, srcs)[0]:
            continue
        try:
            acc = json.loads((p / "metrics.json").read_text())["nuru_restorer"]["word_acc"]
        except Exception:
            acc = 0.0
        out.append((acc, p))
    return [p for _, p in sorted(out, reverse=True)]


@lru_cache(maxsize=32)
def restorer(lang: str):
    lg = resolve(lang)
    if lg is None:
        return None
    if os.getenv("NURU_RESTORE"):
        p = _restore_dir() / lg.code
        ok = (p / "model.pt").exists() and (p / "meta.json").exists()
    else:
        cands = _restore_candidates(lg.code)
        p, ok = (cands[0], True) if cands else (None, False)
    if not ok:
        return None
    with _lock:
        from .models.restore import Restorer
        return Restorer.load(p)


def restorable() -> list[str]:
    langs = {p.name for d in _ROOT.glob("restore-v*") if d.is_dir() for p in d.iterdir()
             if (p / "model.pt").exists() and (p / "meta.json").exists()}
    return sorted(l for l in langs if _restore_candidates(l))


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


def reload():
    """Drop cached models so the next request applies the current switches."""
    restorer.cache_clear()
    langid.cache_clear()


try:
    from .platform.switches import on_change as _on_change
    _on_change(lambda _s: reload())
except Exception:  # switches are optional in minimal installs
    pass
