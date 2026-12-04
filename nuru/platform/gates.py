"""The five quality gates every dataset, lexicon update, adapter or model must pass before release.

    1  data integrity        provenance on every item, licence classes allowed by policy, no
                             train/test leakage (ids, content hashes, speakers), no open flags
    2  native validation     enough independent native reviewers, scores above threshold,
                             reviewer agreement; gold checks passed
    3  independent comparison compared against baselines/providers on the same test data with a
                             per-language error analysis (comparison, not majority vote)
    4  benchmark & safety    beats or matches the champion on its target languages, meets the
                             language threshold, no material regression elsewhere, safety suite passes
    5  release & security    artifact hashes match the signed manifest, hybrid PQ signature valid,
                             rollback target defined

Each gate is a pure function: evidence in, `GateResult` out. Failure carries the reasons so the
candidate goes back to research with something actionable. Nothing here can approve a release:
approvals are separate human actions (ml.release, enforced by the database).
"""
from __future__ import annotations

import statistics
from dataclasses import dataclass, field
from pathlib import Path

from ..policy import allowed
from .crypto import SigningKey, VerifyKey, canonical, sha384_file

MANIFEST_CONTEXT = "nuru/artifact-manifest/v1"


@dataclass
class GateResult:
    gate: int
    passed: bool
    reasons: list[str] = field(default_factory=list)
    evidence: dict = field(default_factory=dict)

    def to_dict(self) -> dict:
        return {"gate": self.gate, "passed": self.passed, "reasons": self.reasons, "evidence": self.evidence}


# ----------------------------------------------------------------------------- manifests

def build_manifest(artifact_dir: Path, name: str, version: str, extra: dict | None = None) -> dict:
    files = {}
    for p in sorted(Path(artifact_dir).rglob("*")):
        if p.is_file() and p.name != "manifest.signed.json":
            files[str(p.relative_to(artifact_dir))] = {"sha384": sha384_file(p).hex(), "bytes": p.stat().st_size}
    return {"name": name, "version": version, "files": files, **(extra or {})}


def sign_manifest(manifest: dict, key: SigningKey) -> dict:
    return {"manifest": manifest, "signature": key.sign(canonical(manifest), MANIFEST_CONTEXT)}


# ----------------------------------------------------------------------------- gate 1

def gate1_data(train: list[dict], test: list[dict], policy: str | None = None, open_flags: int = 0,
               speaker_disjoint: bool = True) -> GateResult:
    """train/test: records with id, content_hash (optional), speaker (optional), source, licence, commercial."""
    reasons = []
    ids_tr, ids_te = {r["id"] for r in train}, {r["id"] for r in test}
    id_leak = ids_tr & ids_te
    h_tr = {r["content_hash"] for r in train if r.get("content_hash")}
    hash_leak = {r["content_hash"] for r in test if r.get("content_hash") in h_tr}
    spk_leak = set()
    if speaker_disjoint:
        s_tr = {r["speaker"] for r in train if r.get("speaker")}
        spk_leak = {r["speaker"] for r in test if r.get("speaker") in s_tr}
    no_prov = [r["id"] for r in train + test if not (r.get("source") and r.get("licence") and r.get("commercial"))]
    bad_lic = [r["id"] for r in train if not allowed(r.get("commercial"), policy)]
    if id_leak:
        reasons.append(f"{len(id_leak)} ids in both train and test")
    if hash_leak:
        reasons.append(f"{len(hash_leak)} identical items (content hash) in both train and test")
    if spk_leak:
        reasons.append(f"{len(spk_leak)} speakers in both train and test (not speaker-disjoint)")
    if no_prov:
        reasons.append(f"{len(no_prov)} items without source/licence/commercial provenance")
    if bad_lic:
        reasons.append(f"{len(bad_lic)} training items not allowed by data policy")
    if open_flags:
        reasons.append(f"{open_flags} unresolved integrity/poisoning flags")
    return GateResult(1, not reasons, reasons, {
        "train": len(train), "test": len(test), "id_leak": len(id_leak), "hash_leak": len(hash_leak),
        "speaker_leak": len(spk_leak), "missing_provenance": len(no_prov), "policy_violations": len(bad_lic),
        "open_flags": open_flags})


# ----------------------------------------------------------------------------- gate 2

def gate2_native(reviews: list[dict], min_reviewers: int, min_mean: float, max_spread: float = 1.25,
                 min_gold_pass: float = 0.8, score_key: str = "score") -> GateResult:
    """reviews: {reviewer, score (1-5), gold_passed (optional bool), dispute (optional bool)}.
    TTS: min_reviewers=10, min_mean=4.0 (MOS). Text/lexicon: 2 reviewers, 4.0."""
    reasons = []
    by_rev: dict[str, list[float]] = {}
    gold = [r["gold_passed"] for r in reviews if "gold_passed" in r]
    for r in reviews:
        by_rev.setdefault(r["reviewer"], []).append(float(r[score_key]))
    trusted = {k: v for k, v in by_rev.items()}
    if gold:
        gold_rate = sum(gold) / len(gold)
        if gold_rate < min_gold_pass:
            reasons.append(f"gold-check pass rate {gold_rate:.0%} < {min_gold_pass:.0%}")
    means = [statistics.mean(v) for v in trusted.values()]
    if len(trusted) < min_reviewers:
        reasons.append(f"{len(trusted)} native reviewers < {min_reviewers} required")
    mean = statistics.mean(means) if means else 0.0
    spread = statistics.pstdev(means) if len(means) > 1 else 0.0
    if means and mean < min_mean:
        reasons.append(f"mean native score {mean:.2f} < {min_mean}")
    if spread > max_spread:
        reasons.append(f"reviewers disagree (spread {spread:.2f} > {max_spread}); adjudicate first")
    disputes = sum(1 for r in reviews if r.get("dispute"))
    if disputes:
        reasons.append(f"{disputes} open disputes")
    return GateResult(2, not reasons, reasons, {"reviewers": len(trusted), "mean": round(mean, 3),
                                                 "spread": round(spread, 3), "reviews": len(reviews),
                                                 "disputes": disputes})


# ----------------------------------------------------------------------------- gate 3

def gate3_comparison(report: dict, languages: list[str], metric: str, higher_is_better: bool,
                     max_gap_to_best: float) -> GateResult:
    """report: {lang: {"systems": {name: score}, "candidate": name, "error_analysis": str, "test_set": id}}.
    Passes when every target language has a same-test-set comparison with a written error analysis
    and the candidate is within `max_gap_to_best` of the best system (it need not win everywhere)."""
    reasons, ev = [], {}
    for lang in languages:
        r = report.get(lang)
        if not r or len(r.get("systems", {})) < 2:
            reasons.append(f"{lang}: no comparison against at least one other system")
            continue
        if not r.get("error_analysis"):
            reasons.append(f"{lang}: comparison has no error analysis")
        scores = r["systems"]
        cand = scores.get(r["candidate"])
        best_name = (max if higher_is_better else min)(scores, key=scores.get)
        gap = (scores[best_name] - cand) if higher_is_better else (cand - scores[best_name])
        ev[lang] = {"candidate": cand, "best": best_name, "best_score": scores[best_name], "gap": round(gap, 4),
                    "test_set": r.get("test_set")}
        if gap > max_gap_to_best:
            reasons.append(f"{lang}: {gap:.3f} {metric} behind {best_name}")
    return GateResult(3, not reasons, reasons, ev)


# ----------------------------------------------------------------------------- gate 4

def gate4_benchmark(candidate: dict, champion: dict | None, targets: list[str], thresholds: dict,
                    higher_is_better: bool = True, regression_tolerance: float = 0.005,
                    safety: dict | None = None) -> GateResult:
    """candidate/champion: {lang: score} on the frozen benchmark. thresholds: {lang: minimum}.
    safety: {test_name: bool}."""
    reasons, ev = [], {}
    sign = 1 if higher_is_better else -1
    for lang in targets:
        c = candidate.get(lang)
        if c is None:
            reasons.append(f"{lang}: no benchmark result")
            continue
        thr = thresholds.get(lang)
        if thr is not None and sign * (c - thr) < 0:
            reasons.append(f"{lang}: {c:.4f} misses the language threshold {thr}")
        if champion and lang in champion and sign * (c - champion[lang]) < 0:
            reasons.append(f"{lang}: {c:.4f} worse than champion {champion[lang]:.4f}")
        ev[lang] = {"candidate": c, "champion": (champion or {}).get(lang), "threshold": thr}
    for lang, old in (champion or {}).items():
        if lang in targets or lang not in candidate:
            continue
        drop = sign * (old - candidate[lang])
        if drop > regression_tolerance:
            reasons.append(f"{lang}: regression of {drop:.4f} on a non-target language")
    failed_safety = [k for k, ok in (safety or {}).items() if not ok]
    if safety is None:
        reasons.append("safety suite not run")
    elif failed_safety:
        reasons.append(f"safety failures: {', '.join(failed_safety)}")
    return GateResult(4, not reasons, reasons, {"languages": ev, "safety": safety})


# ----------------------------------------------------------------------------- gate 5

def gate5_release(artifact_dir: Path, signed: dict, verify_key: VerifyKey, rollback_to: str | None,
                  first_release: bool = False) -> GateResult:
    reasons = []
    manifest = signed.get("manifest", {})
    if not verify_key.verify(canonical(manifest), signed.get("signature", {}), MANIFEST_CONTEXT):
        reasons.append("manifest signature invalid (Ed25519 + ML-DSA-65 must both verify)")
    current = build_manifest(artifact_dir, manifest.get("name", ""), manifest.get("version", ""))["files"]
    if current != manifest.get("files"):
        changed = sorted(set(current) ^ set(manifest.get("files", {})) |
                         {k for k in current if manifest.get("files", {}).get(k) != current[k]})
        reasons.append(f"artifact files differ from the signed manifest: {changed[:5]}")
    if not rollback_to and not first_release:
        reasons.append("no rollback target")
    return GateResult(5, not reasons, reasons, {"files": len(current), "rollback_to": rollback_to,
                                                 "key_id": signed.get("signature", {}).get("key_id")})
