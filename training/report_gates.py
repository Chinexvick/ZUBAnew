"""Run the engine's gate checks for trained text models and send the results to Nuru Admin.

    python training/report_gates.py --corpus ../data/text --models ../models

Gate 1 (data integrity) and gate 3 (independent comparison) are computed here from real data;
gate 5 is reported by the release step after signing. Gates 2 and 4 are decided by people in the
dashboard (native review, safety checks).
"""
from __future__ import annotations

import argparse
import collections
import hashlib
import json
import sys
import unicodedata
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from nuru.platform import control  # noqa: E402
from nuru.platform.gates import gate1_data, gate3_comparison  # noqa: E402

SYSTEMS = {"identity": "identity", "lexicon_baseline": "lexicon_baseline", "nuru_restorer": "nuru_restorer"}


def _hash(t: str) -> str:
    return hashlib.sha256(unicodedata.normalize("NFC", t).strip().lower().encode()).hexdigest()


def _records(corpus: Path, lang: str) -> tuple[list[dict], list[dict]]:
    rows = [json.loads(l) for l in open(corpus / f"{lang}.jsonl", encoding="utf-8")]
    rec = lambda r: {"id": r["id"], "content_hash": _hash(r["text"]), "source": r.get("source"),  # noqa: E731
                     "licence": r.get("licence"), "commercial": r.get("commercial")}
    return [rec(r) for r in rows if r.get("split") == "train"], [rec(r) for r in rows if r.get("split") == "test"]


def _error_examples(lang: str, corpus: Path, n: int = 400) -> list[str]:
    """Most frequent word-level mistakes of the live restorer on held-out sentences."""
    from nuru import engine as te
    from nuru.lang.orthography import fold
    rows = [json.loads(l)["text"] for l in open(corpus / f"{lang}.jsonl", encoding="utf-8") if '"split": "test"' in l][:n]
    errs: collections.Counter = collections.Counter()
    for ref in rows:
        got = te.restore(fold(ref, lang).lower(), lang) or ""
        rw, gw = unicodedata.normalize("NFC", ref.lower()).split(), unicodedata.normalize("NFC", got).split()
        if len(rw) != len(gw):
            continue
        for a, b in zip(rw, gw):
            a, b = a.strip(".,;:!?\"'"), b.strip(".,;:!?\"'")
            if a != b:
                errs[(a, b)] += 1
    return [f"expected '{a}' got '{b}' ×{c}" for (a, b), c in errs.most_common(8)]


def report_restorers(corpus: Path, models: Path, dry: bool) -> list[tuple[str, list]]:
    out = []
    for d in sorted(p for p in models.glob("restore-v*") if p.is_dir()):
        for lang_dir in sorted(p for p in d.iterdir() if (p / "metrics.json").exists()):
            lang = lang_dir.name
            name = f"{d.name}/{lang}"
            m = json.loads((lang_dir / "metrics.json").read_text())
            train, test = _records(corpus, lang)
            if d.name.endswith("-wiki"):
                train += [{"id": f"wiki:{lang}:{i}", "content_hash": None, "source": "wikimedia/wikipedia",
                           "licence": "CC-BY-SA-4.0", "commercial": "review"} for i in range(m.get("wiki_sentences", 1))]
            g1 = gate1_data(train, test, speaker_disjoint=False)
            systems = {k: m[k]["word_acc"] for k in SYSTEMS if k in m and "word_acc" in m[k]}
            report = {lang: {"systems": systems, "candidate": "nuru_restorer", "error_analysis": None,
                             "test_set": f"{lang}.jsonl split=test ({m.get('test_sentences', '?')} sentences)"}}
            max_gap = float(control.setting("release.max_gap_to_best", 0.01) or 0.01) if not dry else 0.01
            g3 = gate3_comparison(report, [lang], "word accuracy", True, max_gap)
            g3.evidence["systems"] = systems
            try:
                g3.evidence["error_examples"] = _error_examples(lang, corpus)
            except Exception as e:  # no model files for this language here
                g3.evidence["error_examples"] = [f"unavailable: {type(e).__name__}"]
            out.append((name, [g1, g3]))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", type=Path, default=Path(__file__).resolve().parents[2] / "data" / "text")
    ap.add_argument("--models", type=Path, default=Path(__file__).resolve().parents[2] / "models")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    for name, results in report_restorers(a.corpus, a.models, a.dry_run):
        line = " | ".join(f"g{r.gate}:{'pass' if r.passed else 'FAIL ' + '; '.join(r.reasons)[:120]}" for r in results)
        print(f"{name:24s} {line}")
        if not a.dry_run:
            control.report_gates(name, results)


if __name__ == "__main__":
    main()
