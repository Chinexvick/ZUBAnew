"""Control Room endpoints for the data and voice switches (admin keys only, separate from API keys).

GET /v1/admin/switches          policy, every source and voice/model with on/off and the reason
PUT /v1/admin/switches          {"policy"?, "sources"?: {name: true|false|null}, "items"?: {...}, "reason"}
GET /v1/admin/switches/log      the hash-chained change log and whether it is intact

Admin keys: NURU_ADMIN_KEYS (comma-separated, store in the secrets manager). Every change records
who made it and why, and takes effect on the next request.
"""
from __future__ import annotations

import hashlib
import hmac
import os

from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel, Field

from nuru.platform import switches

router = APIRouter(prefix="/v1/admin")

# datasets the dashboard can switch, with their licence class (from configs/speech/sources.yaml + text)
DATASETS = {
    "google/smol": ("text", "yes"), "wikimedia/wikipedia": ("text", "review"),
    "waxal_tts": ("speech", "per-language"), "waxal_asr": ("speech", "per-language"),
    "omnilingual": ("speech", "yes"), "fleurs": ("speech", "yes"), "kallaama": ("speech", "yes"),
    "bibletts": ("speech", "review"), "openslr_86": ("speech", "review"), "openslr_32": ("speech", "review"),
    "naijavoices": ("speech", "no"), "voiceafrica": ("speech", "no"), "anv_za": ("speech", "yes"),
    "anv_nigeria": ("speech", "review"), "common_voice": ("speech", "yes"),
    "9jalingo": ("provider", "yes"),   # external TTS API (Yoruba, Igbo, Hausa, Pidgin); needs NAIJALINGO_API_KEY
}


def _admin(authorization: str | None):
    keys = [k.strip() for k in os.getenv("NURU_ADMIN_KEYS", "").split(",") if k.strip()]
    token = (authorization or "").removeprefix("Bearer ").strip()
    if not keys or not any(hmac.compare_digest(hashlib.sha256(token.encode()).digest(),
                                               hashlib.sha256(k.encode()).digest()) for k in keys):
        raise HTTPException(401, "admin key required")
    return token[:10] + "…"


class SwitchIn(BaseModel):
    policy: str | None = Field(default=None, pattern="^(commercial|open|all)$")
    sources: dict[str, bool | None] | None = None
    items: dict[str, bool | None] | None = None
    reason: str = Field(min_length=3, max_length=500)
    actor: str = Field(min_length=2, max_length=120)


def _state():
    s = switches.load()
    pol = switches.effective_policy()
    srcs = []
    for name, (kind, com) in DATASETS.items():
        on, why = switches.is_enabled(name, None if com == "per-language" else com, [name])
        srcs.append({"name": name, "kind": kind, "licence_class": com, "enabled": on, "why": why,
                     "manual": name in s.get("sources", {})})
    items = []
    try:
        from serve.app import all_voices
        for v in all_voices().values():
            items.append({"name": f"voice:{v['voice']}", "kind": "voice", "language": v["language"],
                          "licence_class": v["commercial"], "enabled": v["enabled"], "why": v["why"]})
    except Exception:
        pass
    from nuru import engine
    for d in sorted(engine.models_dir().glob("restore-v*")):
        if not d.is_dir():
            continue
        for m in sorted(p for p in d.iterdir() if (p / "meta.json").exists()):
            cls = "review" if d.name.endswith("-wiki") else "yes"
            srcs_m = ["google/smol"] + (["wikimedia/wikipedia"] if cls == "review" else [])
            on, why = switches.is_enabled(f"{d.name}/{m.name}", cls, srcs_m)
            items.append({"name": f"{d.name}/{m.name}", "kind": "restorer", "language": m.name,
                          "licence_class": cls, "enabled": on, "why": why})
    return {"policy": pol, "version": s.get("version", 0), "updated_by": s.get("updated_by"),
            "sources": srcs, "items": items}


@router.get("/switches")
def get_switches(authorization: str | None = Header(default=None)):
    _admin(authorization)
    return _state()


@router.put("/switches")
def put_switches(body: SwitchIn, authorization: str | None = Header(default=None)):
    key = _admin(authorization)
    from nuru.platform.control import managed
    if managed():   # one source of truth: a second place to flip switches would be a way around the dashboard
        raise HTTPException(409, "switches are managed by Nuru Admin; change them there")
    switches.update(actor=f"{body.actor} ({key})", reason=body.reason, policy=body.policy,
                    sources=body.sources, items=body.items)
    return _state()


@router.get("/switches/log")
def switch_log(authorization: str | None = Header(default=None)):
    _admin(authorization)
    lp = switches._log_path()
    import json
    entries = [json.loads(l) for l in lp.read_text(encoding="utf-8").splitlines()] if lp.exists() else []
    return {"intact": switches.verify_log() is None, "entries": entries[-200:]}
