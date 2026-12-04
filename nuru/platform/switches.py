"""Data and voice switches for the Control Room.

What the dashboard controls, live and without a redeploy:
  * the data policy:   commercial | open | all
  * per-source switches, e.g. NaijaVoices on even when the policy is 'open'
  * per-voice / per-model switches, e.g. a BibleTTS-trained voice off for a client that needs
    commercial-only output

How a decision is made (most specific wins):
  explicit switch for the voice/model  >  switch for any source it was trained on  >  data policy

Every change is appended to a SHA-384 hash-chained change log (local JSONL in development; in
production the same entries go to sec.audit_event), with who changed what and why. The AI uses
the switches immediately: voices/models that are switched off disappear from listings and the
router, and data builds skip switched-off sources.
"""
from __future__ import annotations

import json
import os
import threading
import time
from pathlib import Path

from .. import policy as _policy
from .crypto import canonical, sha384

_LOCK = threading.Lock()
_LISTENERS: list = []


def _path() -> Path:
    return Path(os.getenv("NURU_SETTINGS", Path.home() / ".nuru" / "switches.json"))


def _log_path() -> Path:
    return _path().with_name("switches.log.jsonl")


_CACHE: dict = {"key": None, "value": None}


def load() -> dict:
    """Current switches (cached until the file changes, so per-clip checks stay cheap)."""
    p = _path()
    if not p.exists():
        return {"policy": None, "sources": {}, "items": {}, "version": 0}
    st = p.stat()
    key = (str(p), st.st_mtime_ns, st.st_size)
    if _CACHE["key"] != key:
        _CACHE["key"], _CACHE["value"] = key, json.loads(p.read_text(encoding="utf-8"))
    return _CACHE["value"]


def _append_log(entry: dict):
    lp = _log_path()
    prev = "00"
    if lp.exists():
        lines = lp.read_text(encoding="utf-8").strip().splitlines()
        if lines:
            prev = json.loads(lines[-1])["hash"]
    entry = dict(entry, prev=prev)
    entry["hash"] = sha384(bytes.fromhex(prev) + canonical(entry)).hex()
    with open(lp, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry, ensure_ascii=False) + "\n")


def verify_log() -> int | None:
    """Index of the first tampered entry, or None if the change log is intact."""
    lp = _log_path()
    if not lp.exists():
        return None
    prev = "00"
    for i, line in enumerate(lp.read_text(encoding="utf-8").strip().splitlines()):
        e = json.loads(line)
        h = e.pop("hash")
        if e.get("prev") != prev or sha384(bytes.fromhex(prev) + canonical(e)).hex() != h:
            return i
        prev = h
    return None


def update(actor: str, reason: str, policy: str | None = None, sources: dict | None = None,
           items: dict | None = None) -> dict:
    """Apply a change from the dashboard. `sources`/`items` map name -> True (on), False (off) or
    None (back to following the policy)."""
    if not actor or not reason:
        raise ValueError("every switch change needs an actor and a reason")
    if policy is not None and policy not in _policy.LEVELS:
        raise ValueError(f"policy must be one of {sorted(_policy.LEVELS)}")
    with _LOCK:
        s = load()
        before = sha384(canonical(s)).hex()
        if policy is not None:
            s["policy"] = policy
        for key, changes in (("sources", sources), ("items", items)):
            for name, val in (changes or {}).items():
                if val is None:
                    s[key].pop(name, None)
                else:
                    s[key][name] = bool(val)
        s["version"] = s.get("version", 0) + 1
        s["updated_by"], s["updated_at"] = actor, time.time()
        p = _path()
        p.parent.mkdir(parents=True, exist_ok=True)
        tmp = p.with_suffix(".tmp")
        tmp.write_text(json.dumps(s, indent=1, ensure_ascii=False), encoding="utf-8")
        tmp.replace(p)
        _append_log({"at": s["updated_at"], "actor": actor, "reason": reason, "before": before,
                     "after": sha384(canonical(s)).hex(),
                     "change": {"policy": policy, "sources": sources or {}, "items": items or {}}})
    for fn in list(_LISTENERS):
        fn(s)
    return s


def on_change(fn):
    """Register a callback (e.g. clear model caches) run after every change."""
    _LISTENERS.append(fn)
    return fn


def effective_policy(explicit: str | None = None) -> str:
    if explicit:
        return _policy.current(explicit)
    return _policy.current(load().get("policy") or None)


def is_enabled(name: str, commercial: str | None, sources: list[str] | None = None,
               policy: str | None = None) -> tuple[bool, str]:
    """Decide for one voice/model/dataset. Returns (enabled, why) so the dashboard can show the reason."""
    s = load()
    if name in s.get("items", {}):
        on = s["items"][name]
        return on, f"switched {'on' if on else 'off'} manually"
    for src in sources or []:
        if src in s.get("sources", {}):
            on = s["sources"][src]
            return on, f"source '{src}' switched {'on' if on else 'off'}"
    pol = effective_policy(policy)
    on = _policy.allowed(commercial, pol)
    return on, f"policy '{pol}' {'includes' if on else 'excludes'} licence class '{commercial or 'review'}'"
