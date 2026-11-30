"""Mozilla Common Voice (CC0) from a Mozilla Data Collective download.

Download the language archive from mozilladatacollective.com, extract it, and pass
the folder that holds `validated.tsv` and `clips/`.
Common Voice is crowd-sourced: mic quality varies a lot, so the QC gates do most of the work.
Clips with down-votes are skipped.
"""
from __future__ import annotations

import csv
from pathlib import Path
from typing import Iterator


def iter_common_voice(root: str, language: str, tsv: str = "validated.tsv") -> Iterator[dict]:
    base = Path(root)
    with open(base / tsv, encoding="utf-8") as f:
        for row in csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE):
            if int(row.get("down_votes") or 0) > 0:
                continue
            clip = base / "clips" / row["path"]
            if not clip.exists():
                continue
            yield {
                "id": f"cv_{language}_{Path(row['path']).stem}",
                "audio": str(clip),
                "text": row.get("sentence") or "",
                "speaker": f"cv_{language}_{(row.get('client_id') or 'unk')[:16]}",
                "gender": (row.get("gender") or "").lower(),
                "language": language,
                "source": "common_voice",
                "licence": "CC0-1.0",
                "commercial": "yes",
            }
