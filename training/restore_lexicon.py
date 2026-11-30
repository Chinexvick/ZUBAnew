"""(Re)build the unambiguous-word lexicon for trained restorers and re-score them.

python training/restore_lexicon.py --corpus ../data/text --models ../models/restore-v1
"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from nuru.lang import clusters, fold_char  # noqa: E402
from nuru.models import restore  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", type=Path, required=True)
    ap.add_argument("--models", type=Path, required=True)
    ap.add_argument("--langs", default="")
    a = ap.parse_args()
    dirs = [d for d in sorted(a.models.iterdir()) if (d / "meta.json").exists()]
    for d in dirs:
        lang = d.name
        if a.langs and lang not in a.langs.split(","):
            continue
        data = restore.load_corpus(a.corpus, lang)
        (d / "lexicon.json").write_text(json.dumps(restore.build_lexicon(data["train"], lang), ensure_ascii=False),
                                        encoding="utf-8")
        r = restore.Restorer.load(d)
        refs = data["test"]
        typed = ["".join(fold_char(c, lang) for c in clusters(t)) for t in refs]
        m = json.loads((d / "metrics.json").read_text())
        m["nuru_restorer"] = restore.score(r.restore_batch(typed), refs, lang)
        (d / "metrics.json").write_text(json.dumps(m, indent=1))
        print(lang, m["nuru_restorer"])


if __name__ == "__main__":
    main()
