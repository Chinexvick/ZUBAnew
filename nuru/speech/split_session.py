"""Split a long session recording (one file per script section, ~2 s pause between lines)
into one clip per line, in the format the voice builder ingests.

python -m nuru.speech.split_session --audio session.wav --script data/scripts/yor_script.csv \
    --first yor_r0001 --speaker spk01 --out data/studio/yor

Finds the N-1 longest pauses for N script lines (starting at --first, in order), so a stray
breath or short hesitation never splits a line. Writes wavs/<line_id>.wav and appends to
metadata.csv. If the session has fewer or more lines than expected, it says so and writes
nothing — the producer re-checks rather than training on misaligned text.
"""
from __future__ import annotations

import argparse
import csv
from pathlib import Path

import numpy as np
import soundfile as sf

from ..audio import decode


def pauses(x: np.ndarray, sr: int, frame_ms: float = 20, min_pause: float = 0.8, rel_db: float = -35):
    """[(start_s, end_s)] of low-energy stretches at least min_pause long."""
    hop = int(sr * frame_ms / 1000)
    n = len(x) // hop
    if n == 0:
        return []
    fr = x[: n * hop].reshape(n, hop)
    db = 10 * np.log10((fr ** 2).mean(1) + 1e-12)
    thr = np.percentile(db, 95) + rel_db
    quiet = db < thr
    out, start = [], None
    for i, q in enumerate(np.append(quiet, False)):
        if q and start is None:
            start = i
        elif not q and start is not None:
            if (i - start) * hop / sr >= min_pause:
                out.append((start * hop / sr, i * hop / sr))
            start = None
    return out


def split(x: np.ndarray, sr: int, n_lines: int, pad: float = 0.3) -> list[tuple[int, int]] | None:
    ps = pauses(x, sr)
    # ignore leading/trailing silence
    inner = [p for p in ps if p[0] > 0.05 and p[1] < len(x) / sr - 0.05]
    if len(inner) < n_lines - 1:
        return None
    cuts = sorted(sorted(inner, key=lambda p: p[0] - p[1])[: n_lines - 1])   # longest pauses, in time order
    bounds, prev = [], 0.0
    for a, b in cuts:
        bounds.append((prev, a))
        prev = b
    bounds.append((prev, len(x) / sr))
    segs = []
    for a, b in bounds:
        s = max(0, int((a - pad) * sr)) if a > 0 else 0
        e = min(len(x), int((b + pad) * sr))
        segs.append((s, e))
    return segs


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--audio", required=True)
    ap.add_argument("--script", required=True, type=Path)
    ap.add_argument("--first", required=True, help="line id of the first line read in this file")
    ap.add_argument("--lines", type=int, default=None, help="how many lines were read (default: until script end)")
    ap.add_argument("--speaker", required=True)
    ap.add_argument("--out", required=True, type=Path)
    a = ap.parse_args(argv)
    rows = [r for r in csv.DictReader(open(a.script, encoding="utf-8")) if r["section"] == "read_balanced"]
    ids = [r["id"] for r in rows]
    i0 = ids.index(a.first)
    todo = rows[i0: i0 + a.lines] if a.lines else rows[i0:]
    x, sr = decode(a.audio)
    segs = split(x, sr, len(todo))
    if segs is None:
        found = len([p for p in pauses(x, sr)]) + 1
        raise SystemExit(f"expected {len(todo)} lines but found about {found} pauses-separated parts; "
                         "check --first/--lines or re-record with clear 2-second pauses")
    spk = a.out / a.speaker
    (spk / "wavs").mkdir(parents=True, exist_ok=True)
    with open(spk / "metadata.csv", "a", encoding="utf-8") as meta:
        for r, (s, e) in zip(todo, segs):
            sf.write(spk / "wavs" / f"{r['id']}.wav", x[s:e], sr, subtype="PCM_24" if sr >= 44100 else "PCM_16")
            meta.write(f"{r['id']}|{r['text']}\n")
    print(f"wrote {len(todo)} clips to {spk}")


if __name__ == "__main__":
    main()
