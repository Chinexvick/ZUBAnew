"""Recording scripts for native voice talent: maximum sound and tone coverage per sentence.

python -m nuru.speech.scripts --corpus ../data/text --lang yor --n 1500 --out ../data/scripts

Greedy selection over the language's corpus: each next sentence is the one that adds
the most *new* units, where units are letter clusters (with their tone marks), cluster
bigrams and trigrams, word-initial/final clusters and punctuation-driven intonation
(questions, exclamations). Long-tail units are weighted up so rare sounds get recorded.
The output also includes conversational and app sections the talent should record
(see docs/RECORDING_KIT.md), and an English gloss when the corpus has one so a
non-speaker producer can follow the session.
"""
from __future__ import annotations

import argparse
import csv
import heapq
import json
import math
from collections import Counter
from pathlib import Path

from ..lang import clusters, resolve
from ..policy import allowed
from ..text import has_digits, normalise


def units(text: str) -> set[str]:
    cl = ["#"] + [c.lower() for c in clusters(text) if not c.isspace()] + ["#"]
    out = set(cl[1:-1])
    out.update(a + b for a, b in zip(cl, cl[1:]))
    out.update(a + b + c for a, b, c in zip(cl, cl[1:], cl[2:]))
    for w in text.split():
        wc = clusters(w.lower())
        if wc:
            out.add("^" + wc[0])
            out.add(wc[-1] + "$")
    t = text.strip()
    if t.endswith("?"):
        out.add("<question>")
    if t.endswith("!"):
        out.add("<exclaim>")
    if "," in t:
        out.add("<pause>")
    return out


_EN_WORD = __import__("re").compile(r"[A-Za-z][A-Za-z'-]{3,}")


def readable(text: str, en: str) -> bool:
    """A sentence a native talent can read naturally: no brackets/quotes, no English words
    carried over from the source sentence (names, jargon), few hyphen chains."""
    if any(ch in text for ch in '()[]"/*'):
        return False
    if text.count("-") > 2:
        return False
    if en:
        en_words = {w.lower() for w in _EN_WORD.findall(en)}
        if any(w.lower() in en_words for w in _EN_WORD.findall(text)):
            return False
    return True


def candidates(corpus: Path, lang: str, min_words: int = 4, max_words: int = 22) -> list[dict]:
    lg = resolve(lang)
    seen, out = set(), []
    for line in open(Path(corpus) / f"{lg.code}.jsonl", encoding="utf-8"):
        r = json.loads(line)
        if r.get("kind") != "sentence" or not allowed(r.get("commercial")):
            continue
        t = normalise(r["text"])
        n = len(t.split())
        if not (min_words <= n <= max_words) or has_digits(t) or t in seen or not readable(t, r.get("en", "")):
            continue
        seen.add(t)
        out.append({"text": t, "en": r.get("en", ""), "source": r["source"], "id": r["id"]})
    return out


def select(cands: list[dict], n: int) -> list[dict]:
    """Lazy greedy weighted set cover: weight(unit) = 1 / log(2 + corpus frequency)."""
    freq = Counter()
    us = []
    for c in cands:
        u = units(c["text"])
        us.append(u)
        freq.update(u)
    w = {u: 1.0 / math.log(2 + f) for u, f in freq.items()}
    covered: set[str] = set()

    def gain(i):
        new = us[i] - covered
        # normalise by length so the script is not just the longest sentences
        return sum(w[u] for u in new) / math.sqrt(len(cands[i]["text"].split()))

    heap = [(-gain(i), i) for i in range(len(cands))]
    heapq.heapify(heap)
    chosen = []
    while heap and len(chosen) < n:
        g, i = heapq.heappop(heap)
        fresh = gain(i)
        if heap and fresh < -heap[0][0] - 1e-12:
            heapq.heappush(heap, (-fresh, i))
            continue
        chosen.append(i)
        covered |= us[i]
    total = set(freq)
    return [dict(cands[i], order=k + 1) for k, i in enumerate(chosen)], len(covered) / max(1, len(total))


CONVERSATION_PROMPTS = [
    "Greet a friend you have not seen for a long time, and ask about their family.",
    "Welcome a visitor to your town and tell them what to eat first.",
    "Explain to a child how to greet an elder properly.",
    "Tell a short folktale you heard growing up.",
    "Share a proverb and explain when people use it.",
    "Describe your favourite market: the noise, the smells, how people bargain.",
    "Give directions from the bus park to the main market.",
    "React to good news: someone just passed their exam.",
    "React to bad news gently: the trip is cancelled because of rain.",
    "Encourage a learner who keeps making mistakes in your language.",
    "Explain how a traditional dish is cooked, step by step.",
    "Describe a festival or ceremony from your community.",
    "Talk about the weather today and what people are wearing.",
    "Count from one to twenty, then say your phone number the way you normally would.",
    "Say today's date, the time, and the price of three things at the market.",
]

APP_LINES = [
    "Welcome back! Ready for today's lesson?", "Well done! That was perfect.",
    "Almost there. Listen again and repeat after me.", "Let's learn how to greet people in the morning.",
    "Tap the word that means 'water'.", "You've finished the lesson. See you tomorrow!",
    "Where would you like to travel today?", "This is how you ask for the price.",
    "Say it slowly with me.", "Great job, you're improving every day!",
]


def write(lang: str, chosen: list[dict], coverage: float, out: Path) -> Path:
    lg = resolve(lang)
    out.mkdir(parents=True, exist_ok=True)
    p = out / f"{lg.code}_script.csv"
    with open(p, "w", encoding="utf-8", newline="") as f:
        wr = csv.writer(f)
        wr.writerow(["id", "section", "text", "english_gloss", "source_id"])
        for c in chosen:
            wr.writerow([f"{lg.code}_r{c['order']:04d}", "read_balanced", c["text"], c["en"], c["id"]])
        for i, q in enumerate(CONVERSATION_PROMPTS, 1):
            wr.writerow([f"{lg.code}_c{i:03d}", "conversation_free_speech",
                         f"[speak freely for 1-2 minutes in {lg.name}] {q}", q, ""])
        for i, q in enumerate(APP_LINES, 1):
            wr.writerow([f"{lg.code}_a{i:03d}", "app_line_translate_then_read",
                         f"[translate naturally into {lg.name}, write it with all marks, then read]", q, ""])
    (out / f"{lg.code}_script.json").write_text(json.dumps(
        {"language": lg.code, "name": lg.name, "read_sentences": len(chosen),
         "unit_coverage": round(coverage, 4)}, indent=1), encoding="utf-8")
    return p


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", type=Path, required=True)
    ap.add_argument("--lang", required=True)
    ap.add_argument("--n", type=int, default=1500)
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args(argv)
    cands = candidates(a.corpus, a.lang)
    chosen, cov = select(cands, a.n)
    p = write(a.lang, chosen, cov, a.out)
    print(f"{resolve(a.lang).name}: {len(chosen)} of {len(cands)} sentences cover {cov:.1%} of sound units -> {p}")


if __name__ == "__main__":
    main()
