"""Export Nuru speech data as a plain ASR manifest (TSV: audio, duration, language, text)
for fine-tuning Omnilingual ASR with Meta's official training recipe
(github.com/facebookresearch/omnilingual-asr — follow its fine-tuning docs for the
exact data format it expects; adapt this exporter's columns to match).

python recipes/asr/export_manifest.py --clips data/*/clips.jsonl --out runs/asr-data
Only commercial 'yes' clips are exported unless --allow-review is given.
"""
import argparse
import glob
import json
from pathlib import Path

from nuru.corpus.schema import split_of


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--clips", nargs="+", required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--allow-review", action="store_true")
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    files = {s: open(a.out / f"{s}.tsv", "w", encoding="utf-8") for s in ("train", "dev", "test")}
    for f in files.values():
        f.write("audio\tduration\tlanguage\ttext\n")
    n = 0
    for pattern in a.clips:
        for path in glob.glob(pattern):
            for line in open(path, encoding="utf-8"):
                r = json.loads(line)
                ok = r.get("commercial") == "yes" or (a.allow_review and r.get("commercial") == "review")
                if not ok:
                    continue
                split = split_of(r.get("speaker", "") + ":" + r["id"])
                files[split].write(f"{r['audio']}\t{r.get('duration_out', 0):.3f}\t{r['language']}\t{r['text']}\n")
                n += 1
    for f in files.values():
        f.close()
    print(f"exported {n} clips to {a.out}")


if __name__ == "__main__":
    main()
