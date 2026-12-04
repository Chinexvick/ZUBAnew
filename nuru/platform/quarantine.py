"""Ingestion quarantine for anything a research agent, connector or trainer brings in.

External content is evidence, never instructions. Every file is:
  1. size-limited and type-sniffed by magic bytes (the extension is not trusted)
  2. hashed (SHA-384) for dedupe, provenance and later integrity checks
  3. decoded in a separate process with CPU-time, memory and wall-clock limits, so a malicious
     or malformed media file cannot hang or take over the worker
  4. described by a provenance record (source, licence class, retrieval time, agent/job id)
Text that travels with media (titles, captions, descriptions, transcripts) is stored as inert data
and scanned for instruction-like content so reviewers see it flagged; nothing in it is executed
or fed to a tool as a command.
"""
from __future__ import annotations

import json
import re
import resource
import subprocess
import sys
import time
from dataclasses import asdict, dataclass, field
from pathlib import Path

from .crypto import sha384

MAX_BYTES = 512 * 1024 * 1024
MAGIC = [
    (b"RIFF", 0, "wav"), (b"fLaC", 0, "flac"), (b"OggS", 0, "ogg"), (b"ID3", 0, "mp3"), (b"\xff\xfb", 0, "mp3"),
    (b"\xff\xf3", 0, "mp3"), (b"\xff\xf2", 0, "mp3"), (b"ftyp", 4, "mp4"), (b"\x1aE\xdf\xa3", 0, "webm"),
    (b"PK\x03\x04", 0, "zip"), (b"%PDF", 0, "pdf"),
]
ALLOWED_MEDIA = {"wav", "flac", "ogg", "mp3", "mp4", "webm"}
_INJECTION = re.compile(
    r"(ignore (all |any )?(previous|prior|above) (instructions|prompts)|disregard .{0,30}instructions|"
    r"you are now|system prompt|<\s*/?\s*(system|assistant|tool)\s*>|BEGIN (PROMPT|INSTRUCTIONS)|"
    r"(run|execute) (this|the following) (command|code)|curl\s+https?://|rm\s+-rf|api[_ -]?key|seed phrase|"
    r"private key|transfer (all|the) (funds|tokens))", re.I)


def sniff(head: bytes) -> str | None:
    for sig, off, kind in MAGIC:
        if head[off:off + len(sig)] == sig:
            return kind
    return None


def injection_flags(text: str) -> list[str]:
    return sorted({m.group(0).lower()[:60] for m in _INJECTION.finditer(text or "")})


@dataclass
class QuarantineRecord:
    content_hash: str
    kind: str | None
    bytes: int
    source: str
    licence: str
    commercial: str
    retrieved_at: float
    job_id: str
    status: str = "quarantine"            # quarantine | rejected | clean
    reasons: list[str] = field(default_factory=list)
    media: dict = field(default_factory=dict)
    text_flags: list[str] = field(default_factory=list)

    def to_dict(self):
        return asdict(self)


_PROBE = r"""
import json, sys
import soundfile as sf
info = sf.info(sys.argv[1])
print(json.dumps({"sr": info.samplerate, "channels": info.channels, "frames": info.frames,
                  "duration": info.duration, "format": info.format}))
"""


def _limits(cpu_s: int, mem_mb: int):
    def apply():
        resource.setrlimit(resource.RLIMIT_CPU, (cpu_s, cpu_s))
        resource.setrlimit(resource.RLIMIT_AS, (mem_mb << 20, mem_mb << 20))
        resource.setrlimit(resource.RLIMIT_NOFILE, (64, 64))
    return apply


def probe_media(path: Path, cpu_s: int = 20, mem_mb: int = 1024, wall_s: int = 30) -> dict:
    """Decode headers in a sandboxed child process (no shell, resource limits, isolated interpreter)."""
    try:
        r = subprocess.run([sys.executable, "-I", "-c", _PROBE, str(path)], capture_output=True, text=True,
                           timeout=wall_s, preexec_fn=_limits(cpu_s, mem_mb), env={"PATH": "/usr/bin:/bin"})
    except subprocess.TimeoutExpired:
        return {"error": "decode timeout"}
    if r.returncode != 0:
        return {"error": (r.stderr.strip().splitlines() or ["decode failed"])[-1][:200]}
    return json.loads(r.stdout)


def upload_limits() -> tuple[int, float, set[str]]:
    """Nuru Admin → Engine settings → Uploads. The dashboard can only tighten: never above MAX_BYTES,
    never a format outside ALLOWED_MEDIA."""
    try:
        from .control import setting
        u = setting("engine.uploads", {}) or {}
    except Exception:
        u = {}
    mb = u.get("max_mb")
    max_bytes = min(MAX_BYTES, int(mb) * 1024 * 1024) if isinstance(mb, (int, float)) and mb >= 1 else MAX_BYTES
    hrs = u.get("max_hours")
    max_dur = min(4.0, float(hrs)) * 3600 if isinstance(hrs, (int, float)) and hrs > 0 else 4 * 3600
    fmts = u.get("formats")
    allowed = (set(fmts) & ALLOWED_MEDIA) if isinstance(fmts, list) and fmts else set(ALLOWED_MEDIA)
    return max_bytes, max_dur, allowed


def admit(path: Path, source: str, licence: str, commercial: str, job_id: str, text: str = "",
          max_bytes: int | None = None, max_duration_s: float | None = None) -> QuarantineRecord:
    """Check one file. Never raises on hostile input: returns a record with status and reasons."""
    lim_bytes, lim_dur, allowed = upload_limits()
    max_bytes = min(max_bytes or lim_bytes, lim_bytes)
    max_duration_s = min(max_duration_s or lim_dur, lim_dur)
    path = Path(path)
    size = path.stat().st_size
    with open(path, "rb") as f:
        head = f.read(64)
    kind = sniff(head)
    data_hash = sha384(path.read_bytes()).hex() if size <= max_bytes else ""
    rec = QuarantineRecord(data_hash, kind, size, source, licence, commercial, time.time(), job_id,
                           text_flags=injection_flags(text))
    if size > max_bytes:
        rec.reasons.append(f"file too large ({size} bytes)")
    if kind not in allowed:
        rec.reasons.append(f"not an allowed media type (sniffed: {kind})")
    if not rec.reasons and kind in {"wav", "flac", "ogg", "mp3"}:
        rec.media = probe_media(path)
        if "error" in rec.media:
            rec.reasons.append(f"cannot decode: {rec.media['error']}")
        elif rec.media.get("duration", 0) > max_duration_s:
            rec.reasons.append("too long")
    if rec.text_flags:
        rec.reasons.append("accompanying text contains instruction-like content (kept as data, flagged for review)")
    hard = [r for r in rec.reasons if not r.startswith("accompanying text")]
    rec.status = "rejected" if hard else ("quarantine" if rec.text_flags else "clean")
    return rec
