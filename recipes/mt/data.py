"""Parallel data for translation from the text factory (records with an `en` side)."""
from __future__ import annotations

import json
import random
from pathlib import Path

from nuru.lang import resolve
from nuru.policy import allowed


def load_pairs(corpus: Path, langs: list[str], split: str, include_terms: bool = True) -> list[dict]:
    out = []
    for code in langs:
        lg = resolve(code)
        p = Path(corpus) / f"{lg.code}.jsonl"
        if not p.exists():
            continue
        for line in p.open(encoding="utf-8"):
            r = json.loads(line)
            if r["split"] != split or not r.get("en"):
                continue
            if r.get("kind") == "term" and not include_terms:
                continue
            if not allowed(r["commercial"]):
                continue
            out.append({"lang": lg.code, "en": r["en"], "xx": r["text"], "kind": r.get("kind", "sentence")})
    return out


def madlad_examples(pairs: list[dict], both_directions: bool = True, seed: int = 13) -> list[tuple[str, str]]:
    """MADLAD convention: the source is prefixed with <2xx>, xx = target language code."""
    rng = random.Random(seed)
    ex = []
    for p in pairs:
        tgt_code = resolve(p["lang"]).ext("madlad") or resolve(p["lang"]).ext("iso1") or p["lang"]
        ex.append((f"<2{tgt_code}> {p['en']}", p["xx"]))
        if both_directions:
            ex.append((f"<2en> {p['xx']}", p["en"]))
    rng.shuffle(ex)
    return ex
