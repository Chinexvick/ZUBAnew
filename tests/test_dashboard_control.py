"""The dashboard can steer the engine but never weaken it."""
import asyncio
import json
import os

import pytest

from nuru.platform import control


@pytest.fixture
def dash(monkeypatch, tmp_path):
    """Pretend the engine is connected to Nuru Admin with this config."""
    cfg = {"policy": "open", "sources": {}, "items": {},
           "features": {"maintenance": False, "api_public": False, "app_voice": True, "rate_limit_per_min": 3, "max_text_chars": 100},
           "languages": [{"code": "yor", "live": True, "voice_enabled": True, "default_voice": None, "numbers": None},
                         {"code": "hau", "live": False, "voice_enabled": True, "default_voice": None, "numbers": "off"},
                         {"code": "swa", "live": True, "voice_enabled": False, "default_voice": None, "numbers": "reviewed"}],
           "models": [], "routing": {}, "engine": {}, "api_clients": []}
    monkeypatch.setenv("NURU_ADMIN_URL", "https://admin.example")
    monkeypatch.setenv("NURU_ENGINE_TOKEN", "nuru_eng_" + "x" * 43)
    monkeypatch.setenv("NURU_DASHBOARD_CACHE", str(tmp_path / "cache.json"))
    monkeypatch.setattr(control, "_STATE", {"config": cfg, "at": 1e18})
    return cfg


# ---- link security ------------------------------------------------------------------------------
def test_redirects_are_refused():
    h = control._NoRedirect()
    with pytest.raises(control.DashboardError):
        h.redirect_request(None, None, 302, "Found", {}, "https://evil.example/steal")


def test_keys_never_reach_training_processes(monkeypatch):
    monkeypatch.setenv("NAIJALINGO_API_KEY", "secret-1")
    monkeypatch.setenv("GEMINI_API_KEY", "secret-2")
    monkeypatch.setenv("HF_TOKEN", "hf-ok")
    env = control.child_env()
    assert "NAIJALINGO_API_KEY" not in env and "GEMINI_API_KEY" not in env and env["HF_TOKEN"] == "hf-ok"


def test_unknown_key_names_are_ignored(monkeypatch, tmp_path):
    monkeypatch.setenv("NURU_ADMIN_URL", "https://admin.example")
    monkeypatch.setenv("NURU_ENGINE_TOKEN", "nuru_eng_" + "x" * 43)
    monkeypatch.setenv("NURU_DASHBOARD_CACHE", str(tmp_path / "c.json"))
    monkeypatch.setenv("NURU_SETTINGS", str(tmp_path / "sw.json"))
    monkeypatch.setattr(control, "_call", lambda *a, **k: {"policy": "open", "sources": {}, "items": {},
                                                           "keys": {"PATH": "/evil", "LD_PRELOAD": "x.so", "SUNBIRD_API_KEY": "good-key-123"}})
    control.sync()
    assert os.environ.get("PATH") != "/evil" and "LD_PRELOAD" not in os.environ
    assert os.environ["SUNBIRD_API_KEY"] == "good-key-123"
    assert "good-key-123" not in (tmp_path / "c.json").read_text()      # keys never cached on disk


def test_dashboard_down_keeps_last_good_config(monkeypatch, tmp_path):
    monkeypatch.setenv("NURU_ADMIN_URL", "https://admin.example")
    monkeypatch.setenv("NURU_ENGINE_TOKEN", "nuru_eng_" + "x" * 43)
    monkeypatch.setenv("NURU_DASHBOARD_CACHE", str(tmp_path / "c.json"))
    monkeypatch.setenv("NURU_SETTINGS", str(tmp_path / "sw.json"))
    monkeypatch.setattr(control, "_call", lambda *a, **k: {"policy": "commercial", "sources": {"naijavoices": False}, "items": {}})
    control.sync()
    def down(*a, **k):
        raise control.DashboardError("unreachable")
    monkeypatch.setattr(control, "_call", down)
    cfg = control.sync()
    assert cfg["policy"] == "commercial" and cfg["sources"] == {"naijavoices": False} and "_stale" in cfg


def test_policy_ceiling_caps_the_dashboard(monkeypatch, tmp_path):
    monkeypatch.setenv("NURU_ADMIN_URL", "https://admin.example")
    monkeypatch.setenv("NURU_ENGINE_TOKEN", "nuru_eng_" + "x" * 43)
    monkeypatch.setenv("NURU_DASHBOARD_CACHE", str(tmp_path / "c.json"))
    monkeypatch.setenv("NURU_SETTINGS", str(tmp_path / "sw.json"))
    monkeypatch.setenv("NURU_POLICY_CEILING", "open")
    monkeypatch.setattr(control, "_call", lambda *a, **k: {"policy": "all", "sources": {}, "items": {}})
    cfg = control.sync()
    assert cfg["policy"] == "open" and "capped" in cfg["_warning"]


def test_job_settings_are_validated():
    assert control.validate_job({"kind": "restore", "language": "yor", "params": {"epochs": 5}}) == {"epochs": 5}
    for bad in [{"kind": "voice", "language": "twi", "params": {"speaker": "$(rm -rf /)"}},
                {"kind": "voice", "language": "twi", "params": {"epochs": 10_000}},
                {"kind": "voice", "language": "twi", "params": {"init_model": "attacker/model"}},
                {"kind": "shell", "language": "twi"},
                {"kind": "voice", "language": "../etc"}]:
        with pytest.raises(ValueError):
            control.validate_job(bad)


# ---- the engine obeys ---------------------------------------------------------------------------
def test_qc_rules_follow_dashboard_but_stay_in_bounds(dash):
    from nuru import config
    dash["engine"] = {"qc": {"min_snr_db": 30, "min_bandwidth_hz": 99999, "loudness_lufs": "loud"}}
    q = config.qc()
    assert q["min_snr_db"] == 30 and q["min_bandwidth_hz"] == 12000 and q["loudness_lufs"] == -23.0


def test_uploads_can_only_be_tightened(dash):
    from nuru.platform import quarantine
    dash["engine"] = {"uploads": {"max_mb": 99999, "formats": ["wav", "exe"], "max_hours": 1}}
    mb, dur, fmts = quarantine.upload_limits()
    assert mb == quarantine.MAX_BYTES and dur == 3600 and fmts == {"wav"}


def test_number_reading_modes(dash):
    from nuru.lang import numbers
    assert numbers.available("hau", reviewed_only=False) is False          # off in the dashboard
    assert numbers.available("swa") is True                                # reviewed in the dashboard
    assert numbers.verbalise("watu 3", "swa")[1] is True


def test_router_uses_dashboard_order():
    from nuru.platform.router import Engine, Router

    async def a(req):
        return {"output": "nuru", "confidence": 0.99}

    async def b(req):
        return {"output": "provider", "confidence": 0.99}
    es = [Engine("nuru-voice-x", {"tts"}, {"yor": 0.9}, a), Engine("9jalingo-tts", {"tts"}, {"yor": 0.95}, b, external=True)]
    r = Router(es)
    assert asyncio.run(r.route("tts", {"language": "yor"}, mode="fast", order=["9jalingo", "nuru"])).output == "provider"
    assert asyncio.run(r.route("tts", {"language": "yor"}, mode="fast", order=["nuru"])).output == "nuru"


def test_detect_reliability_threshold(dash):
    from nuru import engine
    if engine.langid() is None:
        pytest.skip("langid model not installed")
    dash["engine"] = {"text": {"detect_min_words": 5, "detect_min_letters": 8}}
    assert engine.detect("bawo ni o se wa", 1)[0]["reliable"] is True
    assert engine.detect("bawo ni", 1)[0]["reliable"] is False


def test_rejected_models_are_not_used(dash):
    from nuru import engine
    if not engine._restore_candidates("yor"):
        pytest.skip("no restorer installed")
    dash["models"] = [{"name": "restore-v1/yor", "status": "rejected"}, {"name": "restore-v1-wiki/yor", "status": "rejected"}]
    assert engine._restore_candidates("yor") == []


# ---- API guard ----------------------------------------------------------------------------------
def test_api_guard(dash, monkeypatch):
    import hashlib
    from fastapi import HTTPException
    from serve import guard
    key_app, key_pub, key_int = "nuru_live_app", "nuru_live_pub", "nuru_live_int"
    dash["api_clients"] = [{"id": "1", "hash": hashlib.sha256(key_app.encode()).hexdigest(), "scope": "app"},
                           {"id": "2", "hash": hashlib.sha256(key_pub.encode()).hexdigest(), "scope": "public"},
                           {"id": "3", "hash": hashlib.sha256(key_int.encode()).hexdigest(), "scope": "internal", "rate_limit": 100}]
    guard._hits.clear()

    def code(tok):
        try:
            guard.client(f"Bearer {tok}")
            return 200
        except HTTPException as e:
            return e.status_code
    assert code("wrong") == 401
    assert code(key_pub) == 403                                    # public API off
    assert code(key_app) == 200
    c = guard.client(f"Bearer {key_app}")
    with pytest.raises(HTTPException):                             # hau not live
        guard.check_language(c, "hau")
    with pytest.raises(HTTPException):                             # swa voice off
        guard.check_language(c, "swa", voice=True)
    guard.check_language(guard.client(f"Bearer {key_int}"), "hau")  # internal may test non-live languages
    assert code(key_app) == 200                                    # 3rd request this minute
    assert code(key_app) == 429                                    # 4th: over the limit of 3 per minute
    dash["features"]["maintenance"] = True
    assert code(key_int) == 200 and code(key_app) in (503, 429)
    assert guard.max_text() == 100 and guard.max_text("speak") <= guard.HARD_MAX_SPEAK


def test_guard_fails_closed_without_settings(monkeypatch):
    from fastapi import HTTPException
    from serve import guard
    monkeypatch.setenv("NURU_ADMIN_URL", "https://admin.example")
    monkeypatch.setenv("NURU_ENGINE_TOKEN", "nuru_eng_" + "x" * 43)
    monkeypatch.setattr(control, "_STATE", {"config": None, "at": 0})

    def boom(*a, **k):
        raise control.DashboardError("down, and no cache")
    monkeypatch.setattr(control, "sync", boom)
    with pytest.raises(HTTPException) as e:
        guard.client("Bearer anything")
    assert e.value.status_code in (401, 503)


def test_local_admin_api_is_read_only_when_managed(dash, monkeypatch):
    from fastapi import HTTPException
    from serve import admin_api
    monkeypatch.setenv("NURU_ADMIN_KEYS", "k1")
    with pytest.raises(HTTPException) as e:
        admin_api.put_switches(admin_api.SwitchIn(reason="testing it", actor="me", policy="all"), authorization="Bearer k1")
    assert e.value.status_code == 409
