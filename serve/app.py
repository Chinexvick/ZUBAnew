"""Nuru speech server: POST /v1/nuru/speak (matches the public API shape on zualingo.app/developers).

    NURU_VOICES=/models uvicorn serve.app:app --host 0.0.0.0 --port 8000

/models holds one folder per voice (a training "best" checkpoint), e.g.
    /models/twi-kumasi-warm/{config.json, model.safetensors, ...}

Request:  {"voice": "twi-kumasi-warm", "text": "Akwaaba!", "format": "wav"}
Response: audio/wav (or JSON with base64 when "format": "json")
Auth:     Bearer token checked against NURU_API_KEYS (comma-separated). Rate limits and
          ZUBA-credit metering live in the API gateway, not here.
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
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.responses import Response
from pydantic import BaseModel, Field

MODELS = Path(os.getenv("NURU_VOICES", "/models"))
KEYS = {k.strip() for k in os.getenv("NURU_API_KEYS", "").split(",") if k.strip()}
DEVICE = os.getenv("NURU_DEVICE", "cuda:0" if torch.cuda.is_available() else "cpu")
MAX_CHARS = int(os.getenv("NURU_MAX_CHARS", "600"))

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


def auth(authorization: str | None = Header(default=None)):
    if not KEYS:
        return
    if not authorization or authorization.removeprefix("Bearer ").strip() not in KEYS:
        raise HTTPException(401, "invalid API key")


class SpeakIn(BaseModel):
    voice: str
    text: str = Field(min_length=1)
    format: str = Field(default="wav", pattern="^(wav|json)$")
    temperature: float = Field(default=0.8, ge=0.1, le=1.5)


@app.get("/v1/nuru/voices")
def list_voices(_=Depends(auth)):
    return {"voices": [{k: v[k] for k in ("voice", "language")} for v in voices().values()]}


@app.post("/v1/nuru/speak")
def speak(body: SpeakIn, _=Depends(auth)):
    vs = voices()
    if body.voice not in vs:
        raise HTTPException(404, f"unknown voice '{body.voice}'")
    if len(body.text) > MAX_CHARS:
        raise HTTPException(413, f"text longer than {MAX_CHARS} characters; split it into sentences")
    from nuru.frontend import prepare
    text, warnings = prepare(body.text, vs[body.voice]["language"])
    tts = model_for(body.voice)
    wavs, sr = tts.generate_custom_voice(text=text, speaker=body.voice, temperature=body.temperature)
    buf = io.BytesIO()
    sf.write(buf, wavs[0], sr, format="WAV", subtype="PCM_16")
    if body.format == "json":
        return {"voice": body.voice, "language": vs[body.voice]["language"], "sample_rate": sr, "warnings": warnings,
                "audio_base64": base64.b64encode(buf.getvalue()).decode()}
    headers = {"X-Nuru-Warnings": "; ".join(warnings)} if warnings else None
    return Response(buf.getvalue(), media_type="audio/wav", headers=headers)


from serve.text_api import router as _text_router  # noqa: E402

app.include_router(_text_router, dependencies=[Depends(auth)])

from serve.admin_api import router as _admin_router  # noqa: E402

app.include_router(_admin_router)


@app.get("/healthz")
def health():
    return {"ok": True, "voices": len(voices()), "device": DEVICE}
