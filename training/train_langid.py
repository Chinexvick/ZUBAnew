"""Train and score the language identifier.

python training/train_langid.py --corpus ../data/text --out ../models/langid-v1
"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from nuru.models import langid  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--epochs", type=int, default=8)
    ap.add_argument("--alpha", type=float, default=2e-6)
    ap.add_argument("--snippets", type=int, default=0)
    a = ap.parse_args()
    ex = langid.load_examples(a.corpus)
    model = langid.train(ex, epochs=a.epochs, alpha=a.alpha, snippets=a.snippets)
    print("temperature", model.calibrate(ex, "dev"))
    dev = langid.evaluate(model, ex, "dev")
    test = langid.evaluate(model, ex, "test")
    model.save(a.out)
    (a.out / "metrics.json").write_text(json.dumps({"dev": dev, "test": test}, indent=1))
    for k in ("sentences", "sentences_keyboard", "first_3_words", "single_terms"):
        print(k, "dev", dev.get(k), "test", test.get(k))
    print("macro_f1 test", test["macro_f1"])
    print("confusions", test["top_confusions"][:10])


if __name__ == "__main__":
    main()
