"""Build the text corpus.

python -m nuru.corpus.build --out ../data/text --sources smol,wiki [--langs yor,ibo]

Writes <out>/<lang>.jsonl (all splits, `split` field set), <out>/rejected.tsv counts,
and <out>/stats.json. Dedup is per language across all sources; the first source in
--sources wins, so list the cleanest source first.
"""
from __future__ import annotations

import argparse
import collections
import json
from pathlib import Path

from ..lang import resolve
from . import sources as S
from .clean import clean_text, dedup_key, mark_density
from .schema import split_of


def build(out: Path, srcs: list[str], langs: list[str] | None, cache: Path,
          wiki_max_articles: int | None = None, download: bool = True) -> dict:
    out.mkdir(parents=True, exist_ok=True)
    seen: dict[str, set] = collections.defaultdict(set)
    files: dict[str, object] = {}
    stats = collections.defaultdict(lambda: collections.Counter())
    rejects = collections.Counter()
    iters = {
        "smol": lambda: S.iter_smol(langs, cache / "smol", download),
        "wiki": lambda: S.iter_wikipedia(langs, cache / "wikipedia", download, wiki_max_articles),
        "waxal": lambda: S.iter_waxal_transcripts(cache / "waxal"),
    }
    try:
        for src in srcs:
            for rec in iters[src]():
                lang = resolve(rec.language)
                t, why = clean_text(rec.text, lang.script, rec.kind)
                if t is None:
                    rejects[(rec.language, rec.source, why)] += 1
                    continue
                key = dedup_key(t, rec.language)
                if not key or key in seen[rec.language]:
                    rejects[(rec.language, rec.source, "duplicate")] += 1
                    continue
                seen[rec.language].add(key)
                rec.text = t
                rec.split = split_of(rec.doc_id)
                d = rec.to_dict()
                d["marks"] = mark_density(t)
                if rec.language not in files:
                    files[rec.language] = open(out / f"{rec.language}.jsonl", "w", encoding="utf-8")
                files[rec.language].write(json.dumps(d, ensure_ascii=False) + "\n")
                s = stats[rec.language]
                s[f"{rec.source}:{rec.split}"] += 1
                s["words"] += len(t.split())
                s["records"] += 1
    finally:
        for f in files.values():
            f.close()
    with open(out / "rejected.tsv", "w", encoding="utf-8") as f:
        f.write("language\tsource\treason\tcount\n")
        for (l, s, r), n in sorted(rejects.items()):
            f.write(f"{l}\t{s}\t{r}\t{n}\n")
    result = {k: dict(v) for k, v in sorted(stats.items())}
    (out / "stats.json").write_text(json.dumps(result, indent=1, ensure_ascii=False))
    return result


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", required=True, type=Path)
    ap.add_argument("--sources", default="smol")
    ap.add_argument("--langs", default="")
    ap.add_argument("--cache", type=Path, default=Path("../raw"))
    ap.add_argument("--wiki-max-articles", type=int, default=None)
    ap.add_argument("--no-download", action="store_true")
    a = ap.parse_args(argv)
    langs = [resolve(x).code for x in a.langs.split(",") if x] or None
    res = build(a.out, a.sources.split(","), langs, a.cache, a.wiki_max_articles, not a.no_download)
    for lang, s in res.items():
        print(f"{lang:9s} records={s['records']:7d} words={s['words']:8d}")


if __name__ == "__main__":
    main()
