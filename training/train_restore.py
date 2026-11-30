"""Train and score orthography restorers.

python training/train_restore.py --corpus ../data/text --out ../models/restore-v1 --langs yor,ibo,hau
"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from nuru.models import restore  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--langs", default=",".join(restore.supported()))
    ap.add_argument("--epochs", type=int, default=20)
    ap.add_argument("--hidden", type=int, default=256)
    ap.add_argument("--layers", type=int, default=3)
    ap.add_argument("--max-minutes", type=float, default=45)
    ap.add_argument("--kind", default="conv", choices=["conv", "lstm"])
    a = ap.parse_args()
    arch = {"emb": 128, "hidden": a.hidden, "layers": a.layers, "dropout": 0.2, "kind": a.kind}
    summary = {}
    for lang in a.langs.split(","):
        summary[lang] = restore.train(lang, a.corpus, a.out / lang, epochs=a.epochs, arch=arch,
                                      max_minutes=a.max_minutes, log=lambda m: print(m, flush=True))
    (a.out / "summary.json").write_text(json.dumps(summary, indent=1))


if __name__ == "__main__":
    main()
