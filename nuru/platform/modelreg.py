"""Model registry and release workflow on PostgreSQL (infra/db).

    experimental -> candidate -> [5 gates] -> approved -> canary -> production -> deprecated
                                                                 \\-> rolled_back

The database refuses canary/production without all five gates passed, two distinct human
approvers (neither the proposer), an artifact signature and, for production, a signed release
record. This module only makes the legitimate path convenient; it cannot bypass those rules.
Every state change is appended to the hash-chained audit log.
"""
from __future__ import annotations

import json
import uuid

from .crypto import SigningKey, canonical, sha384
from .gates import GateResult

RELEASE_CONTEXT = "nuru/release-record/v1"


def audit(conn, actor: str, action: str, obj: str, details: dict | None = None, before: bytes | None = None,
          after: bytes | None = None, approval: dict | None = None):
    conn.execute("INSERT INTO sec.audit_event (actor, action, object, before_hash, after_hash, approval, details) "
                 "VALUES (%s, %s, %s, %s, %s, %s, %s)",
                 (actor, action, obj, before, after, json.dumps(approval) if approval else None,
                  json.dumps(details or {})))


def register_model(conn, name: str, version: str, task: str, languages: list[str], artifact_uri: str,
                   signed_manifest: dict, commercial: str, proposed_by: str, run_id: str | None = None,
                   parent_id: str | None = None, evaluation: dict | None = None) -> str:
    h = sha384(canonical(signed_manifest["manifest"]))
    row = conn.execute(
        "INSERT INTO ml.model_version (name, version, task, languages, parent_id, run_id, artifact_uri, "
        "artifact_hash, signature, commercial, status, proposed_by, evaluation) "
        "VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,'candidate',%s,%s) RETURNING model_id",
        (name, version, task, languages, parent_id, run_id, artifact_uri, h,
         json.dumps(signed_manifest["signature"]), commercial, proposed_by, json.dumps(evaluation or {}))).fetchone()
    mid = str(row[0])
    audit(conn, proposed_by, "model.register", f"model:{mid}", {"name": name, "version": version}, after=h)
    return mid


def record_gate(conn, model_id: str, result: GateResult, checked_by: str):
    conn.execute("INSERT INTO ml.gate_result (model_id, gate, passed, evidence, checked_by) VALUES (%s,%s,%s,%s,%s)",
                 (model_id, result.gate, result.passed, json.dumps(result.to_dict()), checked_by))
    audit(conn, checked_by, f"gate{result.gate}.{'pass' if result.passed else 'fail'}", f"model:{model_id}",
          {"reasons": result.reasons})


def gate_status(conn, model_id: str) -> dict[int, bool]:
    rows = conn.execute("SELECT DISTINCT ON (gate) gate, passed FROM ml.gate_result WHERE model_id=%s "
                        "ORDER BY gate, checked_at DESC, gate_id DESC", (model_id,)).fetchall()
    return {g: p for g, p in rows}


def approve(conn, model_id: str, target: str, approver: str, release_key: SigningKey | None = None,
            rollback_to: str | None = None) -> dict:
    """A human approval. The first call opens the release with approver_1; a second, different human
    completes it and the record is signed (hybrid PQ signature) over model, gates and approvers."""
    if target not in ("canary", "production"):
        raise ValueError("target must be canary or production")
    proposer = conn.execute("SELECT proposed_by FROM ml.model_version WHERE model_id=%s", (model_id,)).fetchone()
    if proposer is None:
        raise KeyError(model_id)
    if approver == proposer[0]:
        raise PermissionError("the proposer cannot approve their own model")
    rel = conn.execute("SELECT release_id, approver_1, approver_2 FROM ml.release WHERE model_id=%s AND target=%s "
                       "ORDER BY created_at DESC LIMIT 1", (model_id, target)).fetchone()
    if rel is None:
        rid = str(uuid.uuid4())
        conn.execute("INSERT INTO ml.release (release_id, model_id, target, rollback_to, approver_1) "
                     "VALUES (%s,%s,%s,%s,%s)", (rid, model_id, target, rollback_to, approver))
        audit(conn, approver, f"release.approve1.{target}", f"model:{model_id}", {"release_id": rid})
        return {"release_id": rid, "approvals": 1}
    rid, a1, a2 = str(rel[0]), rel[1], rel[2]
    if approver in (a1, a2):
        raise PermissionError("the same person cannot approve twice")
    if a2:
        return {"release_id": rid, "approvals": 2}
    record = {"release_id": rid, "model_id": model_id, "target": target, "approvers": [a1, approver],
              "gates": {str(k): v for k, v in sorted(gate_status(conn, model_id).items())}}
    signed = {"record": record, "signature": release_key.sign(canonical(record), RELEASE_CONTEXT)} if release_key else None
    conn.execute("UPDATE ml.release SET approver_2=%s, signed_record=%s WHERE release_id=%s",
                 (approver, json.dumps(signed) if signed else None, rid))
    audit(conn, approver, f"release.approve2.{target}", f"model:{model_id}", {"release_id": rid},
          approval={"approvers": [a1, approver]})
    return {"release_id": rid, "approvals": 2, "signed": bool(signed)}


def promote(conn, model_id: str, target: str, actor: str):
    """Move to canary/production. On production, the previous production model of the same name
    becomes 'deprecated' first (one production model per name)."""
    name = conn.execute("SELECT name FROM ml.model_version WHERE model_id=%s", (model_id,)).fetchone()[0]
    if target == "production":
        conn.execute("UPDATE ml.model_version SET status='deprecated' WHERE name=%s AND status='production' "
                     "AND model_id<>%s", (name, model_id))
    conn.execute("UPDATE ml.model_version SET status=%s WHERE model_id=%s", (target, model_id))
    audit(conn, actor, f"model.promote.{target}", f"model:{model_id}")


def rollback(conn, name: str, actor: str, reason: str) -> str | None:
    """Production -> rolled_back; the release's rollback target returns to production (it already
    passed its own gates and approvals). Returns the model id now in production."""
    cur = conn.execute("SELECT m.model_id, r.rollback_to FROM ml.model_version m "
                       "LEFT JOIN ml.release r ON r.model_id=m.model_id AND r.target='production' "
                       "WHERE m.name=%s AND m.status='production' ORDER BY r.created_at DESC LIMIT 1",
                       (name,)).fetchone()
    if not cur:
        return None
    mid, back = str(cur[0]), (str(cur[1]) if cur[1] else None)
    conn.execute("UPDATE ml.model_version SET status='rolled_back' WHERE model_id=%s", (mid,))
    if back:
        conn.execute("UPDATE ml.model_version SET status='production' WHERE model_id=%s", (back,))
    audit(conn, actor, "model.rollback", f"model:{mid}", {"reason": reason, "restored": back})
    return back
