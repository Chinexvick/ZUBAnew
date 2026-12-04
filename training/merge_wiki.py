"""Add well-marked Wikipedia sentences (train split only) to a language's SMOL corpus, so the
test set stays the same and results stay comparable.

python training/merge_wiki.py --lang yor --text data/text --wiki data/text_wiki --out data/text_yor_wiki
"""
import argparse
import json
from pathlib import Path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lang", required=True)
    ap.add_argument("--text", type=Path, required=True)
    ap.add_argument("--wiki", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--min-marks", type=float, default=0.5)
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    n = k = 0
    with open(a.out / f"{a.lang}.jsonl", "w", encoding="utf-8") as out:
        for line in open(a.text / f"{a.lang}.jsonl", encoding="utf-8"):
            out.write(line)
            n += 1
        for line in open(a.wiki / f"{a.lang}.jsonl", encoding="utf-8"):
            r = json.loads(line)
            if r.get("marks", 0) >= a.min_marks and len(r["text"].split()) >= 4:
                r["split"] = "train"
                out.write(json.dumps(r, ensure_ascii=False) + "\n")
                k += 1
    print(f"{a.lang}: {n} corpus + {k} Wikipedia sentences -> {a.out}")


if __name__ == "__main__":
    main()
