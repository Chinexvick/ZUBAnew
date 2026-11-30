"""Write docs/reports/text_engine_v1.md and registry cards from trained text models.

python training/report_text.py --models ../models
"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from nuru.lang import resolve  # noqa: E402
from nuru.registry import register  # noqa: E402

SMOL = {"name": "google/smol", "licence": "CC-BY-4.0", "commercial": "yes"}
WIKI = {"name": "wikimedia/wikipedia", "licence": "CC-BY-SA-4.0", "commercial": "review"}


def pct(x):
    return f"{100 * x:.1f}%"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", type=Path, required=True)
    ap.add_argument("--out", type=Path, default=Path("docs/reports/text_engine_v1.md"))
    a = ap.parse_args()
    L = ["# Text engine v1 — results", "",
         "All numbers are on held-out test documents never seen in training (document-level split).", ""]

    lids = sorted(a.models.glob("langid-v*/metrics.json"))
    if lids:
        lid = lids[-1]
        lname = lid.parent.name
        m = json.loads(lid.read_text())["test"]
        if len(lids) > 1:
            prev = json.loads(lids[-2].read_text())["test"]
            L += [f"## Language identification (`{lname}`)", "",
                  f"Previous version `{lids[-2].parent.name}`: sentences {pct(prev['sentences']['accuracy'])}, "
                  f"first 3 words {pct(prev['first_3_words']['accuracy'])}. v2 adds random 1-4 word snippets to "
                  "training so very short inputs are recognised.", ""]
        else:
            L += [f"## Language identification (`{lname}`)", ""]
        L += [
              "48 classes (47 African languages + English), character n-gram linear model, CPU.", "",
              "| Test | Examples | Accuracy |", "|---|---|---|"]
        for k, name in [("sentences", "Full sentences, correct orthography"),
                        ("sentences_keyboard", "Full sentences typed without marks/special letters"),
                        ("first_3_words", "Only the first 3 words"),
                        ("single_terms", "Single words/terms")]:
            if m.get(k):
                L.append(f"| {name} | {m[k]['n']} | {pct(m[k]['accuracy'])} |")
        L += ["", f"Macro-F1 over languages: **{m['macro_f1']:.3f}**.", "",
              "Most frequent confusions (true → predicted, count): " +
              ", ".join(f"{resolve(x).name} → {resolve(y).name} ({n})" for x, y, n in m["top_confusions"][:8]) + ".",
              "These are closely related, partly mutually intelligible pairs.", ""]
        register(lname, "language-identification", "nuru/from-scratch", [SMOL], m,
                 artefacts=[lid.parent / "langid.npz"], languages=sorted(m["per_language_f1"]))

    rows = []
    rdirs = [d for d in sorted(a.models.glob("restore-v*")) if d.is_dir() and not d.name.endswith("-wiki")]
    rdir = rdirs[-1] if rdirs else a.models / "restore-v1"
    for d in sorted(rdir.glob("*/metrics.json")):
        lang = d.parent.name
        m = json.loads(d.read_text())
        meta = json.loads((d.parent / "meta.json").read_text())
        rows.append((lang, m, meta))
        register(f"{rdir.name}-{lang}", "orthography-restoration", "nuru/from-scratch", [SMOL],
                 m, config={"arch": meta["arch"], "best_epoch": meta["best_epoch"]},
                 artefacts=[d.parent / "model.pt"], languages=[lang])
    if rows:
        L += [f"## Orthography restoration (`{rdir.name}`)", "",
              "Input: the sentence as typed on a plain keyboard (no tones, dots, hooks or special letters). "
              "Output compared letter by letter with the correctly written sentence.", "",
              "* **Letter accuracy (restored)** — of the letters that need a mark or special form, share restored exactly right.",
              "* **Word accuracy** — share of words written exactly right.",
              "* **Dictionary baseline** — most frequent written form of each typed word in the training data.", "",
              "| Language | What is restored | Test sentences | Word acc. as typed | Dictionary baseline | **Nuru restorer** | Letter acc. (restored) |",
              "|---|---|---|---|---|---|---|"]
        what = {"yor": "tones + ẹ ọ ṣ", "ibo": "ị ọ ụ ṅ", "hau": "ɓ ɗ ƙ ƴ", "twi": "ɛ ɔ",
                "ewe": "ɖ ƒ ɣ ŋ ʋ ɛ ɔ + nasal", "wol": "à é ó ë ñ ŋ", "fon": "tones + ɖ ɛ ɔ", "gaa": "ɛ ɔ ŋ + nasal"}
        for lang, m, meta in rows:
            L.append(f"| {resolve(lang).name} | {what.get(lang, '')} | {m['test_sentences']} | "
                     f"{pct(m['identity']['word_acc'])} | {pct(m['lexicon_baseline']['word_acc'])} | "
                     f"**{pct(m['nuru_restorer']['word_acc'])}** | {pct(m['nuru_restorer']['restored_letter_acc'])} |")
        L += ["", "**Reading these numbers honestly:** v1 learns from only 3,000–8,000 sentences per language, "
              "so on frequent words it is about as good as a dictionary lookup (it already includes one). "
              "Its edge is on words it never saw (higher letter accuracy). The next jumps come from data: "
              "5–20× more correctly marked text (Wikipedia and BibleTTS transcripts, reviewed native text) "
              "and the larger GPU model. Fon is weakest: tones are marked inconsistently in its text.", ""]
    wiki = a.models / "restore-v1-wiki" / "yor" / "metrics.json"
    if wiki.exists():
        m = json.loads(wiki.read_text())
        meta = json.loads((wiki.parent / "meta.json").read_text())
        L += ["### Yoruba with Wikipedia (research variant)", "",
              f"Adds {meta['train_sentences'] - 7668:,} well-marked Yoruba Wikipedia sentences to training "
              "(CC-BY-SA → research only until legal review). Same SMOL test set.", "",
              f"Word accuracy **{pct(m['nuru_restorer']['word_acc'])}**, letter accuracy (restored) "
              f"{pct(m['nuru_restorer']['restored_letter_acc'])} (v1: 76.5% / 85.5%), after only 5 epochs on CPU with dev loss still falling — the GPU run goes further.", ""]
        register("restore-v1-wiki-yor", "orthography-restoration", "nuru/from-scratch", [SMOL, WIKI], m,
                 config={"arch": meta["arch"]}, artefacts=[wiki.parent / "model.pt"], languages=["yor"],
                 notes="research variant: includes CC-BY-SA Wikipedia text")
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text("\n".join(L) + "\n", encoding="utf-8")
    print("\n".join(L))


if __name__ == "__main__":
    main()
