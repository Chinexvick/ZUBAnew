"""Request guard for the Nuru API: applies Nuru Admin's App & API switches to every request.

Who may call (API clients are created in Nuru Admin → API clients; the engine only sees SHA-256 hashes):
    scope "internal"  the team / Zualingo backend: may use languages that are not live yet, ignores maintenance
    scope "app"       the Zualingo app: live languages only
    scope "public"    outside developers: refused while "Nuru API open to developers" is off
Break-glass: NURU_API_KEYS (env) still works and counts as "internal".

Switches applied: maintenance, app voice on/off, per-language live / voice on/off / default voice,
max text length (can only be lowered below the engine's hard limit), requests per minute per client,
show engine names. Hard limits in code always win over dashboard values.
"""
from __future__ import annotations

import hashlib
import hmac
import os
import threading
import time
from dataclasses import dataclass

from fastapi import Header, HTTPException

HARD_MAX_TEXT = 5000
HARD_MAX_SPEAK = int(os.getenv("NURU_MAX_CHARS", "600"))
_ENV_KEYS = {k.strip() for k in os.getenv("NURU_API_KEYS", "").split(",") if k.strip()}


@dataclass
class Client:
    id: str
    scope: str            # internal | app | public
    rate_limit: int | None = None


def _managed() -> bool:
    try:
        from nuru.platform.control import managed
        return managed()
    except Exception:
        return False


def _cfg() -> dict:
    """Dashboard config. When the engine is managed but no config can be loaded (not even the cache),
    this raises, so requests fail closed instead of running without the dashboard's rules."""
    if not _managed():
        return {}
    from nuru.platform.control import config
    try:
        return config()
    except Exception:
        raise HTTPException(503, "engine cannot read its settings right now")


def features() -> dict:
    return _cfg().get("features", {}) or {}


def lang_settings(code: str) -> dict:
    for l in _cfg().get("languages", []) or []:
        if l.get("code") == code:
            return l
    return {}


def _match_client(token: str) -> Client | None:
    if any(hmac.compare_digest(token, k) for k in _ENV_KEYS):
        return Client("env", "internal")
    h = hashlib.sha256(token.encode()).hexdigest()
    for c in _cfg().get("api_clients", []) or []:
        if hmac.compare_digest(h, str(c.get("hash", ""))):
            return Client(str(c.get("id")), c.get("scope", "app"), c.get("rate_limit"))
    return None


# ---- rate limiting: fixed one-minute windows per client --------------------------------------------
_hits: dict[str, tuple[int, int]] = {}
_hits_lock = threading.Lock()


def _rate_ok(client: Client) -> bool:
    lim = client.rate_limit or features().get("rate_limit_per_min") or 60
    lim = max(1, min(int(lim), 10000))
    win = int(time.time() // 60)
    with _hits_lock:
        w, n = _hits.get(client.id, (win, 0))
        n = n + 1 if w == win else 1
        _hits[client.id] = (win, n)
        if len(_hits) > 10000:
            for k in [k for k, (w2, _) in _hits.items() if w2 < win]:
                _hits.pop(k, None)
    return n <= lim


def client(authorization: str | None = Header(default=None)) -> Client:
    """FastAPI dependency: who is calling, and may they call right now?"""
    if not _managed() and not _ENV_KEYS:
        return Client("dev", "internal")              # local development, nothing configured
    token = (authorization or "").removeprefix("Bearer ").strip()
    c = _match_client(token) if token else None
    if c is None:
        raise HTTPException(401, "invalid API key")
    f = features()
    if c.scope == "public" and not f.get("api_public", False):
        raise HTTPException(403, "The Nuru API is not available to the public yet")
    if f.get("maintenance") and c.scope != "internal":
        raise HTTPException(503, "Nuru is under maintenance. Please try again soon.")
    if not _rate_ok(c):
        raise HTTPException(429, "too many requests; slow down")
    return c


def max_text(kind: str = "text") -> int:
    hard = HARD_MAX_SPEAK if kind == "speak" else HARD_MAX_TEXT
    v = features().get("max_text_chars")
    return min(hard, int(v)) if isinstance(v, (int, float)) and v >= 1 else hard


def check_language(c: Client, code: str, voice: bool = False) -> None:
    """Languages must be switched live (except for internal clients); voice must be on."""
    if not _managed():
        return
    ls = lang_settings(code)
    if c.scope != "internal" and not ls.get("live"):
        raise HTTPException(403, f"language '{code}' is not live yet")
    if voice:
        if not features().get("app_voice", True) and c.scope != "internal":
            raise HTTPException(503, "Nuru voice is switched off right now")
        if ls and ls.get("voice_enabled") is False and c.scope != "internal":
            raise HTTPException(403, f"voice is switched off for '{code}'")


def default_voice(code: str) -> str | None:
    return lang_settings(code).get("default_voice")


def voice_temperature() -> float:
    v = features().get("voice_temperature", 0.8)
    return min(1.5, max(0.1, float(v))) if isinstance(v, (int, float)) else 0.8


def show_engine() -> bool:
    return bool(features().get("show_engine_names", False))
