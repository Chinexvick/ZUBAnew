"""Build supervised fine-tuning data for the Nuru brain from the text factory.

python recipes/llm/build_sft.py --corpus data/text --out runs/sft-v1 --langs yor,ibo,hau,swa,twi,ewe,pcm,zul

Tasks (licence classes per NURU_DATA_POLICY, default open; document-disjoint train/test):
  translate  en -> xx and xx -> en (SMOL sentences)
  vocabulary "How do you say <term> in <language>?" (GATITOS)
  restore    keyboard text -> correct orthography (tonal languages)
  identify   "Which language is this?"
Output: train.jsonl / test.jsonl with {"messages": [...], "task", "lang"}.
This is the *skills* layer; conversational teaching/guide dialogues written with native
speakers are added on top (docs/ROADMAP.md, Phase D).
"""
import argparse
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from nuru.lang import clusters, fold_char, resolve  # noqa: E402
from nuru.policy import allowed  # noqa: E402

SYSTEM = ("You are Nuru, Zualingo's guide to African languages and cultures. You write every "
          "language in its correct orthography, with tone marks and special letters where the "
          "language uses them, and you never invent words you are unsure of.")

T_EN_XX = ["Translate into {L}: {t}", "How would you say this in {L}? \"{t}\"", "Put this in {L}, please: {t}",
           "{t}\n\nTranslate the sentence above into {L}."]
T_XX_EN = ["Translate into English: {t}", "What does this {L} sentence mean? \"{t}\"",
           "Give me the English for: {t}"]
T_TERM = ["How do you say \"{t}\" in {L}?", "What is the {L} word for \"{t}\"?"]
T_RESTORE = ["Add the correct tone marks and letters to this {L} text: {t}",
             "Rewrite this {L} text in correct spelling with all marks: {t}"]
T_ID = ["Which language is this? \"{t}\"", "What language is this written in: {t}"]
TONAL_RESTORE = {"yor", "ibo", "hau", "twi", "ewe", "wol", "fon", "gaa"}


def keyboard(text, lang):
    return "".join(fold_char(c, lang) for c in clusters(text))


def chat(user, assistant):
    return [{"role": "system", "content": SYSTEM}, {"role": "user", "content": user},
            {"role": "assistant", "content": assistant}]


def build(corpus: Path, langs, split, rng):
    out = []
    for code in langs:
        lg = resolve(code)
        p = corpus / f"{lg.code}.jsonl"
        if not p.exists():
            continue
        for line in p.open(encoding="utf-8"):
            r = json.loads(line)
            if r["split"] != split or not allowed(r["commercial"]):
                continue
            L, t, en = lg.name, r["text"], r.get("en")
            if r.get("kind") == "term" and en:
                out.append({"task": "vocabulary", "lang": lg.code,
                            "messages": chat(rng.choice(T_TERM).format(t=en, L=L), t)})
                continue
            if en:
                out.append({"task": "translate_en_xx", "lang": lg.code,
                            "messages": chat(rng.choice(T_EN_XX).format(t=en, L=L), t)})
                out.append({"task": "translate_xx_en", "lang": lg.code,
                            "messages": chat(rng.choice(T_XX_EN).format(t=t, L=L), en)})
            kb = keyboard(t, lg.code)
            if lg.code in TONAL_RESTORE and kb != t and rng.random() < 0.5:
                out.append({"task": "restore", "lang": lg.code,
                            "messages": chat(rng.choice(T_RESTORE).format(t=kb, L=L), t)})
            if rng.random() < 0.15:
                out.append({"task": "identify", "lang": lg.code,
                            "messages": chat(rng.choice(T_ID).format(t=t), f"This is {L}.")})
    rng.shuffle(out)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--langs", required=True)
    a = ap.parse_args()
    rng = random.Random(13)
    a.out.mkdir(parents=True, exist_ok=True)
    for split in ("train", "test"):
        rows = build(a.corpus, a.langs.split(","), split, rng)
        with open(a.out / f"{split}.jsonl", "w", encoding="utf-8") as f:
            for r in rows:
                f.write(json.dumps(r, ensure_ascii=False) + "\n")
        tasks = {}
        for r in rows:
            tasks[r["task"]] = tasks.get(r["task"], 0) + 1
        print(split, len(rows), tasks)


if __name__ == "__main__":
    main()
