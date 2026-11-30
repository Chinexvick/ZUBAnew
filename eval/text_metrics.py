"""Text metrics shared by every engine: CER/WER (mark-sensitive and keyboard-insensitive) and chrF."""
from __future__ import annotations

from collections import Counter

from nuru.lang import fold


def _edit(a, b) -> int:
    prev = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        cur = [i]
        for j, y in enumerate(b, 1):
            cur.append(min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (x != y)))
        prev = cur
    return prev[-1]


def cer(hyps, refs, lang=None, insensitive=False) -> float:
    e = n = 0
    for h, r in zip(hyps, refs):
        if insensitive:
            h, r = fold(h, lang).lower(), fold(r, lang).lower()
        e += _edit(h, r)
        n += max(1, len(r))
    return round(e / max(1, n), 4)


def wer(hyps, refs, lang=None, insensitive=False) -> float:
    e = n = 0
    for h, r in zip(hyps, refs):
        if insensitive:
            h, r = fold(h, lang).lower(), fold(r, lang).lower()
        hw, rw = h.split(), r.split()
        e += _edit(hw, rw)
        n += max(1, len(rw))
    return round(e / max(1, n), 4)


def chrf(hyps, refs, n: int = 6, beta: float = 2.0, word_n: int = 2) -> float:
    """chrF++ (character n-grams 1..6 plus word uni/bigrams), corpus level, 0-100."""
    def grams(seq, k):
        return Counter(tuple(seq[i:i + k]) for i in range(len(seq) - k + 1))

    tot = {}
    for h, r in zip(hyps, refs):
        hc, rc = h.replace(" ", ""), r.replace(" ", "")
        hw, rw = h.split(), r.split()
        for kind, k, hs, rs in [("c", k, hc, rc) for k in range(1, n + 1)] + \
                               [("w", k, hw, rw) for k in range(1, word_n + 1)]:
            hg, rg = grams(hs, k), grams(rs, k)
            m = sum((hg & rg).values())
            t = tot.setdefault((kind, k), [0, 0, 0])
            t[0] += m
            t[1] += sum(hg.values())
            t[2] += sum(rg.values())
    precs, recs = [], []
    for m, hcount, rcount in tot.values():
        precs.append(m / hcount if hcount else 0.0)
        recs.append(m / rcount if rcount else 0.0)
    p, r = sum(precs) / len(precs), sum(recs) / len(recs)
    if p + r == 0:
        return 0.0
    return round(100 * (1 + beta ** 2) * p * r / (beta ** 2 * p + r), 2)
