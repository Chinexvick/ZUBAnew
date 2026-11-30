"""Split long recordings (30 s – 3 min passages) into sentence-sized clips.

No alignment model needed: sentence boundaries in the text are mapped to their
expected time by character position, then snapped to the nearest real pause.
A split is only accepted when every boundary finds a pause close by; otherwise
the recording is rejected rather than risking text/audio drift.
"""
from __future__ import annotations

import re

import numpy as np

_SENT = re.compile(r"(?<=[.!?;:])\s+")
_CLAUSE = re.compile(r"(?<=[,.!?;:])\s+")


def pauses(x: np.ndarray, sr: int, min_pause: float = 0.25, rel_db: float = 35.0) -> list[tuple[float, float]]:
    hop = int(0.01 * sr)
    n = len(x) // hop
    if n < 10:
        return []
    fr = x[: n * hop].reshape(n, hop)
    db = 10 * np.log10(np.mean(fr**2, axis=1) + 1e-12)
    quiet = db < (np.percentile(db, 95) - rel_db)
    out, start = [], None
    for i, q in enumerate(quiet):
        if q and start is None:
            start = i
        elif not q and start is not None:
            if (i - start) * 0.01 >= min_pause:
                out.append((start * 0.01, i * 0.01))
            start = None
    return out


def split(x: np.ndarray, sr: int, text: str, max_sec: float = 30.0, min_sec: float = 2.0,
          tolerance: float | None = None) -> list[tuple[np.ndarray, str]] | None:
    """Try sentence boundaries first, then clause (comma) boundaries."""
    for pattern in (_SENT, _CLAUSE):
        out = _split(x, sr, text, pattern, max_sec, min_sec, tolerance)
        if out:
            return out
    return None


def _split(x, sr, text, pattern, max_sec, min_sec, tolerance):
    sents = [s.strip() for s in pattern.split(text) if s.strip()]
    if len(sents) < 2:
        return None
    if tolerance is None:
        tolerance = max(1.2, 0.06 * len(x) / sr)
    ps = pauses(x, sr)
    if not ps:
        return None
    total = len(x) / sr
    lead = ps[0][1] if ps[0][0] == 0 else 0.0
    trail = total - ps[-1][0] if abs(ps[-1][1] - total) < 0.02 else 0.0
    speech = total - lead - trail
    lens = np.array([len(s) for s in sents], dtype=float)
    cuts = _cuts_sequential(ps, lens, lead, speech, tolerance) or _cuts_global(ps, lens, lead, speech, tolerance)
    if not cuts:
        return None
    # group sentences into pieces no longer than max_sec
    bounds = [0.0] + cuts + [total]
    pieces, cur_start, cur_text = [], 0.0, []
    for i, s in enumerate(sents):
        end = bounds[i + 1]
        if cur_text and end - cur_start > max_sec:
            pieces.append((cur_start, bounds[i], " ".join(cur_text)))
            cur_start, cur_text = bounds[i], []
        cur_text.append(s)
    pieces.append((cur_start, total, " ".join(cur_text)))
    out = []
    for a, b, t in pieces:
        if b - a > max_sec or b - a < min_sec:
            return None
        out.append((x[int(a * sr): int(b * sr)], t))
    return out


def _cuts_global(ps, lens, lead, speech, tolerance):
    """Expected time of every boundary from its character position in the whole text."""
    chars = np.cumsum(lens)
    cuts, used = [], -1
    for c in chars[:-1]:
        expected = lead + speech * c / chars[-1]
        best, best_d = None, tolerance
        for j, (a, b) in enumerate(ps):
            if j <= used:
                continue
            d = abs((a + b) / 2 - expected)
            if d < best_d:
                best, best_d = j, d
        if best is None:
            return None
        used = best
        cuts.append((ps[best][0] + ps[best][1]) / 2)
    return cuts


def _cuts_sequential(ps, lens, lead, speech, tolerance):
    """Predict each boundary from the previous snapped cut, so drift never accumulates."""
    rate = speech / lens.sum()
    cuts, used, last_t = [], -1, lead
    for k in range(len(lens) - 1):
        seg = lens[k] * rate
        expected = last_t + seg
        tol = max(0.8, 0.3 * seg + 0.6)
        best, best_d = None, tol
        for j, (a, b) in enumerate(ps):
            if j <= used:
                continue
            mid = (a + b) / 2
            if mid > expected + tol:
                break
            d = abs(mid - expected) - 0.15 * min(b - a, 1.0)
            if d < best_d:
                best, best_d = j, d
        if best is None:
            return None
        used = best
        last_t = (ps[best][0] + ps[best][1]) / 2
        cuts.append(last_t)
    return cuts
