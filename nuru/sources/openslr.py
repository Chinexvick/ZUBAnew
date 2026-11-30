"""Stream an OpenSLR archive and pair audio with same-name transcripts, without storing
the archive (BibleTTS is 6-21 GB per language).

BibleTTS (SLR129): <lang>/<split>/<BOOK>/<BOOK>_<chapter>_Verse_<n>.flac + .txt, one
professional narrator per language, CC-BY-SA-4.0.

    iter_openslr("https://www.openslr.org/resources/129/yoruba.tgz", "yor", source="bibletts",
                 licence="CC-BY-SA-4.0", commercial="review", speaker="bibletts_yor")
"""
from __future__ import annotations

import tarfile
import urllib.request
from pathlib import PurePosixPath
from typing import Iterator

AUDIO = {".flac", ".wav", ".mp3", ".ogg"}


def iter_openslr(url: str, language: str, source: str, licence: str, commercial: str,
                 speaker: str | None = None, max_items: int | None = None) -> Iterator[dict]:
    pending_audio: dict[str, bytes] = {}
    pending_text: dict[str, str] = {}
    n = 0
    with urllib.request.urlopen(url) as resp, tarfile.open(fileobj=resp, mode="r|*") as tar:
        for m in tar:
            if not m.isfile():
                continue
            p = PurePosixPath(m.name)
            key = str(p.with_suffix(""))
            data = tar.extractfile(m).read()
            if p.suffix.lower() in AUDIO:
                pending_audio[key] = data
            elif p.suffix.lower() == ".txt":
                pending_text[key] = data.decode("utf-8", errors="replace").strip()
            else:
                continue
            if key in pending_audio and key in pending_text:
                yield {"id": f"{source}_{language}_{p.parent.name}_{p.stem}",
                       "audio": pending_audio.pop(key), "text": pending_text.pop(key),
                       "speaker": speaker or f"{source}_{language}", "gender": "",
                       "language": language, "source": source, "licence": licence, "commercial": commercial}
                n += 1
                if max_items and n >= max_items:
                    return
            # transcripts without audio (filtered verses) would pile up; keep memory bounded
            if len(pending_text) > 5000:
                pending_text.pop(next(iter(pending_text)))
