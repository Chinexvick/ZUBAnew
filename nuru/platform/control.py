"""Connects a Nuru engine (Colab, a GPU server) to the Nuru Admin dashboard.

    from nuru.platform import control
    control.sync()          # pull policy, switches, routing, app switches (+ API keys if the token allows)
    control.run_worker()    # check in every minute, run queued jobs, report progress and results

Needs two settings (Colab Secrets or environment): NURU_ADMIN_URL and NURU_ENGINE_TOKEN.
The token is sent only to NURU_ADMIN_URL over HTTPS, never logged. Provider API keys go into
os.environ for this process only; they are never written to disk or printed.

Safety rules (the dashboard can steer the engine, never weaken it):
  * HTTPS only (http only for localhost); redirects are refused, so the token never leaves NURU_ADMIN_URL
  * if the dashboard is unreachable the engine keeps its last good config (cached on disk, without keys)
    and never loosens anything
  * NURU_POLICY_CEILING (optional, set on the engine) caps the data policy the dashboard may choose
  * provider keys: only known names are accepted; child processes (training) never receive them,
    except HF_TOKEN for downloading gated datasets
  * job settings are validated here against fixed ranges and name patterns before any command runs
  * release gates in the engine's own database still need signatures and two approvers

What the dashboard controls here:
  * data policy + source/voice/provider switches -> nuru.platform.switches (local mirror)
  * routing (modes, deadlines, engine order)     -> routing() for the router
  * app switches (maintenance, voice, limits…)   -> features()
  * training jobs                                -> run_worker() runs them and reports back
  * native review                                -> upload_review_items() after training/eval
"""
from __future__ import annotations

import base64
import json
import os
import platform
import shlex
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path

from . import switches

VERSION = "1.0"
_STATE: dict = {"config": None, "at": 0.0}
ROOT = Path(__file__).resolve().parents[2]          # repo root (nuru-voice)


class DashboardError(RuntimeError):
    pass


def _settings() -> tuple[str, str]:
    url = os.environ.get("NURU_ADMIN_URL", "").rstrip("/")
    tok = os.environ.get("NURU_ENGINE_TOKEN", "")
    if not url or not tok:
        try:  # Colab Secrets
            from google.colab import userdata  # type: ignore
            url = url or (userdata.get("NURU_ADMIN_URL") or "").rstrip("/")
            tok = tok or userdata.get("NURU_ENGINE_TOKEN") or ""
        except Exception:
            pass
    if not url.startswith("https://") and not url.startswith("http://localhost"):
        raise DashboardError("Set NURU_ADMIN_URL (https://…) and NURU_ENGINE_TOKEN first")
    if not tok.startswith("nuru_eng_"):
        raise DashboardError("NURU_ENGINE_TOKEN is missing or not an engine token")
    return url, tok


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):  # never follow: it could carry the token away
        raise DashboardError(f"dashboard tried to redirect ({code}); refusing")


_OPENER = urllib.request.build_opener(_NoRedirect)
KEY_NAMES = {"NAIJALINGO_API_KEY", "VULAVULA_TOKEN", "SUNBIRD_API_KEY", "GOOGLE_SPEECH_API_KEY", "HF_TOKEN",
             "GEMINI_API_KEY", "ELEVENLABS_API_KEY"}
_SUBPROCESS_KEYS = {"HF_TOKEN"}
_LEVEL = {"commercial": 0, "open": 1, "all": 2}


def managed() -> bool:
    """True when this engine is connected to Nuru Admin (dashboard is the source of truth)."""
    try:
        _settings()
        return True
    except DashboardError:
        return False


def _cache_path() -> Path:
    return Path(os.environ.get("NURU_DASHBOARD_CACHE", Path.home() / ".nuru" / "dashboard_config.json"))


def _ceiling(policy: str | None) -> tuple[str | None, str]:
    cap = (os.environ.get("NURU_POLICY_CEILING") or "").lower()
    if policy and cap in _LEVEL and _LEVEL.get(policy, 2) > _LEVEL[cap]:
        return cap, f"dashboard asked for policy '{policy}' but this engine is capped at '{cap}'"
    return policy, ""


def _call(method: str, action: str, body: dict | None = None, timeout: float = 30) -> dict:
    url, tok = _settings()
    req = urllib.request.Request(f"{url}/api/engine?action={action}", method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Authorization": f"Bearer {tok}", "Content-Type": "application/json",
                                          "User-Agent": f"nuru-engine/{VERSION}"})
    try:
        with _OPENER.open(req, timeout=timeout) as r:
            return json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        try:
            msg = json.loads(e.read()).get("error", "")
        except Exception:
            msg = ""
        if e.code == 409 and msg == "cancelled":
            raise JobCancelled() from None
        raise DashboardError(f"dashboard said {e.code}: {msg or e.reason}") from None


# ------------------------------------------------------------------------------------------------
# config
# ------------------------------------------------------------------------------------------------
def sync(apply_keys: bool = True) -> dict:
    """Pull the live config and apply it locally. On any failure, keep the last good config."""
    try:
        cfg = _call("GET", "config")
    except Exception as e:
        cached = _load_cache()
        if cached is None:
            raise
        cached["_stale"] = f"dashboard unreachable ({type(e).__name__}); using config from {cached.get('_at', '?')}"
        _STATE["config"], _STATE["at"] = cached, time.time()
        return cached
    keys = cfg.pop("keys", None) or {}
    if apply_keys:
        for k, v in keys.items():
            if k in KEY_NAMES and isinstance(v, str) and 8 <= len(v) <= 4000:
                os.environ[k] = v                  # this process only; see child_env()
    cfg["policy"], warn = _ceiling(cfg.get("policy"))
    if warn:
        cfg["_warning"] = warn
    # mirror switches into the engine's local switch file (what every pipeline already reads)
    cur = switches.load()
    want = {"policy": cfg.get("policy"), "sources": cfg.get("sources", {}), "items": cfg.get("items", {})}
    if (cur.get("policy"), cur.get("sources"), cur.get("items")) != (want["policy"], want["sources"], want["items"]):
        drop_s = {k: None for k in cur.get("sources", {}) if k not in want["sources"]}
        drop_i = {k: None for k in cur.get("items", {}) if k not in want["items"]}
        switches.update("dashboard", "synced from Nuru Admin", policy=want["policy"],
                        sources={**drop_s, **want["sources"]}, items={**drop_i, **want["items"]})
    _save_cache(cfg)
    _STATE["config"], _STATE["at"] = cfg, time.time()
    return cfg


def _save_cache(cfg: dict) -> None:
    p = _cache_path()
    try:
        p.parent.mkdir(parents=True, exist_ok=True)
        tmp = p.with_suffix(".tmp")
        tmp.write_text(json.dumps({**cfg, "_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}))
        os.chmod(tmp, 0o600)
        tmp.replace(p)
    except OSError:
        pass


def _load_cache() -> dict | None:
    try:
        return json.loads(_cache_path().read_text())
    except Exception:
        return None


def child_env() -> dict:
    """Environment for training subprocesses: provider keys removed (HF_TOKEN kept for gated data)."""
    return {k: v for k, v in os.environ.items() if k not in KEY_NAMES or k in _SUBPROCESS_KEYS}


def setting(path: str, default=None):
    """Dashboard setting by dotted path, e.g. setting('engine.qc.min_snr_db', 25). Falls back to default
    when the engine is not connected or the dashboard has no value."""
    if not managed():
        return default
    try:
        cur = config()
    except Exception:
        return default
    for part in path.split("."):
        if not isinstance(cur, dict) or part not in cur:
            return default
        cur = cur[part]
    return cur


def config(max_age: float = 60) -> dict:
    if not _STATE["config"] or time.time() - _STATE["at"] > max_age:
        sync()
    return _STATE["config"]


def features() -> dict:
    return config().get("features", {})


def routing() -> dict:
    return config().get("routing", {})


def live_languages() -> list[str]:
    return [l["code"] for l in config().get("languages", []) if l.get("live")]


# ------------------------------------------------------------------------------------------------
# results back to the dashboard
# ------------------------------------------------------------------------------------------------
def heartbeat(note: str = "") -> None:
    gpu = ""
    try:
        import torch  # noqa
        if torch.cuda.is_available():
            gpu = torch.cuda.get_device_name(0)
    except Exception:
        pass
    cfg = _STATE.get("config") or {}
    _call("POST", "heartbeat", {"version": VERSION, "gpu": gpu or "CPU", "host": platform.node()[:60],
                                "note": (cfg.get("_warning") or cfg.get("_stale") or note)[:200], "security": posture()})


def posture() -> dict:
    """What protects this engine right now (shown on the dashboard's Engine connection page)."""
    out = {"policy_ceiling": os.environ.get("NURU_POLICY_CEILING") or None, "redirects": "refused",
           "keys_loaded": sorted(k for k in KEY_NAMES if os.environ.get(k)), "keys_to_children": sorted(_SUBPROCESS_KEYS),
           "local_admin_api": "read-only (managed by Nuru Admin)"}
    try:
        from .crypto import INVENTORY
        import ssl
        out["crypto"] = [{"use": t[0], "algorithms": list(t[2]), "mode": t[3]} for t in INVENTORY]
        out["openssl"] = ssl.OPENSSL_VERSION
    except Exception as e:
        out["crypto"] = f"unavailable ({type(e).__name__})"
    return out


def report_gates(model: str, results: list) -> None:
    """Send engine-computed gate results (GateResult or dict) for a model to the dashboard."""
    items = [r.to_dict() if hasattr(r, "to_dict") else r for r in results]
    _call("POST", "gates", {"model": model, "results": items})


def upload_review_items(items: list[dict]) -> int:
    """items: {kind: restore|voice|clip|translation, language, model?, voice?, prompt, output, reference?,
    audio_path? (wav/mp3, encoded to mp3 here), needed?}"""
    added = 0
    for i in range(0, len(items), 20):
        batch = []
        for it in items[i:i + 20]:
            it = dict(it)
            ap = it.pop("audio_path", None)
            if ap:
                it["audio_b64"], it["audio_mime"] = _mp3_b64(ap), "audio/mpeg"
            batch.append(it)
        added += _call("POST", "review-items", {"items": batch}, timeout=120).get("added", 0)
    return added


def register_model(name: str, task: str, language: str, metric: str, value: float | None, sources: list[str],
                   version: str = "v1", metrics: dict | None = None) -> None:
    _call("POST", "model", {"name": name, "task": task, "language": language, "metric": metric, "value": value,
                            "sources": sources, "version": version, "metrics": metrics or {}})


def register_voice(name: str, language: str, speaker: str, source: str, licence: str, minutes: float,
                   status: str = "trained", sample_path: str | None = None, metrics: dict | None = None) -> None:
    body = {"name": name, "language": language, "speaker": speaker, "source": source, "licence": licence,
            "minutes": minutes, "status": status, "metrics": metrics or {}}
    if sample_path:
        body["sample_b64"], body["sample_mime"] = _mp3_b64(sample_path), "audio/mpeg"
    _call("POST", "voice", body, timeout=120)


def _mp3_b64(path: str) -> str:
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", "24000", "-b:a", "48k", "-f", "mp3", "-"],
                         capture_output=True, check=True).stdout
    return base64.b64encode(out).decode()


# ------------------------------------------------------------------------------------------------
# worker
# ------------------------------------------------------------------------------------------------
class JobCancelled(Exception):
    pass


import re as _re

_NAME = _re.compile(r"^[A-Za-z0-9_.-]{1,80}$")
_LANG = _re.compile(r"^[a-z]{2,3}$")
# allowed settings per job kind: name -> (type, min, max) or (str, pattern) or (choice, {...})
_PARAMS = {
    "voice": {"voice": ("name",), "speaker": ("name",), "epochs": (int, 1, 60), "adapt": (bool,), "adapt_epochs": (int, 1, 10),
              "batch": (int, 1, 32), "accum": (int, 1, 64), "review_samples": (int, 0, 50),
              "optim": ("choice", {"adamw", "adamw8bit"}), "precision": ("choice", {"bf16", "fp16", "fp32"})},
    "restore": {"epochs": (int, 1, 100), "review_samples": (int, 0, 100)},
    "eval": {"review_samples": (int, 1, 100)},
    "langid": {"epochs": (int, 1, 50)},
    "asr": {"limit": (int, 10, 5000)},
    "translate": {"epochs": (int, 1, 20)},
    "data": {},
}


def validate_job(job: dict) -> dict:
    """Refuse anything the engine does not expect, before a single command runs."""
    kind, lang = job.get("kind"), job.get("language")
    if kind not in _PARAMS:
        raise ValueError(f"unknown job kind {kind!r}")
    if lang is not None and not _LANG.match(str(lang)):
        raise ValueError("bad language code")
    if kind not in {"langid"} and not lang:
        raise ValueError("this job needs a language")
    clean = {}
    for k, v in (job.get("params") or {}).items():
        spec = _PARAMS[kind].get(k)
        if spec is None:
            raise ValueError(f"setting {k!r} is not allowed for {kind} jobs")
        t = spec[0]
        if t == "name":
            if not isinstance(v, str) or not _NAME.match(v):
                raise ValueError(f"{k} must be a plain name")
        elif t == "choice":
            if v not in spec[1]:
                raise ValueError(f"{k} must be one of {sorted(spec[1])}")
        elif t is bool:
            if not isinstance(v, bool):
                raise ValueError(f"{k} must be true or false")
        elif t is int:
            if isinstance(v, bool) or not isinstance(v, (int, float)) or int(v) != v or not spec[1] <= v <= spec[2]:
                raise ValueError(f"{k} must be a whole number {spec[1]}–{spec[2]}")
            v = int(v)
        clean[k] = v
    return clean


def training_defaults() -> dict:
    """Voice training defaults: configs/voices.yaml, overridden by the dashboard's Engine settings."""
    from .. import config as _cfg
    base = _cfg.load("voices")
    d = {"base_model": base.get("base_model"), **base.get("defaults", {})}
    over = setting("engine.training", {}) or {}
    for k in ("batch_size", "grad_accum", "epochs", "warmup_steps", "eval_every_steps", "max_audio_sec", "adapt_epochs"):
        if isinstance(over.get(k), (int, float)) and not isinstance(over.get(k), bool):
            d[k] = int(over[k])
    if isinstance(over.get("lr"), (int, float)) and 1e-6 <= over["lr"] <= 1e-3:
        d["lr"] = float(over["lr"])
    if over.get("base_model") in ALLOWED_BASES:
        d["base_model"] = over["base_model"]
    d["adapt"] = bool(over.get("adapt", True))
    return d


ALLOWED_BASES = {"Qwen/Qwen3-TTS-12Hz-1.7B-Base", "Qwen/Qwen3-TTS-12Hz-0.6B-Base"}


class Job:
    def __init__(self, j: dict):
        self.id, self.kind, self.language, self.title = j["id"], j["kind"], j.get("language"), j["title"]
        self.params = j.get("params") or {}
        self._buf: list[str] = []
        self._last = 0.0

    def log(self, line: str, progress: float | None = None, force: bool = False):
        print(line, flush=True)
        self._buf.append(line[-500:])
        if force or progress is not None or time.time() - self._last > 20 or len(self._buf) > 40:
            _call("POST", "job-update", {"id": self.id, "log": "\n".join(self._buf)[-3900:], "progress": progress})
            self._buf, self._last = [], time.time()

    def finish(self, ok: bool, metrics: dict | None = None, msg: str = ""):
        if msg:
            self._buf.append(msg)
        _call("POST", "job-update", {"id": self.id, "status": "done" if ok else "failed", "progress": 1 if ok else None,
                                     "log": "\n".join(self._buf)[-3900:], "metrics": metrics or {}})

    def run(self, cmd: list[str] | str, progress: tuple[float, float] = (0, 1), cwd: Path = ROOT):
        """Run a step, streaming its output into the job log; stops if the job is cancelled."""
        args = shlex.split(cmd) if isinstance(cmd, str) else cmd
        self.log(f"$ {' '.join(args)[:300]}", progress[0], force=True)
        p = subprocess.Popen(args, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1,
                             env=child_env())
        try:
            for line in p.stdout:  # type: ignore[union-attr]
                self.log(line.rstrip())
        except JobCancelled:
            p.kill()
            raise
        if p.wait() != 0:
            raise RuntimeError(f"step failed (exit {p.returncode}): {' '.join(args)[:200]}")
        self.log("step done", progress[1], force=True)


def _work() -> Path:
    w = Path(os.environ.get("NURU_WORK", "/content/drive/MyDrive/nuru" if Path("/content").exists() else ROOT.parent / "work"))
    w.mkdir(parents=True, exist_ok=True)
    return w


def _py() -> str:
    return sys.executable


# ---- handlers: each runs real training scripts from this repo ----------------------------------
def _job_voice(j: Job) -> dict:
    lang, W = j.language, _work()
    data = W / "data" / f"build_{lang}"
    pol = config().get("policy") or "open"
    plan = json.loads(subprocess.run([_py(), "-m", "nuru.speech.plan", lang, "--json", "--policy", pol], cwd=ROOT,
                                     capture_output=True, text=True, check=True, env=child_env()).stdout)
    srcs = [p["src"] for p in plan if not p["src"].startswith("omni:")]
    if not srcs:
        raise RuntimeError(f"no allowed speech sources for {lang} under policy '{pol}' (check Data sources switches)")
    j.log(f"sources: {', '.join(srcs)}", 0.02, force=True)
    j.run([_py(), "-m", "nuru.cli", "build", *sum([["--src", s] for s in srcs], []), "--policy", pol, "--split", "train",
           "--out", str(data), "--cache", str(W / "raw"), "--workers", "8"], (0.02, 0.2))
    voices = sorted((data / "voices").glob("*/voice.json"), key=lambda p: -json.loads(p.read_text())["minutes"])
    want = j.params.get("voice") or j.params.get("speaker")
    vj = next((p for p in voices if want and want in (p.parent.name, json.loads(p.read_text()).get("speaker"))), voices[0] if voices else None)
    if not vj:
        raise RuntimeError("no clean speaker found in the data")
    v = json.loads(vj.read_text())
    vdir, name = vj.parent, vj.parent.name
    j.log(f"voice: {name} ({v['minutes']} min, {v['licence']})", 0.22, force=True)
    td = training_defaults()
    base = td["base_model"]
    common = ["--batch-size", str(j.params.get("batch", td.get("batch_size", 2))), "--grad-accum", str(j.params.get("accum", td.get("grad_accum", 16))),
              "--optim", j.params.get("optim", "adamw8bit"), "--precision", j.params.get("precision", "bf16"), "--attn", "sdpa"]
    if j.params.get("adapt", td["adapt"]):
        j.run([_py(), "-m", "nuru.cli", "langset", "--out", str(data), "--lang", lang], (0.22, 0.25))
        lset = data / "langsets" / lang
        j.run([_py(), "training/prepare_codes.py", "--voice-dir", str(lset), "--device", "cuda:0"], (0.25, 0.3))
        adapted = W / "runs" / f"lang-{lang}"
        j.run(["accelerate", "launch", "training/train_voice.py", "--multi-speaker", "--voice-dir", str(lset), "--speaker-name",
               f"lang-{lang}", "--out", str(adapted), "--init-model", base, "--epochs", str(j.params.get("adapt_epochs", td.get("adapt_epochs", 2))), *common], (0.3, 0.55))
        base = str(adapted / "best")
    j.run([_py(), "training/prepare_codes.py", "--voice-dir", str(vdir), "--device", "cuda:0"], (0.55, 0.6))
    run = W / "runs" / name
    j.run(["accelerate", "launch", "training/train_voice.py", "--voice-dir", str(vdir), "--speaker-name", name, "--out", str(run),
           "--init-model", base, "--epochs", str(j.params.get("epochs", td.get("epochs", 8))),
           "--eval-every", str(td.get("eval_every_steps", 200)), *common], (0.6, 0.85))
    # samples for native review: the voice reads held-out sentences
    from qwen_tts import Qwen3TTSModel  # type: ignore
    import soundfile as sf  # type: ignore
    import torch  # type: ignore
    tts = Qwen3TTSModel.from_pretrained(str(run / "best"), device_map="cuda:0", dtype=torch.bfloat16)
    texts = [json.loads(l)["text"] for l in open(vdir / "val_raw.jsonl", encoding="utf-8")][: int(j.params.get("review_samples", 12))]
    items, sample = [], None
    for i, t in enumerate(texts):
        wavs, sr = tts.generate_custom_voice(text=t, speaker=name)
        out = run / f"review_{i:02d}.wav"
        sf.write(out, wavs[0], sr)
        sample = sample or out
        items.append({"kind": "voice", "language": lang, "voice": name, "model": f"tts/{name}", "prompt": "", "output": t, "audio_path": str(out)})
    j.log(f"generated {len(items)} review samples", 0.92, force=True)
    register_voice(name, lang, v.get("speaker", ""), v.get("source", ""), v.get("commercial", "review"), v["minutes"],
                   status="in_review", sample_path=str(sample) if sample else None, metrics={"train_clips": v.get("train_clips")})
    register_model(f"tts/{name}", "tts", lang, "Naturalness (MOS)", None, [v.get("source", "")])
    n = upload_review_items(items)
    return {"voice": name, "minutes": v["minutes"], "review_items": n}


def _job_restore(j: Job) -> dict:
    lang, W = j.language, _work()
    out = W / "models" / "restore-v1"
    j.run([_py(), "training/train_restore.py", "--corpus", str(Path(os.environ.get("NURU_TEXT", ROOT.parent / "data" / "text"))),
           "--out", str(out), "--langs", lang, "--epochs", str(j.params.get("epochs", 20)),
           "--kind", "lstm" if _has_gpu() else "conv"], (0.05, 0.8))
    m = json.loads((out / lang / "metrics.json").read_text())["nuru_restorer"]
    register_model(f"restore-v1/{lang}", "restore", lang, "Word accuracy", m["word_acc"], ["google/smol"], metrics=m)
    n = _upload_restore_checks(lang, f"restore-v1/{lang}", int(j.params.get("review_samples", 30)))
    return {"word_acc": m["word_acc"], "review_items": n}


def _job_eval(j: Job) -> dict:
    n = _upload_restore_checks(j.language, f"restore-v1/{j.language}", int(j.params.get("review_samples", 30)))
    return {"review_items": n}


def _job_langid(j: Job) -> dict:
    out = _work() / "models" / "langid-v3"
    j.run([_py(), "training/train_langid.py", "--corpus", str(ROOT.parent / "data" / "text"), "--out", str(out),
           "--epochs", str(j.params.get("epochs", 8))], (0.05, 0.9))
    m = json.loads((out / "metrics.json").read_text())["dev"]
    register_model("langid-v3", "detect", "multi", "Sentence accuracy", m["sentences"]["accuracy"], ["google/smol", "waxal_asr"], metrics=m)
    return {"accuracy": m["sentences"]["accuracy"]}


def _ensure_speech_build(j: Job, lang: str, span: tuple[float, float]) -> Path:
    W = _work()
    data = W / "data" / f"build_{lang}"
    if not (data / "clips.jsonl").exists():
        pol = config().get("policy") or "open"
        plan = json.loads(subprocess.run([_py(), "-m", "nuru.speech.plan", lang, "--json", "--policy", pol], cwd=ROOT,
                                         capture_output=True, text=True, check=True, env=child_env()).stdout)
        srcs = [p["src"] for p in plan]
        if not srcs:
            raise RuntimeError(f"no allowed speech sources for {lang} under policy '{pol}'")
        j.run([_py(), "-m", "nuru.cli", "build", *sum([["--src", s] for s in srcs], []), "--policy", pol, "--split", "train",
               "--out", str(data), "--cache", str(W / "raw"), "--workers", "8"], span)
    return data


def _job_asr(j: Job) -> dict:
    lang, W = j.language, _work()
    data = _ensure_speech_build(j, lang, (0.02, 0.4))
    out = W / "asr" / f"baseline-{lang}.json"
    j.run([_py(), "recipes/asr/baseline_omni.py", "--manifest", str(data / "clips.jsonl"), "--out", str(out),
           "--limit", str(j.params.get("limit", 300))], (0.4, 0.95))
    m = json.loads(out.read_text())["languages"].get(lang, {})
    m.pop("examples", None)
    register_model(f"asr-omni/{lang}", "asr", lang, "Word error rate", m.get("wer"), ["omnilingual"], metrics=m)
    return m


def _job_translate(j: Job) -> dict:
    lang, W = j.language, _work()
    out = W / "mt" / f"madlad-{lang}"
    j.run([_py(), "recipes/mt/finetune_madlad.py", "--corpus", str(ROOT.parent / "data" / "text"), "--langs", lang,
           "--out", str(out), "--epochs", str(j.params.get("epochs", 2))], (0.05, 0.95))
    m = json.loads((out / "metrics.json").read_text()).get("after", {}) if (out / "metrics.json").exists() else {}
    score = m.get(f"en->{lang}")
    register_model(f"mt-madlad/{lang}", "translate", lang, "chrF (en→xx)", score / 100 if isinstance(score, (int, float)) and score > 1 else score,
                   ["google/smol"], metrics=m)
    return m


def _job_data(j: Job) -> dict:
    W = _work()
    j.run([_py(), "-m", "nuru.corpus.build", "--out", str(W / "text"), "--sources", "smol", "--langs", j.language or "",
           "--cache", str(W / "raw")], (0.05, 0.95))
    return {}


HANDLERS = {"voice": _job_voice, "restore": _job_restore, "eval": _job_eval, "langid": _job_langid,
            "asr": _job_asr, "translate": _job_translate, "data": _job_data}


def _has_gpu() -> bool:
    try:
        import torch  # type: ignore
        return torch.cuda.is_available()
    except Exception:
        return False


def _upload_restore_checks(lang: str, model: str, n: int) -> int:
    """Run the restorer on held-out sentences and send its outputs to native review."""
    import random
    import unicodedata
    from .. import engine as te
    from ..lang.orthography import fold
    rows = [json.loads(l) for l in open(ROOT.parent / "data" / "text" / f"{lang}.jsonl", encoding="utf-8")]
    test = [r["text"] for r in rows if r.get("split") == "test" and 8 <= len(r["text"].split()) <= 22]
    random.Random(int(time.time())).shuffle(test)
    te.reload()
    items = []
    for ref in test:
        typed = fold(ref, lang).lower()
        got = te.restore(typed, lang)
        if got:
            items.append({"kind": "restore", "language": lang, "model": model, "prompt": typed,
                          "output": unicodedata.normalize("NFC", got), "reference": ref})
        if len(items) >= n:
            break
    return upload_review_items(items)


def run_worker(kinds: list[str] | None = None, once: bool = False, idle_s: int = 60) -> None:
    """Check in, pull config, take the next job, run it, repeat. Stop with Ctrl-C / interrupt the cell."""
    stop = threading.Event()

    def beat():
        while not stop.wait(60):
            try:
                heartbeat("working")
            except Exception:
                pass

    threading.Thread(target=beat, daemon=True).start()
    try:
        while True:
            sync()
            heartbeat("idle")
            job = _call("POST", "job-next", {"kinds": kinds} if kinds else {}).get("job")
            if not job:
                if once:
                    return
                time.sleep(idle_s)
                continue
            j = Job(job)
            j.log(f"▶ {j.title} (job #{j.id}) on {platform.node()[:40]}", 0.0, force=True)
            try:
                j.params = validate_job(job)
                if j.kind not in HANDLERS:
                    raise ValueError(f"this engine version cannot run {j.kind} jobs")
                metrics = HANDLERS[j.kind](j)
                j.finish(True, metrics, "✓ finished")
            except JobCancelled:
                print(f"job #{j.id} was cancelled from the dashboard")
            except Exception as e:  # report the failure, keep the worker alive
                try:
                    j.finish(False, {}, f"✗ {type(e).__name__}: {str(e)[:500]}")
                except Exception:
                    pass
            if once:
                return
    finally:
        stop.set()


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "sync":
        c = sync()
        print(json.dumps({k: v for k, v in c.items() if k != "keys"}, indent=1)[:4000])
    else:
        run_worker(once="--once" in sys.argv)
