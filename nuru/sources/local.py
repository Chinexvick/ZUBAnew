"""Our own studio recordings (the flagship Nuru voices).

Layout:
    <root>/<speaker>/metadata.csv   lines: <file_stem>|<text>
    <root>/<speaker>/wavs/<file_stem>.wav
"""
from __future__ import annotations

from pathlib import Path
from typing import Iterator


def iter_local(root: str, language: str, licence: str = "Zualingo-owned", commercial: str = "yes") -> Iterator[dict]:
    for spk_dir in sorted(p for p in Path(root).iterdir() if p.is_dir()):
        meta = spk_dir / "metadata.csv"
        if not meta.exists():
            continue
        for line in meta.read_text(encoding="utf-8").splitlines():
            if "|" not in line:
                continue
            stem, text = line.split("|", 1)
            wav = spk_dir / "wavs" / f"{stem}.wav"
            if wav.exists():
                yield {
                    "id": f"own_{spk_dir.name}_{stem}",
                    "audio": str(wav),
                    "text": text,
                    "speaker": f"own_{spk_dir.name}",
                    "gender": "",
                    "language": language,
                    "source": "own_recordings",
                    "licence": licence,
                    "commercial": commercial,
                }
