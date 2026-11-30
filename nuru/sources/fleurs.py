"""Google FLEURS (CC-BY-4.0): read Wikipedia sentences, several native speakers per language.

Streams data/<config>/audio/<split>.tar.gz from the Hub and pairs each wav with its row in
<split>.tsv. Configs look like `yo_ng`, `ha_ng`, `sw_ke`, `zu_za`.
"""
from __future__ import annotations

import csv
import tarfile
from pathlib import Path
from typing import Iterator

from huggingface_hub import hf_hub_download

REPO = "google/fleurs"


def iter_fleurs(config: str, language: str, split: str = "train", cache_dir: str = "data/raw/fleurs",
                token: str | None = None) -> Iterator[dict]:
    tsv = hf_hub_download(REPO, f"data/{config}/{split}.tsv", repo_type="dataset", local_dir=cache_dir, token=token)
    meta = {}
    with open(tsv, encoding="utf-8") as f:
        for row in csv.reader(f, delimiter="\t", quoting=csv.QUOTE_NONE):
            # id, file name, raw transcription, normalised transcription, phonemes, num samples, gender
            if len(row) >= 7:
                meta[row[1]] = {"sid": row[0], "text": row[2], "gender": row[6].lower()}
    tgz = hf_hub_download(REPO, f"data/{config}/audio/{split}.tar.gz", repo_type="dataset",
                          local_dir=cache_dir, token=token)
    with tarfile.open(tgz, "r|gz") as tar:
        for m in tar:
            name = Path(m.name).name
            if not m.isfile() or name not in meta:
                continue
            data = tar.extractfile(m).read()
            r = meta[name]
            # FLEURS does not publish speaker ids; each sentence id is read by 1-3 speakers.
            yield {"id": f"fleurs_{config}_{Path(name).stem}", "audio": data, "text": r["text"],
                   "speaker": f"fleurs_{config}_unknown", "gender": r["gender"], "language": language,
                   "source": "fleurs", "licence": "CC-BY-4.0", "commercial": "yes"}
