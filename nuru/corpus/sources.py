"""Text sources. Each yields TextRecord without split (assigned in build)."""
from __future__ import annotations

import json
from pathlib import Path
from typing import Iterator

from ..lang import by_code
from .schema import TextRecord

SMOL_REPO = "google/smol"
SMOL_LICENCE = ("CC-BY-4.0", "yes")
WIKI_REPO = "wikimedia/wikipedia"
WIKI_SNAPSHOT = "20231101"
WIKI_LICENCE = ("CC-BY-SA-4.0", "review")


def _smol_file(sub: str, code: str, cache: Path, download: bool) -> Path | None:
    p = cache / sub / f"en_{code}.jsonl"
    if p.exists():
        return p
    if not download:
        return None
    from huggingface_hub import hf_hub_download
    try:
        return Path(hf_hub_download(SMOL_REPO, f"{sub}/en_{code}.jsonl", repo_type="dataset", local_dir=str(cache)))
    except Exception:
        return None


def iter_smol(lang_codes: list[str] | None, cache: Path, download: bool = True) -> Iterator[TextRecord]:
    """SMOL-Sent, SMOL-Doc and GATITOS, English -> African language direction
    (professionally translated; the African side is native-written)."""
    lic, com = SMOL_LICENCE
    for code, lang in by_code("smol").items():
        if lang_codes and lang.code not in lang_codes:
            continue
        p = _smol_file("smolsent", code, cache, download)
        if p:
            for line in p.open(encoding="utf-8"):
                r = json.loads(line)
                if r.get("trg"):
                    rid = f"smolsent:{code}:{r['id']}"
                    yield TextRecord(rid, rid, lang.code, r["trg"], "smol_sent", lic, com, en=r.get("src"))
        p = _smol_file("smoldoc", code, cache, download)
        if p:
            for line in p.open(encoding="utf-8"):
                r = json.loads(line)
                srcs, trgs = r.get("srcs") or [], r.get("trgs") or []
                doc = f"smoldoc:{code}:{r['id']}"
                for i, t in enumerate(trgs):
                    en = srcs[i] if len(srcs) == len(trgs) else None
                    yield TextRecord(f"{doc}:{i}", doc, lang.code, t, "smol_doc", lic, com, en=en)
        p = _smol_file("gatitos", code, cache, download)
        if p:
            for i, line in enumerate(p.open(encoding="utf-8")):
                r = json.loads(line)
                for j, t in enumerate(r.get("trgs") or []):
                    rid = f"gatitos:{code}:{i}:{j}"
                    # terms are grouped into one pseudo-document per 50 entries
                    yield TextRecord(rid, f"gatitos:{code}:{i // 50}", lang.code, t, "gatitos", lic, com,
                                     en=r.get("src"), kind="term")


def iter_wikipedia(lang_codes: list[str] | None, cache: Path, download: bool = True,
                   max_articles: int | None = None) -> Iterator[TextRecord]:
    """Wikipedia articles split into sentences. CC-BY-SA: research models until legal review."""
    import pyarrow.parquet as pq
    from .clean import split_sentences
    lic, com = WIKI_LICENCE
    for code, lang in by_code("wiki").items():
        if lang_codes and lang.code not in lang_codes:
            continue
        rel = f"{WIKI_SNAPSHOT}.{code}/train-00000-of-00001.parquet"
        p = cache / rel
        if not p.exists():
            if not download:
                continue
            from huggingface_hub import hf_hub_download
            try:
                p = Path(hf_hub_download(WIKI_REPO, rel, repo_type="dataset", local_dir=str(cache)))
            except Exception:
                continue
        pf = pq.ParquetFile(p)
        n = 0
        for batch in pf.iter_batches(batch_size=256, columns=["id", "text"]):
            for row in batch.to_pylist():
                n += 1
                if max_articles and n > max_articles:
                    break
                doc = f"wiki:{code}:{row['id']}"
                for i, s in enumerate(split_sentences(row["text"] or "")):
                    yield TextRecord(f"{doc}:{i}", doc, lang.code, s, "wikipedia", lic, com)


def iter_waxal_transcripts(cache: Path) -> Iterator[TextRecord]:
    """Transcripts of locally cached WaxalNLP TTS shards (reads the text column only)."""
    import pyarrow.parquet as pq
    from ..config import waxal_licence
    wax = by_code("waxal")
    for p in sorted(Path(cache).glob("data/TTS/*/*.parquet")):
        folder = p.parent.name
        lang = wax.get(folder)
        if lang is None:
            continue
        lic, com = waxal_licence(folder)
        cols = [c for c in ("id", "text") if c in pq.read_schema(p).names]
        for row in pq.read_table(p, columns=cols).to_pylist():
            rid = f"waxal:{folder}:{row.get('id')}"
            if row.get("text"):
                yield TextRecord(rid, rid, lang.code, row["text"], "waxal_tts", lic, com)
