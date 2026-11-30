"""Quality gates. A clip either passes or gets a single, named rejection reason."""
from __future__ import annotations

from collections import defaultdict
from typing import Iterable

import numpy as np

from .audio import Metrics
from .text import has_digits, letters


def gate(m: Metrics, text: str, cfg: dict, numbers_policy: str = "drop") -> str | None:
    """Return None if the clip passes, else the reason it fails."""
    if not text or letters(text) < cfg["min_chars"]:
        return "empty_or_short_text"
    if numbers_policy == "drop" and has_digits(text):
        return "digits_in_text"
    if m.duration < cfg["min_sec"]:
        return "too_short"
    if m.duration > cfg["max_sec"]:
        return "too_long"
    if m.clip_ratio > cfg["max_clip_ratio"]:
        return "clipping"
    if m.snr_db < cfg["min_snr_db"]:
        return "noisy"
    if m.bandwidth_hz < cfg["min_bandwidth_hz"]:
        return "low_bandwidth"
    if m.lead_sil > cfg["max_lead_silence"]:
        return "long_leading_silence"
    if m.peak < 0.02:
        return "near_silent"
    return None


def rate_outliers(rows: Iterable[dict], z_max: float) -> set[str]:
    """Characters-per-second outliers per speaker: usually misaligned text or truncated audio."""
    by_spk: dict[str, list[tuple[str, float]]] = defaultdict(list)
    for r in rows:
        speech = max(r["metrics"]["duration"] - r["metrics"]["lead_sil"] - r["metrics"]["trail_sil"], 0.3)
        by_spk[r["speaker"]].append((r["id"], letters(r["text"]) / speech))
    bad: set[str] = set()
    for items in by_spk.values():
        if len(items) < 20:
            continue
        rates = np.array([v for _, v in items])
        med = np.median(rates)
        mad = np.median(np.abs(rates - med)) * 1.4826 + 1e-6
        for (uid, v) in items:
            if abs(v - med) / mad > z_max:
                bad.add(uid)
    return bad
