"""Meta Omnilingual ASR corpus (CC-BY-4.0): spontaneous speech, many speakers.

Used for natural prosody and for multi-speaker / foundation training, not as a single
voice. Config names look like `yor_Latn`; list them with HfApi().list_repo_files.
"""
from __future__ import annotations

from typing import Iterator

import pyarrow.parquet as pq
from huggingface_hub import HfApi, hf_hub_download

REPO = "facebook/omnilingual-asr-corpus"


def iter_omnilingual(config: str, language: str, split: str = "train", cache_dir: str = "data/raw/omnilingual",
                     max_shards: int | None = None, token: str | None = None) -> Iterator[dict]:
    files = [f for f in HfApi().list_repo_files(REPO, repo_type="dataset")
             if f.endswith(".parquet") and f"/{config}/" in f and f"/{split}" in f]
    for i, f in enumerate(sorted(files)):
        if max_shards is not None and i >= max_shards:
            break
        path = hf_hub_download(REPO, f, repo_type="dataset", local_dir=cache_dir, token=token)
        for batch in pq.ParquetFile(path).iter_batches(batch_size=64):
            for row in batch.to_pylist():
                audio = row.get("audio") or {}
                yield {
                    "id": f"omni_{config}_{row.get('speaker_id')}_{row.get('prompt_id')}_{row.get('segment_id')}",
                    "audio": audio.get("bytes") if isinstance(audio, dict) else audio,
                    # raw_text keeps the speaker's own words; <noise>-style tags are removed by normalise()
                    "text": (row.get("raw_text") or row.get("text") or "").replace("\n", " "),
                    "speaker": f"omni_{config}_{row.get('speaker_id') or 'unk'}",
                    "gender": "",
                    "language": language,
                    "source": "omnilingual",
                    "licence": "CC-BY-4.0",
                    "commercial": "yes",
                }
