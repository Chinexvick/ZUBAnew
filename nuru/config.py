from __future__ import annotations

from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parent.parent
CONFIGS = ROOT / "configs"


def load(name: str) -> dict[str, Any]:
    """Load configs/<name>.yaml."""
    with open(CONFIGS / f"{name}.yaml", encoding="utf-8") as f:
        return yaml.safe_load(f) or {}


# Recording-quality rules the dashboard may change, with the safe range for each.
QC_BOUNDS = {"min_sec": (0.5, 5.0), "max_sec": (5.0, 40.0), "min_snr_db": (10.0, 50.0), "min_bandwidth_hz": (3000, 12000),
             "max_clip_ratio": (0.0, 0.01), "loudness_lufs": (-30.0, -14.0), "rate_z_max": (2.0, 6.0),
             "max_lead_silence": (0.5, 10.0), "min_voice_minutes": (10, 300), "val_fraction": (0.01, 0.2)}


def qc() -> dict[str, Any]:
    """configs/qc.yaml, overridden by Nuru Admin → Engine settings → Recording quality (clamped to QC_BOUNDS)."""
    cfg = load("qc")
    try:
        from .platform.control import setting
        over = setting("engine.qc", {}) or {}
    except Exception:
        over = {}
    for k, (lo, hi) in QC_BOUNDS.items():
        v = over.get(k)
        if isinstance(v, (int, float)) and not isinstance(v, bool):
            cfg[k] = type(cfg.get(k, v))(min(hi, max(lo, v)))
    if cfg["min_sec"] >= cfg["max_sec"]:
        cfg["min_sec"], cfg["max_sec"] = load("qc")["min_sec"], load("qc")["max_sec"]
    return cfg


def languages() -> dict[str, Any]:
    return load("languages")


def sources() -> dict[str, Any]:
    return load("sources")


def waxal_licence(lang: str) -> tuple[str, str]:
    """(licence, commercial flag) for a WaxalNLP TTS language folder."""
    for provider in sources()["waxal_tts"]["licenses_by_provider"].values():
        if lang in provider["languages"]:
            return provider["license"], provider["commercial"]
    return "unknown", "no"
