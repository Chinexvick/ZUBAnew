"""External speech providers behind the router.

Each provider is a router `Engine` (same interface as Nuru's own models), so the router can use
it as a primary, a fallback or a second opinion, and the dashboard switches can turn it on/off.
Keys come only from the environment (or the secrets manager that fills it); they are never
logged, returned or written to disk.

    9jaLingo   native Nigerian TTS: Yoruba, Igbo, Hausa, Pidgin (240+ speakers)
               POST https://api.9jalingo.org/v1/audio/speech, header X-API-Key
               env NAIJALINGO_API_KEY (same name the AfriT Hub app uses)
"""
from __future__ import annotations

import asyncio
import json
import os
import urllib.error
import urllib.request

from .router import Engine
from . import switches

NAIJALINGO_URL = os.environ.get("NAIJALINGO_URL", "https://api.9jalingo.org/v1/audio/speech")

# Speakers proven in AfriT Hub: one voice for lessons, another for guides (so they sound different).
NAIJALINGO_VOICES = {
    "yor": {"code": "yo", "lesson": "adeola_yo", "guide": "babatunde_yo"},
    "ibo": {"code": "ig", "lesson": "adaeze_ig", "guide": "chinedu_ig"},
    "hau": {"code": "ha", "lesson": "aisha_ha", "guide": "abdullahi_ha"},
    "pcm": {"code": "pcm", "lesson": "ada_pcm", "guide": "ada_pcm"},
}
# Starting quality per language until the evaluation lab measures it (native speakers, human-rated).
NAIJALINGO_QUALITY = {"yor": 0.9, "ibo": 0.9, "hau": 0.9, "pcm": 0.85}


class ProviderBusy(RuntimeError):
    """Plan limit or rate limit (HTTP 429): the breaker rests the provider for a while."""


def _post(url: str, headers: dict, body: dict, timeout: float) -> bytes:
    req = urllib.request.Request(url, data=json.dumps(body).encode(), method="POST",
                                 headers={**headers, "content-type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        if e.code == 429:
            raise ProviderBusy("provider at its plan limit") from None
        raise RuntimeError(f"provider HTTP {e.code}") from None   # no body: it may echo the request


def naijalingo_engine(post=_post) -> Engine | None:
    """9jaLingo TTS engine, or None when no key is set or the dashboard switched it off."""
    key = os.environ.get("NAIJALINGO_API_KEY")
    if not key:
        return None
    on, _why = switches.is_enabled("9jalingo", "yes", sources=["9jalingo"])   # paid API, commercial use allowed
    if not on:
        return None

    async def run(req: dict) -> dict:
        v = NAIJALINGO_VOICES[req["language"]]
        body = {"input": req["text"], "voice": req.get("voice") or v[req.get("role", "lesson")],
                "language": v["code"], "response_format": req.get("format", "mp3")}
        try:
            audio = await asyncio.to_thread(post, NAIJALINGO_URL, {"X-API-Key": key}, body, 30.0)
        except ProviderBusy:
            e.breaker.failures = e.breaker.threshold - 1   # the router's failure record opens it now
            raise
        if not audio:
            raise RuntimeError("empty audio")
        return {"output": {"audio": audio, "mime": "audio/mpeg" if body["response_format"] == "mp3"
                           else f"audio/{body['response_format']}", "voice": body["voice"], "native": True},
                "confidence": 0.9}

    e = Engine("9jalingo-tts", {"tts"}, dict(NAIJALINGO_QUALITY), run, external=True, cost=1.0)
    e.breaker.cooldown_s = 600.0   # AfriT rested it 10 minutes after a plan-limit answer
    return e


def external_engines() -> list[Engine]:
    """All configured external providers (only those with a key and switched on)."""
    return [e for e in (naijalingo_engine(),) if e is not None]
