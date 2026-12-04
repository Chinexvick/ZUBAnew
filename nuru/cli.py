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

  # any mix of native-speech sources, SOURCE:CODE[:NURU_LANG]
  python -m nuru.cli build --src bibletts:yoruba:yor --src waxal_tts:yor --src fleurs:yo_ng:yor \
      --src omni:yor_Latn:yor --out data/yor_all
  sources: waxal_tts, waxal_asr, omni, fleurs, bibletts, kallaama, slr (OpenSLR 32/86), hf (gated HF sets:
  naijavoices, voiceafrica, anv_za). --policy commercial|open|all (default open = everything openly
  released; 'all' adds non-commercial sets such as NaijaVoices).
"""
from __future__ import annotations

import argparse
import itertools
import json
import os
from pathlib import Path

from . import config, prepare, report, voices
from .sources import (iter_common_voice, iter_fleurs, iter_hf_speech, iter_local, iter_omnilingual, iter_openslr,
                      iter_openslr_indexed, iter_waxal_tts)
from . import policy

BIBLETTS = {"akuapem-twi": "twi", "asante-twi": "twi", "ewe": "ewe", "hausa": "hau", "lingala": "lin", "yoruba": "yor"}
KALLAAMA = {"wol": "wol", "fuc": "fuc", "srr": "srr"}


def _src(spec: str, a):
    parts = spec.split(":")
    kind, code = parts[0], parts[1]
    lang = parts[2] if len(parts) > 2 else code
    tok = os.getenv("HF_TOKEN")
    if kind in ("waxal_tts", "waxal_asr"):
        return iter_waxal_tts(code, a.split, cache_dir=a.cache, max_shards=a.max_shards, token=tok,
                              kind="TTS" if kind == "waxal_tts" else "ASR", language=lang)
    if kind == "omni":
        return iter_omnilingual(code, lang, split="train", cache_dir="data/raw/omnilingual",
                                max_shards=a.max_shards, token=tok)
    if kind == "fleurs":
        return iter_fleurs(code, lang, split=a.split if a.split != "validation" else "dev", token=tok)
    if kind == "bibletts":
        return iter_openslr(f"https://www.openslr.org/resources/129/{code}.tgz", BIBLETTS.get(code, lang),
                            "bibletts", "CC-BY-SA-4.0", "review", speaker=f"bibletts_{code}", max_items=a.limit)
    if kind == "hf":                       # hf:<dataset>:<code>[:lang]  (gated sets need HF_TOKEN)
        lang = parts[3] if len(parts) > 3 else parts[2]
        return iter_hf_speech(code, parts[2], lang, max_shards=a.max_shards, token=tok)
    if kind == "slr":                      # slr:<key>[:lang]  Google crowdsourced OpenSLR sets
        return iter_openslr_indexed(code, parts[2] if len(parts) > 2 else None)
    if kind == "kallaama":
        return iter_openslr(f"https://www.openslr.org/resources/151/speech_dataset_{code}.tar.gz",
                            KALLAAMA.get(code, lang), "kallaama", "CC-BY-4.0", "yes", max_items=a.limit)
    raise SystemExit(f"unknown source '{kind}' in --src {spec}")


def _policy_filter(it, a):
    from .platform.switches import is_enabled
    pol = policy.current(getattr(a, "policy", None))
    skipped = 0
    for r in it:
        if is_enabled(r.get("id", ""), r.get("commercial"), [r.get("source", "")], policy=getattr(a, "policy", None))[0]:
            yield r
        else:
            skipped += 1
            if skipped == 1:
                print(f"[policy={pol}] skipping clips with commercial={r.get('commercial')!r} "
                      f"(use --policy all to include them)", flush=True)


def _rows(a):
    its = [_policy_filter(_src(s, a), a) for s in (a.src or [])]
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


def langset(a):
    out = Path(a.out)
    clips = prepare.read_jsonl(out / "clips.jsonl")
    langs = sorted({c["language"] for c in clips}) if not a.lang else [a.lang]
    for lang in langs:
        info = voices.write_language_set(clips, lang, str(out / "langsets" / lang), a.min_minutes, a.max_minutes)
        print(f"{lang}: {info['speakers']} speakers, {info['minutes']} min, {info['train_clips']} clips "
              f"({info['commercial']}) -> {out / 'langsets' / lang}")


def main(argv=None):
    p = argparse.ArgumentParser(prog="nuru-data")
    sub = p.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build", help="fetch, clean, select voices, write report")
    b.add_argument("--waxal", help="comma-separated WaxalNLP TTS languages, e.g. yor,hau,twi")
    b.add_argument("--src", action="append", help="SOURCE:CODE[:NURU_LANG], repeatable (see examples)")
    b.add_argument("--policy", choices=sorted(policy.LEVELS), default=None,
                   help="licence classes to include (default: NURU_DATA_POLICY or 'open')")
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
    ls = sub.add_parser("langset", help="multi-speaker language-adaptation set from an existing build")
    ls.add_argument("--out", required=True)
    ls.add_argument("--lang", default=None)
    ls.add_argument("--min-minutes", type=float, default=3.0)
    ls.add_argument("--max-minutes", type=float, default=90.0)
    ls.set_defaults(fn=langset)
    a = p.parse_args(argv)
    a.fn(a)


if __name__ == "__main__":
    main()
