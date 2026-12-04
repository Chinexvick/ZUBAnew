"""Stream an OpenSLR archive and pair audio with same-name transcripts, without storing
the archive (BibleTTS is 6-21 GB per language).

BibleTTS (SLR129): <lang>/<split>/<BOOK>/<BOOK>_<chapter>_Verse_<n>.flac + .txt, one
professional narrator per language, CC-BY-SA-4.0.

    iter_openslr("https://www.openslr.org/resources/129/yoruba.tgz", "yor", source="bibletts",
                 licence="CC-BY-SA-4.0", commercial="review", speaker="bibletts_yor")
"""
from __future__ import annotations

import os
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


INDEXED = {
    # Google crowdsourced high-quality sets: wavs + line_index.tsv ("<file_id>\t<text>"), 48 kHz, CC-BY-SA-4.0
    "slr86": {"urls": ["https://www.openslr.org/resources/86/yo_ng_female.zip",
                       "https://www.openslr.org/resources/86/yo_ng_male.zip"], "lang": "yor"},
    "slr32_af": {"urls": ["https://www.openslr.org/resources/32/af_za.tar.gz"], "lang": "afr"},
    "slr32_st": {"urls": ["https://www.openslr.org/resources/32/st_za.tar.gz"], "lang": "sot"},
    "slr32_tn": {"urls": ["https://www.openslr.org/resources/32/tn_za.tar.gz"], "lang": "tsn"},
    "slr32_xh": {"urls": ["https://www.openslr.org/resources/32/xh_za.tar.gz"], "lang": "xho"},
}


def _download(url: str, local, chunk: int = 1 << 20):
    """Resumable download: an interrupted .part file continues where it stopped."""
    from pathlib import Path
    tmp = Path(str(local) + ".part")
    have = tmp.stat().st_size if tmp.exists() else 0
    req = urllib.request.Request(url, headers={"Range": f"bytes={have}-"} if have else {})
    with urllib.request.urlopen(req) as r:
        mode = "ab" if have and r.status == 206 else "wb"
        with open(tmp, mode) as f:
            while True:
                b = r.read(chunk)
                if not b:
                    break
                f.write(b)
    tmp.rename(local)


def iter_openslr_indexed(key: str, language: str | None = None, cache_dir: str = os.getenv("NURU_OPENSLR_CACHE", "data/raw/openslr"),
                         licence: str = "CC-BY-SA-4.0", commercial: str = "review") -> Iterator[dict]:
    """Download (once) and read a Google crowdsourced OpenSLR set. Speaker ids come from the
    file names (e.g. yom_08784_01162493081 -> yom_08784; 'f'/'m' in the prefix = gender)."""
    import os
    import zipfile
    from pathlib import Path
    spec = INDEXED[key]
    lang = language or spec["lang"]
    os.makedirs(cache_dir, exist_ok=True)
    for url in spec["urls"]:
        local = Path(cache_dir) / url.rsplit("/", 1)[1]
        if not local.exists():
            _download(url, local)
        if local.suffix == ".zip":
            arc = zipfile.ZipFile(local)
            names = arc.namelist()
            read = arc.read
        else:
            arc = tarfile.open(local)
            names = [m.name for m in arc.getmembers() if m.isfile()]
            read = lambda n: arc.extractfile(n).read()  # noqa: E731
        index = {}
        for n in names:
            if n.endswith(("line_index.tsv", "line_index.csv")):
                for line in read(n).decode("utf-8").splitlines():
                    parts = line.split("\t")
                    if len(parts) >= 2:
                        index[parts[0].strip()] = parts[-1].strip()
        for n in names:
            stem = PurePosixPath(n).stem
            if not n.endswith(".wav") or stem not in index:
                continue
            spk = "_".join(stem.split("_")[:2])
            gender = "female" if spk[2:3] == "f" else ("male" if spk[2:3] == "m" else "")
            yield {"id": f"{key}_{stem}", "audio": read(n), "text": index[stem], "speaker": f"{key}_{spk}",
                   "gender": gender, "language": lang, "source": f"openslr_{key.split('_')[0]}",
                   "licence": licence, "commercial": commercial}
