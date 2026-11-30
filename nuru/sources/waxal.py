"""Google WaxalNLP TTS: single-speaker 48 kHz studio reads, 17 African languages."""
from __future__ import annotations

import re
from typing import Iterator

import pyarrow.parquet as pq
from huggingface_hub import HfApi, hf_hub_download

from ..config import waxal_licence

REPO = "google/WaxalNLP"


def shards(lang: str, split: str = "train", kind: str = "TTS") -> list[str]:
    """Parquet files for one language + split under data/<kind>/<lang>/ (kind: TTS or ASR)."""
    files = HfApi().list_repo_files(REPO, repo_type="dataset")
    # Some folders hold the same recordings under two naming schemes
    # (e.g. yor-*.parquet and yor_tts-*.parquet). Use one family only, in this order.
    for prefix in (f"{lang}_tts-", f"{lang}-", ""):
        pat = re.compile(rf"^data/{kind}/{re.escape(lang)}/{re.escape(prefix)}{split}-\d+.*\.parquet$")
        found = sorted(f for f in files if pat.match(f))
        if found:
            return found
    return []


def iter_waxal_tts(lang: str, split: str = "train", cache_dir: str = "data/raw/waxal",
                   max_shards: int | None = None, token: str | None = None, kind: str = "TTS",
                   language: str | None = None) -> Iterator[dict]:
    if kind == "ASR":
        from ..config import sources
        lic = "CC-BY-4.0" if lang in sources()["waxal_asr"]["licenses"].get("CC-BY-4.0", []) else "CC-BY-SA-4.0"
        commercial = "yes" if lic == "CC-BY-4.0" else "review"
    else:
        lic, commercial = waxal_licence(lang)
    for i, f in enumerate(shards(lang, split, kind)):
        if max_shards is not None and i >= max_shards:
            break
        path = hf_hub_download(REPO, f, repo_type="dataset", local_dir=cache_dir, token=token)
        pf = pq.ParquetFile(path)
        for batch in pf.iter_batches(batch_size=64):
            for row in batch.to_pylist():
                audio = row.get("audio") or {}
                yield {
                    "id": f"waxal_{lang}_{row['id']}",
                    "audio": audio.get("bytes") or audio.get("path"),
                    "text": row.get("text") or row.get("transcription") or "",
                    "speaker": f"waxal{'' if kind == 'TTS' else '_asr'}_{lang}_{row.get('speaker_id') or 'unk'}",
                    "gender": (row.get("gender") or "").lower(),
                    "language": language or lang,
                    "source": f"waxal_{kind.lower()}",
                    "licence": lic,
                    "commercial": commercial,
                }
