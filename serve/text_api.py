"""Text endpoints of the Nuru API.

POST /v1/nuru/detect     {"text"}                    -> top languages with confidence
POST /v1/nuru/restore    {"text", "language"?}       -> correct orthography (tones, dots, hooks)
POST /v1/nuru/normalize  {"text", "language"}        -> what Nuru will read aloud (+ warnings)
GET  /v1/nuru/languages                              -> registry + which engines support each
"""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from nuru import engine
from nuru.lang import all_languages, numbers, resolve
from serve import guard

router = APIRouter(prefix="/v1/nuru")
MAX_TEXT = guard.HARD_MAX_TEXT


def _limit(text: str) -> None:
    lim = guard.max_text()
    if len(text) > lim:
        raise HTTPException(413, f"text longer than {lim} characters")


class DetectIn(BaseModel):
    text: str = Field(min_length=1, max_length=MAX_TEXT)
    top: int = Field(default=3, ge=1, le=10)


class RestoreIn(BaseModel):
    text: str = Field(min_length=1, max_length=MAX_TEXT)
    language: str | None = None


class NormalizeIn(BaseModel):
    text: str = Field(min_length=1, max_length=MAX_TEXT)
    language: str


@router.post("/detect")
def detect(body: DetectIn, c=Depends(guard.client)):
    _limit(body.text)
    try:
        return {"candidates": engine.detect(body.text, body.top)}
    except RuntimeError as e:
        raise HTTPException(503, str(e))


@router.post("/restore")
def restore(body: RestoreIn, c=Depends(guard.client)):
    _limit(body.text)
    lang = body.language
    detected = None
    if not lang:
        detected = engine.detect(body.text, 1)[0]
        lang = detected["language"]
    lg = resolve(lang)
    if lg is None:
        raise HTTPException(400, f"unknown language '{lang}'")
    guard.check_language(c, lg.code)
    out = engine.restore(body.text, lg.code)
    if out is None:
        raise HTTPException(404, f"no restorer for {lg.name} yet; available: {engine.restorable()}")
    return {"language": lg.code, "detected": detected, "text": out, "changed": out != body.text}


@router.post("/normalize")
def normalize(body: NormalizeIn, c=Depends(guard.client)):
    from nuru.frontend import prepare
    _limit(body.text)
    lg = resolve(body.language)
    if lg is None:
        raise HTTPException(400, f"unknown language '{body.language}'")
    guard.check_language(c, lg.code)
    text, warnings = prepare(body.text, lg.code)
    return {"language": lg.code, "text": text, "warnings": warnings}


@router.get("/languages")
def languages(c=Depends(guard.client)):
    rest = set(engine.restorable())
    out = []
    for lg in all_languages():
        out.append({"code": lg.code, "name": lg.name, "script": lg.script, "countries": list(lg.countries),
                    "tone": lg.tone, "engines": {
                        "detect": True,
                        "restore": lg.code in rest,
                        "numbers": "reviewed" if numbers.available(lg.code) else
                                   ("draft" if numbers.available(lg.code, reviewed_only=False) else None)}})
    return {"languages": out}
