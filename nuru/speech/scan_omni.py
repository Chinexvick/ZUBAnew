"""Exact hours and speaker counts for African languages in the Omnilingual ASR corpus.

Reads only the `duration` and `speaker_id` columns of each parquet file (HTTP range
requests), never the audio. Resumable: results are appended to --out as JSON lines.

python -m nuru.speech.scan_omni --out ../data/speech/omni_scan.jsonl
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

from .catalogue import africa_iso

REPO = "datasets/facebook/omnilingual-asr-corpus/data"


def main(argv=None):
    import pyarrow.parquet as pq
    from huggingface_hub import HfFileSystem
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args(argv)
    a.out.parent.mkdir(parents=True, exist_ok=True)
    done = set()
    if a.out.exists():
        done = {json.loads(l)["file"] for l in a.out.open()}
    fs = HfFileSystem()
    africa = africa_iso()
    langs = [p.rsplit("/", 1)[1] for p in fs.ls(REPO, detail=False)]
    with a.out.open("a") as f:
        for lang in sorted(langs):
            if lang.split("_")[0] not in africa:
                continue
            for p in fs.ls(f"{REPO}/{lang}", detail=False):
                if p in done or not p.endswith(".parquet"):
                    continue
                try:
                    pf = pq.ParquetFile(fs.open(p, block_size=2 ** 20))
                    tb = pf.read(columns=["duration", "speaker_id"])
                    d = tb.column("duration").to_pylist()
                    spk = sorted(set(map(str, tb.column("speaker_id").to_pylist())))
                except Exception as e:  # keep going; rerun to retry
                    print("skip", p, e, flush=True)
                    continue
                split = p.rsplit("/", 1)[1].split("-")[0]
                f.write(json.dumps({"file": p, "lang": lang, "split": split, "rows": len(d),
                                    "hours": round(sum(d) / 3600, 4), "speakers": spk}) + "\n")
                f.flush()
                print(lang, split, round(sum(d) / 3600, 2), len(spk), flush=True)


if __name__ == "__main__":
    main()
