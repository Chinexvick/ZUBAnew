"""Nuru speech server: POST /v1/nuru/speak (matches the public API shape on zualingo.app/developers).

    NURU_VOICES=/models uvicorn serve.app:app --host 0.0.0.0 --port 8000

/models holds one folder per voice (a training "best" checkpoint), e.g.
    /models/twi-kumasi-warm/{config.json, model.safetensors, ...}

Request:  {"voice": "twi-kumasi-warm", "text": "Akwaaba!", "format": "wav"}
Response: audio/wav (or JSON with base64 when "format": "json")
Auth:     API clients from Nuru Admin (SHA-256 hashes) or NURU_API_KEYS (break-glass, internal).
          serve/guard.py applies Nuru Admin's App & API switches: maintenance, voice on/off, live
          languages, default voices, text limits, requests per minute, public access.
Routing:  ElevenLabs only (nuru/platform/providers.py). Nuru's own models are
          disconnected unless NURU_OWN_ENGINES=on. Igbo and Pidgin have no voice until those models return.
"""
from __future__ import annotations

import base64
import io
import json
import os
import threading
from pathlib import Path

import soundfile as sf
import torch
from fastapi import Depends, FastAPI, HTTPException
from fastapi.responses import Response
from pydantic import BaseModel, Field

MODELS = Path(os.getenv("NURU_VOICES", "/models"))
DEVICE = os.getenv("NURU_DEVICE", "cuda:0" if torch.cuda.is_available() else "cpu")

app = FastAPI(title="Nuru Engine", version="0.2.0")
_models: dict[str, object] = {}
_lock = threading.Lock()


def all_voices() -> dict[str, dict]:
    """Every installed voice with its licence lineage and whether the switches allow it right now."""
    from nuru.platform.switches import is_enabled
    out = {}
    for d in sorted(MODELS.glob("*/config.json")):
        cfg = json.loads(d.read_text(encoding="utf-8"))
        meta = cfg.get("nuru", {})
        name = d.parent.name
        com = meta.get("commercial", "review")
        srcs = [s for s in [meta.get("source")] if s]
        on, why = is_enabled(f"voice:{name}", com, srcs)
        out[name] = {"voice": name, "language": meta.get("language", "unknown"), "commercial": com,
                     "licence": meta.get("licence"), "source": meta.get("source"), "enabled": on, "why": why}
    return out


def voices() -> dict[str, dict]:
    """Voices the API may use now (switched-off voices are invisible to clients)."""
    return {k: v for k, v in all_voices().items() if v["enabled"]}


def model_for(voice: str):
    with _lock:
        if voice not in _models:
            from qwen_tts import Qwen3TTSModel
            _models[voice] = Qwen3TTSModel.from_pretrained(
                str(MODELS / voice), device_map=DEVICE,
                dtype=torch.bfloat16 if "cuda" in DEVICE else torch.float32)
        return _models[voice]


from serve import guard  # noqa: E402

auth = guard.client


class SpeakIn(BaseModel):
    voice: str | None = None                      # omit to use the language's default voice
    language: str | None = None                   # needed when voice is omitted
    text: str = Field(min_length=1)
    format: str = Field(default="wav", pattern="^(wav|json)$")
    temperature: float | None = Field(default=None, ge=0.1, le=1.5)


@app.get("/v1/nuru/voices")
def list_voices(c=Depends(auth)):
    vs = voices()
    if c.scope != "internal":
        vs = {k: v for k, v in vs.items() if guard.lang_settings(v["language"]).get("live") or not guard._managed()}
    return {"voices": [{k: v[k] for k in ("voice", "language")} for v in vs.values()]}


def _nuru_voice_engine(voice: str, temperature: float):
    from nuru.platform.router import Engine

    async def run(req):
        import asyncio
        def gen():
            wavs, sr = model_for(voice).generate_custom_voice(text=req["text"], speaker=voice, temperature=temperature)
            buf = io.BytesIO()
            sf.write(buf, wavs[0], sr, format="WAV", subtype="PCM_16")
            return buf.getvalue(), sr
        audio, sr = await asyncio.to_thread(gen)
        return {"output": {"audio": audio, "mime": "audio/wav", "voice": voice, "sample_rate": sr}, "confidence": 0.95}
    return Engine(f"nuru-voice-{voice}", {"tts"}, {voices()[voice]["language"]: 0.95}, run)


@app.post("/v1/nuru/speak")
async def speak(body: SpeakIn, c=Depends(auth)):
    vs = voices()
    lang = vs[body.voice]["language"] if body.voice in vs else (body.language or "")
    if body.voice and body.voice not in vs:
        raise HTTPException(404, f"unknown voice '{body.voice}'")
    if not lang:
        raise HTTPException(400, "give a voice, or a language to use its default voice")
    guard.check_language(c, lang, voice=True)
    limit = guard.max_text("speak")
    if len(body.text) > limit:
        raise HTTPException(413, f"text longer than {limit} characters; split it into sentences")
    voice = body.voice or guard.default_voice(lang)
    if voice and (voice not in vs or vs[voice]["language"] != lang):
        voice = None
    if not voice:
        voice = next((k for k, v in vs.items() if v["language"] == lang), None)
    from nuru.frontend import prepare
    from nuru.platform.providers import external_engines, own_engines_enabled
    from nuru.platform.router import Router
    text, warnings = prepare(body.text, lang)
    temp = body.temperature or guard.voice_temperature()
    own = [_nuru_voice_engine(voice, temp)] if (voice and own_engines_enabled()) else []
    engines = own + [e for e in external_engines() if "tts" in e.tasks and lang in e.quality]
    if not engines:
        raise HTTPException(404, f"no voice for '{lang}' yet")
    res = await Router.from_dashboard(engines).route_task("tts", {"language": lang, "text": text, "role": "lesson"})
    if res.output is None:
        raise HTTPException(503, "no voice engine answered in time; try again")
    out = res.output
    headers = {"X-Nuru-Warnings": "; ".join(warnings + res.warnings)} if (warnings or res.warnings) else {}
    if out.get("experimental"):
        headers["X-Nuru-Experimental"] = "true"   # apps show the Experimental badge
    if guard.show_engine():
        headers["X-Nuru-Engine"] = res.engine
    if body.format == "json":
        return {"voice": out.get("voice"), "language": lang, "experimental": bool(out.get("experimental")),
                "warnings": warnings + res.warnings,
                "audio_base64": base64.b64encode(out["audio"]).decode(), "mime": out["mime"],
                **({"engine": res.engine} if guard.show_engine() else {})}
    return Response(out["audio"], media_type=out["mime"], headers=headers or None)


from serve.text_api import router as _text_router  # noqa: E402

app.include_router(_text_router)

from serve.admin_api import router as _admin_router  # noqa: E402

app.include_router(_admin_router)


@app.get("/healthz")
def health():
    f = guard.features() if guard._managed() else {}
    return {"ok": True, "voices": len(voices()), "device": DEVICE, "managed": guard._managed(),
            "maintenance": bool(f.get("maintenance"))}
