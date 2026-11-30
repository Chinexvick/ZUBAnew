"""Model registry with licence lineage.

Every trained artefact gets a card in registry/<name>.json:
  base model + licence, every dataset + licence + commercial flag, config, metrics,
  and a computed `commercial` verdict: the most restrictive input wins
  (any 'no' -> no; else any 'review' -> review; else yes).
"""
from __future__ import annotations

import hashlib
import json
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "registry"
_ORDER = {"yes": 0, "review": 1, "no": 2}

# Licences of base models and datasets used anywhere in Nuru (verified at time of adding).
KNOWN = {
    "Qwen/Qwen3-TTS-12Hz-1.7B-Base": ("Apache-2.0", "yes"),
    "Qwen/Qwen3-TTS-12Hz-0.6B-Base": ("Apache-2.0", "yes"),
    "facebook/omniASR-CTC-1B": ("Apache-2.0", "yes"),
    "facebook/omniASR-LLM-7B": ("Apache-2.0", "yes"),
    "google/madlad400-3b-mt": ("Apache-2.0", "yes"),
    "google/madlad400-7b-mt": ("Apache-2.0", "yes"),
    "facebook/nllb-200": ("CC-BY-NC-4.0", "no"),
    "google/smol": ("CC-BY-4.0", "yes"),
    "wikimedia/wikipedia": ("CC-BY-SA-4.0", "review"),
    "facebook/omnilingual-asr-corpus": ("CC-BY-4.0", "yes"),
    "mozilla/common-voice": ("CC0-1.0", "yes"),
    "openlanguagedata/flores_plus": ("CC-BY-SA-4.0", "eval-only"),
    "nuru/from-scratch": ("own", "yes"),
}


def verdict(flags) -> str:
    flags = [f for f in flags if f != "eval-only"]
    return max(flags, key=lambda f: _ORDER.get(f, 2)) if flags else "yes"


def file_hash(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()[:16]


def register(name: str, task: str, base: str, datasets: list[dict], metrics: dict,
             config: dict | None = None, artefacts: list[Path] | None = None,
             languages: list[str] | None = None, notes: str = "") -> dict:
    """datasets: [{"name": ..., "licence": ..., "commercial": yes|review|no}]"""
    base_lic, base_com = KNOWN.get(base, ("unknown", "review"))
    card = {
        "name": name,
        "task": task,
        "languages": languages or [],
        "created": time.strftime("%Y-%m-%d"),
        "base": {"name": base, "licence": base_lic, "commercial": base_com},
        "datasets": datasets,
        "commercial": verdict([base_com] + [d["commercial"] for d in datasets]),
        "config": config or {},
        "metrics": metrics,
        "artefacts": {str(Path(a).name): file_hash(Path(a)) for a in (artefacts or []) if Path(a).exists()},
        "notes": notes,
    }
    ROOT.mkdir(exist_ok=True)
    (ROOT / f"{name}.json").write_text(json.dumps(card, indent=1, ensure_ascii=False), encoding="utf-8")
    return card


def cards() -> list[dict]:
    return [json.loads(p.read_text(encoding="utf-8")) for p in sorted(ROOT.glob("*.json"))]
