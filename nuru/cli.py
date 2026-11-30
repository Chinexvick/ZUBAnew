"""nuru-data: fetch → clean → pick voices → report.

Examples
  # WaxalNLP Yoruba + Twi, all train shards, into data/build
  python -m nuru.cli build --waxal yor,twi --split train --out data/build

  # quick look with one shard per language
  python -m nuru.cli build --waxal yor,hau,twi,pcm --split validation --out data/sample

  # your own studio recordings for a flagship voice
  python -m nuru.cli build --local data/studio/yor --local-lang yor --out data/own_yor

  # Common Voice folder downloaded from Mozilla Data Collective
  python -m nuru.cli build --common-voice /data/cv/sw --cv-lang swa --out data/cv_swa
"""
from __future__ import annotations

import argparse
import itertools
import json
import os
from pathlib import Path

from . import config, prepare, report, voices
from .sources import iter_common_voice, iter_local, iter_waxal_tts


def _rows(a):
    its = []
    for lang in [x for x in (a.waxal or "").split(",") if x]:
        its.append(iter_waxal_tts(lang, a.split, cache_dir=a.cache, max_shards=a.max_shards, token=os.getenv("HF_TOKEN")))
    if a.local:
        its.append(iter_local(a.local, a.local_lang))
    if a.common_voice:
        its.append(iter_common_voice(a.common_voice, a.cv_lang))
    return itertools.chain(*its)


def build(a):
    stats = prepare.prepare(_rows(a), a.out, workers=a.workers, limit=a.limit)
    print(json.dumps({**stats, "reasons": dict(stats["reasons"])}, indent=2))
    select(a)


def select(a):
    out = Path(a.out)
    clips = prepare.read_jsonl(out / "clips.jsonl")
    rejected = prepare.read_jsonl(out / "rejected.jsonl")
    table = voices.speaker_table(clips)
    (out / "speakers.json").write_text(json.dumps(table, indent=2, ensure_ascii=False), encoding="utf-8")
    made = []
    plan = config.load("voices")["voices"]
    for v in plan:
        if not any(c["language"] == v["language"] for c in clips):
            continue
        spk = voices.pick_speaker(table, v["language"], v.get("source")) if v["speaker"] == "auto" else {"speaker": v["speaker"]}
        if spk:
            made.append(voices.write_voice(clips, spk["speaker"], v["name"], str(out / "voices" / v["name"])))
    # Diverse voices: one extra voice per speaker with enough clean audio (configs/voices.yaml: all_speakers)
    extra = config.load("voices").get("all_speakers") or {}
    if extra.get("enabled"):
        taken = {m["speaker"] for m in made}
        for s in table:
            if s["speaker"] in taken or s["minutes"] < extra.get("min_minutes", 45):
                continue
            name = f"{s['language']}-{(s['gender'] or 'voice')[:1]}-{s['speaker'].split('_')[-1]}".lower()
            made.append(voices.write_voice(clips, s["speaker"], name, str(out / "voices" / name)))
    (out / "REPORT.md").write_text(report.build(clips, rejected, table, made), encoding="utf-8")
    print(f"report: {out / 'REPORT.md'}  voices: {[m['voice'] for m in made]}")


def main(argv=None):
    p = argparse.ArgumentParser(prog="nuru-data")
    sub = p.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build", help="fetch, clean, select voices, write report")
    b.add_argument("--waxal", help="comma-separated WaxalNLP TTS languages, e.g. yor,hau,twi")
    b.add_argument("--split", default="train")
    b.add_argument("--max-shards", type=int, default=None)
    b.add_argument("--local", help="folder of own recordings")
    b.add_argument("--local-lang")
    b.add_argument("--common-voice", help="extracted Common Voice language folder")
    b.add_argument("--cv-lang")
    b.add_argument("--out", required=True)
    b.add_argument("--cache", default="data/raw/waxal")
    b.add_argument("--workers", type=int, default=max(1, (os.cpu_count() or 2)))
    b.add_argument("--limit", type=int, default=None, help="stop after N clips (smoke tests)")
    b.set_defaults(fn=build)
    s = sub.add_parser("select", help="re-run speaker selection + report on an existing build")
    s.add_argument("--out", required=True)
    s.set_defaults(fn=select)
    a = p.parse_args(argv)
    a.fn(a)


if __name__ == "__main__":
    main()
