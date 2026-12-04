"""Generic adapter for African speech datasets stored as parquet on the Hugging Face Hub.

Many of the best native-speech corpora are *gated*: open the dataset page once while logged
in, accept the terms, and use an HF token from that account (HF_TOKEN). After that they
download like any other dataset.

Spec in `nuru.cli build --src hf:<dataset>:<code>[:nuru_lang]`, e.g.
    hf:naijavoices:yor      hf:anv_za:zul      hf:voiceafrica:nup
"""
from __future__ import annotations

import fnmatch
import io
from typing import Iterator

import pyarrow.parquet as pq
from huggingface_hub import HfApi, hf_hub_download

DATASETS = {
    # ~1,800 h, 5,455 native speakers, Yoruba / Igbo / Hausa read + prompted speech (Interspeech 2025)
    "naijavoices": {"repo": "naijavoices/naijavoices-dataset", "licence": "CC-BY-NC-SA-4.0", "commercial": "no",
                    "dirs": {"yor": "yoruba-batch-*", "ibo": "igbo-batch-*", "hau": "hausa-batch-*"},
                    "text": ["text"], "speaker": ["speaker_id"], "style": "read"},
    # natural prompted speech, ~10 h per language, 11 Nigerian/West-African minority languages
    "voiceafrica": {"repo": "naijavoices/voiceafrica-datasets", "licence": "CC-BY-NC-SA-4.0", "commercial": "no",
                    "dirs": {c: c for c in ["bcz", "ble", "bvb", "fan", "igl", "knc", "krx", "nup", "pov", "srr", "urh"]},
                    "text": ["transcript"], "speaker": ["speaker_id"], "style": "spontaneous"},
    # African Next Voices South Africa (Swivuriso), 48 kHz, scripted + unscripted
    "anv_za": {"repo": "dsfsi-anv/za-african-next-voices", "licence": "CC-BY-4.0", "commercial": "yes",
               "dirs": {c: c for c in ["nbl", "sot", "tsn", "tso", "ven", "xho", "zul"]},
               "text": ["transcript"], "speaker": ["recorder_uuid"], "style": "spontaneous"},
}
TEXT_COLS = ["text", "transcript", "transcription", "sentence", "raw_text", "normalized_text"]
SPK_COLS = ["speaker_id", "speaker", "client_id", "recorder_uuid", "user_id"]


def _first(row: dict, cols: list[str]):
    for c in cols:
        v = row.get(c)
        if v not in (None, ""):
            return v
    return None


def iter_hf_speech(name: str, code: str, language: str, cache_dir: str = "data/raw/hf",
                   max_shards: int | None = None, token: str | None = None) -> Iterator[dict]:
    d = DATASETS[name]
    pattern = d["dirs"][code]
    files = sorted(f for f in HfApi().list_repo_files(d["repo"], repo_type="dataset", token=token)
                   if f.endswith(".parquet") and fnmatch.fnmatch(f.split("/")[0], pattern))
    if max_shards:
        files = files[:max_shards]
    for f in files:
        p = hf_hub_download(d["repo"], f, repo_type="dataset", local_dir=cache_dir, token=token)
        pf = pq.ParquetFile(p)
        for b in pf.iter_batches(batch_size=64):
            for i, row in enumerate(b.to_pylist()):
                a = row.get("audio") or {}
                audio = a.get("bytes") if isinstance(a, dict) else a
                text = _first(row, d["text"] + TEXT_COLS)
                if not audio or not text:
                    continue
                spk = _first(row, d["speaker"] + SPK_COLS) or "unk"
                rid = row.get("audio_id") or row.get("id") or (a.get("path") if isinstance(a, dict) else None) or f"{f}:{i}"
                yield {"id": f"{name}_{code}_{str(rid).replace('/', '_')}", "audio": audio, "text": str(text),
                       "speaker": f"{name}_{code}_{spk}", "gender": (row.get("gender") or "").lower(),
                       "language": language, "source": name, "licence": d["licence"], "commercial": d["commercial"]}
