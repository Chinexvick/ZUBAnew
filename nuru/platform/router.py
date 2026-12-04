"""Inference router: fast primary route, a second opinion only when it is worth it, never waiting
on a slow engine beyond the request's budget.

    mode fast           best engine for (task, language) only
    mode balanced       primary; if its confidence < threshold, ask the next engine within the deadline
    mode high_accuracy  primary + up to two others in parallel, then select by calibrated evidence

Selection is not a majority vote: each result is scored as confidence × the engine's measured
quality for that language (from the evaluation lab), and disagreement lowers the reported
confidence instead of being hidden. Every engine sits behind a circuit breaker; an open breaker
is skipped, so an outage costs nothing but a fallback.

Engines are anything with `name`, `tasks`, `quality` ({lang: 0..1}) and `async run(request)`
returning {"output": ..., "confidence": 0..1}. Nuru's own models and external providers use the
same interface; provider identity is internal unless the response asks for transparency.
"""
from __future__ import annotations

import asyncio
import time
from dataclasses import dataclass, field
from typing import Any, Awaitable, Callable


@dataclass
class Breaker:
    failures: int = 0
    opened_at: float = 0.0
    threshold: int = 3
    cooldown_s: float = 30.0

    def allow(self) -> bool:
        if self.failures < self.threshold:
            return True
        if time.monotonic() - self.opened_at >= self.cooldown_s:   # half-open: let one try through
            return True
        return False

    def record(self, ok: bool):
        if ok:
            self.failures = 0
        else:
            self.failures += 1
            if self.failures >= self.threshold:
                self.opened_at = time.monotonic()


@dataclass
class Engine:
    name: str
    tasks: set[str]
    quality: dict[str, float]                          # measured per language, 0..1
    run: Callable[[dict], Awaitable[dict]]
    external: bool = False
    cost: float = 0.0                                  # relative cost per call
    breaker: Breaker = field(default_factory=Breaker)

    def score(self, lang: str) -> float:
        return self.quality.get(lang, 0.0)


@dataclass
class RouteResult:
    output: Any
    confidence: float
    engine: str
    language: str
    mode: str
    latency_ms: int
    considered: list[dict]
    warnings: list[str]

    def public(self, transparent: bool = False) -> dict:
        d = {"output": self.output, "confidence": round(self.confidence, 4), "language": self.language,
             "mode": self.mode, "latency_ms": self.latency_ms, "warnings": self.warnings,
             "engine": self.engine if transparent else "nuru-router"}
        if transparent:
            d["considered"] = self.considered
        return d


class Router:
    def __init__(self, engines: list[Engine], second_opinion_below: float = 0.75, disagreement_penalty: float = 0.5,
                 primary_share: float = 0.6):
        self.engines = engines
        self.primary_share = primary_share
        self.second_opinion_below = second_opinion_below
        self.disagreement_penalty = disagreement_penalty

    def candidates(self, task: str, lang: str, order: list[str] | None = None) -> list[Engine]:
        es = [e for e in self.engines if task in e.tasks and e.score(lang) > 0 and e.breaker.allow()]
        if order:  # Nuru Admin → Routing: only the engines listed, in that order
            rank = {name: i for i, name in enumerate(order)}
            fam = lambda e: "nuru" if not e.external else e.name.split("-")[0]  # noqa: E731
            es = sorted((e for e in es if fam(e) in rank), key=lambda e: (rank[fam(e)], -e.score(lang)))
            return es
        # Nuru's own engines win ties; otherwise best measured quality first, cheaper first
        return sorted(es, key=lambda e: (-e.score(lang), e.external, e.cost))

    @classmethod
    def from_dashboard(cls, engines: list[Engine]) -> "Router":
        """Router with Nuru Admin's routing settings (falls back to built-in defaults)."""
        from .control import setting
        r = setting("routing", {}) or {}
        num = lambda k, d, lo, hi: min(hi, max(lo, float(r.get(k, d)))) if isinstance(r.get(k, d), (int, float)) else d  # noqa: E731
        router = cls(engines, second_opinion_below=num("second_opinion_below", 0.75, 0, 1),
                     disagreement_penalty=num("disagreement_penalty", 0.5, 0, 1), primary_share=num("primary_share", 0.6, 0.1, 0.95))
        for e in engines:
            e.breaker.threshold = int(num("breaker_failures", e.breaker.threshold, 1, 20))
            e.breaker.cooldown_s = num("breaker_cooldown_s", e.breaker.cooldown_s, 5, 3600)
        router.task_settings = {t: r[t] for t in ("detect", "restore", "tts") if isinstance(r.get(t), dict)}
        return router

    async def route_task(self, task: str, request: dict) -> "RouteResult":
        """route() with the dashboard's mode, time limit and engine order for this task."""
        t = getattr(self, "task_settings", {}).get(task, {})
        mode = t.get("mode") if t.get("mode") in {"fast", "balanced", "high_accuracy"} else "balanced"
        dl = t.get("deadline_ms") if isinstance(t.get("deadline_ms"), (int, float)) else 1500
        return await self.route(task, request, mode=mode, deadline_ms=int(min(60000, max(100, dl))),
                                order=t.get("order") if isinstance(t.get("order"), list) else None)

    async def _call(self, e: Engine, req: dict, timeout: float) -> dict:
        t0 = time.monotonic()
        try:
            out = await asyncio.wait_for(e.run(req), timeout=max(0.001, timeout))
            e.breaker.record(True)
            conf = float(out.get("confidence", 0.0))
            return {"engine": e.name, "ok": True, "output": out.get("output"), "confidence": conf,
                    "score": conf * e.score(req["language"]), "ms": int((time.monotonic() - t0) * 1000)}
        except asyncio.TimeoutError:
            e.breaker.record(False)
            return {"engine": e.name, "ok": False, "error": "timeout", "ms": int((time.monotonic() - t0) * 1000)}
        except Exception as ex:  # an engine failure must never take down the request
            e.breaker.record(False)
            return {"engine": e.name, "ok": False, "error": type(ex).__name__,
                    "ms": int((time.monotonic() - t0) * 1000)}

    async def route(self, task: str, request: dict, mode: str = "balanced", deadline_ms: int = 1500, order: list[str] | None = None,
                    same: Callable[[Any, Any], bool] | None = None) -> RouteResult:
        lang = request.get("language")
        t0 = time.monotonic()
        left = lambda: deadline_ms / 1000 - (time.monotonic() - t0)  # noqa: E731
        cands = self.candidates(task, lang, order)
        warnings: list[str] = []
        if not cands:
            return RouteResult(None, 0.0, "none", lang, mode, 0, [], [f"no healthy engine supports {task} for {lang}"])
        same = same or (lambda a, b: a == b)
        considered: list[dict] = []

        if mode == "high_accuracy":
            considered = list(await asyncio.gather(*(self._call(e, request, left()) for e in cands[:3])))
        else:
            # keep part of the budget for a fallback, so a hung primary cannot sink the request
            primary_budget = left() * (self.primary_share if len(cands) > 1 else 1.0)
            first = await self._call(cands[0], request, primary_budget)
            considered.append(first)
            need_more = (not first["ok"]) or (mode == "balanced" and first["confidence"] < self.second_opinion_below)
            for e in cands[1:]:
                if not need_more or left() <= 0.02:
                    break
                r = await self._call(e, request, left())
                considered.append(r)
                ok = [c for c in considered if c["ok"]]
                need_more = not ok   # fallback continues only while nothing has succeeded
        ok = [c for c in considered if c["ok"]]
        if not ok:
            return RouteResult(None, 0.0, "none", lang, mode, int((time.monotonic() - t0) * 1000), considered,
                               ["all engines failed or timed out"])
        best = max(ok, key=lambda c: c["score"])
        conf = best["confidence"]
        others = [c for c in ok if c is not best]
        if others:
            agree = [same(best["output"], c["output"]) for c in others]
            if not all(agree):
                conf *= self.disagreement_penalty
                warnings.append("engines disagree; confidence lowered")
            else:
                conf = min(1.0, conf + 0.1 * len(others) * (1 - conf))
        if left() < 0:
            warnings.append("deadline exceeded")
        return RouteResult(best["output"], conf, best["engine"], lang, mode, int((time.monotonic() - t0) * 1000),
                           considered, warnings)


def nuru_text_engines() -> list[Engine]:
    """Nuru's own CPU text engines wrapped for the router (quality from the evaluation lab)."""
    import json
    from .. import engine as te

    async def detect(req):
        top = te.detect(req["text"], 1)[0]
        return {"output": top["language"], "confidence": top["confidence"] if top["reliable"] else top["confidence"] * 0.5}

    async def restore(req):
        out = te.restore(req["text"], req["language"])
        if out is None:
            raise RuntimeError("no restorer")
        return {"output": out, "confidence": 0.8}

    quality = {}
    for lang in te.restorable():
        try:
            p = te._restore_candidates(lang)[0] / "metrics.json"
            quality[lang] = json.loads(p.read_text())["nuru_restorer"]["word_acc"]
        except Exception:
            quality[lang] = 0.5
    langid_q = {}
    m = te.langid()
    if m is not None:
        langid_q = {l: 0.98 for l in m.labels}
    return [Engine("nuru-langid", {"detect"}, langid_q | {None: 0.98}, detect),
            Engine("nuru-restore", {"restore"}, quality, restore)]
