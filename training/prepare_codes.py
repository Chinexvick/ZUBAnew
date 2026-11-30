# Adapted from QwenLM/Qwen3-TTS finetuning/prepare_data.py (Apache-2.0).
"""Encode training audio into Qwen3-TTS 12 Hz codec tokens.

    python training/prepare_codes.py --voice-dir data/build/voices/twi-kumasi-warm --device cuda:0

Writes train_with_codes.jsonl and val_with_codes.jsonl next to the raw files.
Resumable: lines already encoded (same id) are skipped.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import torch
from qwen_tts import Qwen3TTSTokenizer

BATCH = 16


def encode_file(tok, src: Path, dst: Path, max_sec: float) -> int:
    done = set()
    if dst.exists():
        done = {json.loads(l)["id"] for l in dst.read_text(encoding="utf-8").splitlines() if l.strip()}
    rows = [json.loads(l) for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    rows = [r for r in rows if r["id"] not in done]
    n = 0
    with open(dst, "a", encoding="utf-8") as f:
        for i in range(0, len(rows), BATCH):
            batch = rows[i: i + BATCH]
            with torch.inference_mode():
                res = tok.encode([r["audio"] for r in batch])
            for r, codes in zip(batch, res.audio_codes):
                codes = codes.cpu()
                if codes.shape[0] / 12.5 > max_sec:  # 12.5 codec frames per second
                    continue
                r["audio_codes"] = codes.tolist()
                f.write(json.dumps(r, ensure_ascii=False) + "\n")
                n += 1
            print(f"{dst.name}: {min(i + BATCH, len(rows))}/{len(rows)}", flush=True)
    return n


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--voice-dir", required=True)
    p.add_argument("--tokenizer", default="Qwen/Qwen3-TTS-Tokenizer-12Hz")
    p.add_argument("--device", default="cuda:0" if torch.cuda.is_available() else "cpu")
    p.add_argument("--max-sec", type=float, default=30.0)
    p.add_argument("--limit", type=int, default=None, help="encode only N lines per split (smoke test)")
    a = p.parse_args()
    tok = Qwen3TTSTokenizer.from_pretrained(a.tokenizer, device_map=a.device)
    d = Path(a.voice_dir)
    for split in ("train", "val"):
        src = d / f"{split}_raw.jsonl"
        if a.limit:
            lines = src.read_text(encoding="utf-8").splitlines()[: a.limit]
            src = d / f"{split}_raw.smoke.jsonl"
            src.write_text("\n".join(lines) + "\n", encoding="utf-8")
        n = encode_file(tok, src, d / f"{split}_with_codes.jsonl", a.max_sec)
        print(f"{split}: encoded {n}")


if __name__ == "__main__":
    main()
