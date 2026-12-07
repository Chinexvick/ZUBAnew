"""External speech provider behind the router: ElevenLabs only.

Every provider is a router `Engine` (same interface as Nuru's own models), so the router can use it
as a primary, a fallback or a second opinion, and the dashboard switches can turn it on or off.
Keys come only from the environment (the server's secrets manager fills it). They are never logged,
returned to a client or written to disk.

    ElevenLabs   TTS (Eleven v4, or v3 where only v3 has the language) and STT (Scribe)
                 env ELEVENLABS_API_KEY
    Igbo, Pidgin and other languages ElevenLabs does not list have no voice until Nuru's own model covers them.

Nuru's own models (Qwen3-TTS voices, MADLAD, Omnilingual ASR, the in-house LLM) are DISCONNECTED:
`own_engines_enabled()` is false unless NURU_OWN_ENGINES=on, so they are neither loaded nor routed
to. The code and training data stay in the repository; nothing is deleted.

Language codes are the engine's ISO 639-3 codes.
"""
from __future__ import annotations

import asyncio
import json
import os
import urllib.error
import urllib.request
import uuid

from .router import Engine
from . import switches

ELEVENLABS_URL = os.environ.get("ELEVENLABS_URL", "https://api.elevenlabs.io")

# Eleven v4 = most expressive (lessons, stories, emotional replies).
# Flash = fastest first audio (live conversation). Both are ElevenLabs.
ELEVENLABS_MODEL = os.environ.get("ELEVENLABS_MODEL", "eleven_v4")
ELEVENLABS_LIVE_MODEL = os.environ.get("ELEVENLABS_LIVE_MODEL", "eleven_flash_v2_5")
ELEVENLABS_STT_MODEL = os.environ.get("ELEVENLABS_STT_MODEL", "scribe_v3")
# One warm, clear multilingual voice by default; override per language with ELEVENLABS_VOICES='{"swa":"<id>"}'.
ELEVENLABS_DEFAULT_VOICE = os.environ.get("ELEVENLABS_VOICE_ID", "Z7AcxChWJEFai8hz5vYZ")

# ISO 639-3 -> ElevenLabs language code. Source: elevenlabs.io/docs/overview/models (checked 2026-12-07).
# Igbo is in no ElevenLabs TTS model. Yoruba and Chichewa are only in Eleven v3.
ELEVENLABS_LANGS = {
    "afr": "af", "amh": "am", "ful": "ff", "hau": "ha", "kam": "kam", "lin": "ln", "lug": "lg",
    "sna": "sn", "som": "so", "swa": "sw", "wol": "wo", "zul": "zu", "yor": "yo", "nya": "ny",
    "eng": "en", "fra": "fr",
}
# Languages that only Eleven v3 speaks.
ELEVENLABS_V3_ONLY = {"yor", "nya"}
# Starting quality until the evaluation lab measures it with native listeners (0..1).
ELEVENLABS_QUALITY = {
    "swa": 0.9, "afr": 0.9, "zul": 0.85, "hau": 0.8, "amh": 0.8, "som": 0.8, "yor": 0.8, "lin": 0.75,
    "sna": 0.75, "lug": 0.7, "wol": 0.7, "ful": 0.65, "kam": 0.6, "nya": 0.6, "eng": 0.95, "fra": 0.95,
}


def own_engines_enabled() -> bool:
    """Nuru's in-house models are off unless explicitly turned back on."""
    return os.environ.get("NURU_OWN_ENGINES", "off").lower() in {"on", "1", "true", "yes"}


class ProviderBusy(RuntimeError):
    """Plan limit or rate limit (HTTP 429): the breaker rests the provider for a while."""


def _http(method: str, url: str, headers: dict, data: bytes | None, timeout: float) -> bytes:
    req = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        if e.code == 429:
            raise ProviderBusy("provider at its plan limit") from None
        raise RuntimeError(f"provider HTTP {e.code}") from None   # no body: it may echo the request


def _post(url: str, headers: dict, body: dict, timeout: float) -> bytes:
    return _http("POST", url, {**headers, "content-type": "application/json"}, json.dumps(body).encode(), timeout)


def _get(url: str, timeout: float) -> bytes:
    return _http("GET", url, {}, None, timeout)


def _multipart(fields: dict, file_field: str, filename: str, blob: bytes) -> tuple[bytes, str]:
    b = uuid.uuid4().hex
    out = []
    for k, v in fields.items():
        out.append(f'--{b}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    out.append(f'--{b}\r\nContent-Disposition: form-data; name="{file_field}"; filename="{filename}"\r\n'
               f"Content-Type: application/octet-stream\r\n\r\n".encode() + blob + b"\r\n")
    out.append(f"--{b}--\r\n".encode())
    return b"".join(out), f"multipart/form-data; boundary={b}"


def _voices_for(lang: str) -> str:
    try:
        return json.loads(os.environ.get("ELEVENLABS_VOICES", "{}")).get(lang) or ELEVENLABS_DEFAULT_VOICE
    except ValueError:
        return ELEVENLABS_DEFAULT_VOICE


# ---- ElevenLabs --------------------------------------------------------------------------------
def elevenlabs_tts_engine(post=_post) -> Engine | None:
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        return None
    on, _ = switches.is_enabled("elevenlabs", "yes", sources=["elevenlabs"])
    if not on:
        return None

    async def run(req: dict) -> dict:
        lang = req["language"]
        voice = req.get("voice") or _voices_for(lang)
        model = "eleven_v3" if lang in ELEVENLABS_V3_ONLY else (ELEVENLABS_LIVE_MODEL if req.get("live") else ELEVENLABS_MODEL)
        body = {"text": req["text"], "model_id": model}
        if model != "eleven_v3":  # v3 detects the language itself and rejects some codes (e.g. Yoruba)
            body["language_code"] = ELEVENLABS_LANGS[lang]
        url = f"{ELEVENLABS_URL}/v1/text-to-speech/{voice}?output_format=mp3_44100_128"
        try:
            audio = await asyncio.to_thread(post, url, {"xi-api-key": key}, body, 30.0)
        except ProviderBusy:
            e.breaker.failures = e.breaker.threshold - 1
            raise
        if not audio:
            raise RuntimeError("empty audio")
        return {"output": {"audio": audio, "mime": "audio/mpeg", "voice": voice, "native": False,
                           "model": model, "experimental": False}, "confidence": 0.9}

    e = Engine("elevenlabs-tts", {"tts"}, dict(ELEVENLABS_QUALITY), run, external=True, cost=1.0)
    e.breaker.cooldown_s = 120.0
    return e


def elevenlabs_stt_engine(post=_http) -> Engine | None:
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        return None
    on, _ = switches.is_enabled("elevenlabs", "yes", sources=["elevenlabs"])
    if not on:
        return None

    async def run(req: dict) -> dict:
        body, ctype = _multipart({"model_id": ELEVENLABS_STT_MODEL, "language_code": ELEVENLABS_LANGS.get(req["language"], "")},
                                 "file", "audio", req["audio"])
        raw = await asyncio.to_thread(post, "POST", f"{ELEVENLABS_URL}/v1/speech-to-text",
                                      {"xi-api-key": key, "content-type": ctype}, body, 60.0)
        d = json.loads(raw)
        return {"output": {"text": d.get("text", ""), "language": req["language"]},
                "confidence": float(d.get("language_probability") or 0.8)}

    return Engine("elevenlabs-stt", {"asr"}, {k: 0.75 for k in ELEVENLABS_LANGS}, run, external=True, cost=1.0)


def external_engines() -> list[Engine]:
    """All configured providers (only those with a key and switched on). ElevenLabs only."""
    made = (elevenlabs_tts_engine(), elevenlabs_stt_engine())
    return [e for e in made if e is not None]
