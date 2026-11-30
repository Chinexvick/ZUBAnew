"""Turn raw source rows into a clean, training-ready dataset.

Output folder layout:
    <out>/wavs/<id>.wav          24 kHz mono 16-bit, trimmed + loudness-normalised
    <out>/clips.jsonl            every clip that passed, with metrics and licence
    <out>/rejected.jsonl         every clip that failed, with the reason
"""
from __future__ import annotations

import json
import os
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from typing import Iterable

from . import audio as A
from . import config
from .qc import gate, rate_outliers
from .segment import split
from .text import normalise, verbalise_numbers


def _finish(base, x, sr, text, raw_text, cfg, numbers, out_wavs, uid):
    m = A.measure(x, sr, top_db=cfg["trim_top_db"])
    reason = gate(m, text, cfg, numbers)
    if reason:
        return {**base, "id": uid, "reason": reason, "text": text, "raw_text": raw_text, "metrics": m.dict()}, None
    y = A.clean(x, sr, cfg["target_sr"], cfg["trim_top_db"], cfg["pad_sec"], cfg["loudness_lufs"])
    path = os.path.join(out_wavs, f"{uid}.wav")
    A.write_wav(path, y, cfg["target_sr"])
    return None, {**base, "id": uid, "audio": os.path.abspath(path), "text": text, "raw_text": raw_text,
                  "duration_out": round(len(y) / cfg["target_sr"], 3), "metrics": m.dict()}


def _process(args):
    """Returns (rejected_list, kept_list) for one source row (long rows may become several clips)."""
    row, out_wavs, cfg, numbers = args
    base = {k: row[k] for k in ("speaker", "gender", "language", "source", "licence", "commercial")}
    try:
        x, sr = A.decode(row["audio"])
    except Exception as e:  # unreadable audio
        return [{**base, "id": row["id"], "reason": f"decode_error:{type(e).__name__}"}], []
    text = normalise(row["text"])
    if numbers not in ("drop", "keep"):
        text = verbalise_numbers(text, numbers)
    dur = len(x) / sr
    if dur > cfg.get("max_source_sec", 240):
        return [{**base, "id": row["id"], "reason": "too_long", "raw_text": row["text"]}], []
    if dur > cfg["max_sec"]:
        pieces = split(x, sr, text, max_sec=cfg["max_sec"], min_sec=cfg["min_sec"])
        if not pieces:
            return [{**base, "id": row["id"], "reason": "too_long_unsplittable", "raw_text": row["text"]}], []
    else:
        pieces = [(x, text)]
    bad, good = [], []
    for i, (xi, ti) in enumerate(pieces):
        uid = row["id"] if len(pieces) == 1 else f"{row['id']}_s{i:02d}"
        b, g = _finish(base, xi, sr, ti, row["text"], cfg, numbers, out_wavs, uid)
        (bad if b else good).append(b or g)
    return bad, good


def prepare(rows: Iterable[dict], out: str, workers: int = 2, limit: int | None = None) -> dict:
    cfg = config.qc()
    langs = config.languages()
    out_p = Path(out)
    (out_p / "wavs").mkdir(parents=True, exist_ok=True)
    kept, rejected, seen = [], [], set()

    def jobs():
        n = 0
        for r in rows:
            if r["id"] in seen:
                continue
            seen.add(r["id"])
            numbers = langs.get(r["language"], {}).get("numbers", "drop")
            yield (r, str(out_p / "wavs"), cfg, numbers)
            n += 1
            if limit and n >= limit:
                break

    with ProcessPoolExecutor(max_workers=workers) as ex:
        for bad, good in ex.map(_process, jobs(), chunksize=8):
            rejected.extend(bad)
            kept.extend(good)

    # second pass: speaking-rate outliers per speaker (misaligned text, cut audio)
    outliers = rate_outliers(kept, cfg["rate_z_max"])
    final = []
    for r in kept:
        if r["id"] in outliers:
            rejected.append({**{k: r[k] for k in r if k not in ("audio",)}, "reason": "speaking_rate_outlier"})
            try:
                os.remove(r["audio"])
            except OSError:
                pass
        else:
            final.append(r)

    with open(out_p / "clips.jsonl", "w", encoding="utf-8") as f:
        for r in final:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with open(out_p / "rejected.jsonl", "w", encoding="utf-8") as f:
        for r in rejected:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
    return {"kept": len(final), "rejected": len(rejected), "reasons": Counter(r["reason"] for r in rejected)}


def read_jsonl(path) -> list[dict]:
    with open(path, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]
