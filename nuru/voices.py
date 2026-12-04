"""Pick the speaker for each Nuru voice and write the Qwen3-TTS training files."""
from __future__ import annotations

import json
import random
from collections import defaultdict
from pathlib import Path

import numpy as np

from . import config


def speaker_table(clips: list[dict]) -> list[dict]:
    by = defaultdict(list)
    for c in clips:
        by[(c["language"], c["speaker"])].append(c)
    rows = []
    for (lang, spk), cs in by.items():
        dur = sum(c["duration_out"] for c in cs)
        snr = np.median([c["metrics"]["snr_db"] for c in cs])
        f0 = [c["metrics"]["f0_median"] for c in cs if c["metrics"]["f0_median"] > 0]
        rows.append({
            "language": lang, "speaker": spk, "clips": len(cs), "minutes": round(dur / 60, 1),
            "median_snr_db": round(float(snr), 1),
            "f0_hz": round(float(np.median(f0)), 1) if f0 else 0.0,
            # pitch spread across clips: a big spread can mean mixed speakers under one id
            "f0_spread": round(float(np.std(f0) / (np.median(f0) + 1e-6)), 3) if len(f0) > 5 else 0.0,
            "gender": max(set(c["gender"] for c in cs), key=[c["gender"] for c in cs].count),
            "source": cs[0]["source"], "licence": cs[0]["licence"], "commercial": cs[0]["commercial"],
        })
    return sorted(rows, key=lambda r: (r["language"], -r["minutes"]))


def pick_speaker(table: list[dict], language: str, source: str | None = None) -> dict | None:
    cands = [r for r in table if r["language"] == language and (source is None or r["source"] == source)]
    if not cands:
        return None
    # most clean minutes, then cleanest audio, penalise inconsistent pitch
    return max(cands, key=lambda r: (r["minutes"] * (1 - min(r["f0_spread"], 0.5)), r["median_snr_db"]))


def pick_reference(clips: list[dict]) -> dict:
    cfg = config.qc()["ref_clip"]
    pool = [c for c in clips if cfg["min_sec"] <= c["duration_out"] <= cfg["max_sec"]] or clips
    f0s = [c["metrics"]["f0_median"] for c in pool if c["metrics"]["f0_median"] > 0]
    mid = float(np.median(f0s)) if f0s else 0.0
    # cleanest clip whose pitch is typical of the speaker
    return max(pool, key=lambda c: c["metrics"]["snr_db"] - 0.2 * abs(c["metrics"]["f0_median"] - mid))


def write_voice(clips: list[dict], speaker: str, voice_name: str, out_dir: str, seed: int = 7) -> dict:
    cfg = config.qc()
    mine = [c for c in clips if c["speaker"] == speaker]
    ref = pick_reference(mine)
    rng = random.Random(seed)
    rng.shuffle(mine)
    n_val = max(5, int(len(mine) * cfg["val_fraction"])) if len(mine) > 50 else max(1, len(mine) // 10)
    val, train = mine[:n_val], mine[n_val:]
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    for name, part in (("train_raw.jsonl", train), ("val_raw.jsonl", val)):
        with open(out / name, "w", encoding="utf-8") as f:
            for c in part:
                f.write(json.dumps({"audio": c["audio"], "text": c["text"], "ref_audio": ref["audio"],
                                    "language": c["language"], "id": c["id"]}, ensure_ascii=False) + "\n")
    minutes = sum(c["duration_out"] for c in mine) / 60
    info = {
        "voice": voice_name, "speaker": speaker, "language": mine[0]["language"],
        "source": mine[0]["source"], "licence": mine[0]["licence"], "commercial": mine[0]["commercial"],
        "train_clips": len(train), "val_clips": len(val), "minutes": round(minutes, 1),
        "ref_audio": ref["audio"], "ref_text": ref["text"],
        "warning": None if minutes >= cfg["min_voice_minutes"] else
        f"only {minutes:.0f} min of clean audio; aim for {cfg['min_voice_minutes']}+ before a production run",
    }
    (out / "voice.json").write_text(json.dumps(info, indent=2, ensure_ascii=False), encoding="utf-8")
    return info


def write_language_set(clips: list[dict], language: str, out_dir: str, min_minutes: float = 3.0,
                       max_minutes: float = 90.0, commercial: tuple | None = None, seed: int = 7) -> dict:
    """Multi-speaker set for *language adaptation*: every native speaker with >= min_minutes of
    clean audio, capped at max_minutes each so no single narrator dominates. Each row's
    reference is a clip of the same speaker, so the model learns the language's sounds and
    tones from all of them while the speaker identity comes from the reference.
    Train with: training/train_voice.py --multi-speaker --voice-dir <out_dir> ..."""
    from .policy import classes
    commercial = commercial or classes()
    rng = random.Random(seed)
    by_spk: dict[str, list[dict]] = {}
    for c in clips:
        if c["language"] == language and c.get("commercial") in commercial:
            by_spk.setdefault(c["speaker"], []).append(c)
    train, val, speakers = [], [], []
    for spk, mine in sorted(by_spk.items()):
        mins = sum(c["duration_out"] for c in mine) / 60
        if mins < min_minutes:
            continue
        ref = pick_reference(mine)
        rng.shuffle(mine)
        kept, total = [], 0.0
        for c in mine:
            if total / 60 >= max_minutes:
                break
            kept.append(c)
            total += c["duration_out"]
        n_val = max(1, len(kept) // 50)
        for i, c in enumerate(kept):
            row = {"audio": c["audio"], "text": c["text"], "ref_audio": ref["audio"],
                   "language": c["language"], "id": c["id"], "speaker": spk}
            (val if i < n_val else train).append(row)
        speakers.append({"speaker": spk, "minutes": round(total / 60, 1), "gender": mine[0].get("gender", ""),
                         "source": mine[0]["source"], "commercial": mine[0]["commercial"]})
    rng.shuffle(train)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    for name, part in (("train_raw.jsonl", train), ("val_raw.jsonl", val)):
        with open(out / name, "w", encoding="utf-8") as f:
            for r in part:
                f.write(json.dumps(r, ensure_ascii=False) + "\n")
    info = {"language": language, "speakers": len(speakers), "train_clips": len(train), "val_clips": len(val),
            "minutes": round(sum(s["minutes"] for s in speakers), 1),
            "commercial": max((s["commercial"] for s in speakers), key=lambda c: {"yes": 0, "review": 1, "no": 2}.get(c, 1),
                              default="yes"),
            "per_speaker": speakers}
    (out / "language_set.json").write_text(json.dumps(info, indent=2, ensure_ascii=False), encoding="utf-8")
    return info
