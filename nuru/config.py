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


def qc() -> dict[str, Any]:
    return load("qc")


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
