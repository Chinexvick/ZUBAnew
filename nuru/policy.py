"""Data policy: which licence classes go into a build.

    commercial  only `yes` (CC0 / CC-BY / owned)                 -> voices you can sell today
    open        `yes` + `review` (CC-BY-SA, unclear licence)     -> DEFAULT: everything openly released
    all         also `no` (non-commercial: NaijaVoices, VoiceAfrica ...) -> separate research builds

Set with NURU_DATA_POLICY or --policy. Every clip/sentence keeps its licence tag whatever the
policy, and every model card lists the licences that went in, so a legal review later can see
exactly what each model contains.
"""
from __future__ import annotations

import os

LEVELS = {"commercial": {"yes"}, "open": {"yes", "review"}, "all": {"yes", "review", "no"}}
DEFAULT = "open"


def _dashboard_policy() -> str | None:
    try:
        from .platform.switches import load
        return load().get("policy")
    except Exception:
        return None


def current(policy: str | None = None) -> str:
    """Explicit argument > dashboard switch > NURU_DATA_POLICY > default ('open')."""
    p = (policy or _dashboard_policy() or os.getenv("NURU_DATA_POLICY") or DEFAULT).lower()
    if p not in LEVELS:
        raise ValueError(f"unknown data policy {p!r}; use one of {sorted(LEVELS)}")
    return p


def allowed(commercial: str | None, policy: str | None = None) -> bool:
    return (commercial or "review") in LEVELS[current(policy)]


def classes(policy: str | None = None) -> tuple[str, ...]:
    return tuple(sorted(LEVELS[current(policy)]))
