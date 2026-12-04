"""Native-speech coverage of African languages, source by source, with a voice-readiness tier.

python -m nuru.speech.catalogue --out ../data/speech [--omni-scan ../data/speech/omni_scan.jsonl]

Tiers (what we can build for a language today):
  S   studio single-speaker native recordings with a commercial licence -> flagship voice now
  S*  studio recordings under an open share-alike or NC licence        -> voice now (policy open/all)
  A   multi-speaker read or >= 10 h spontaneous native speech           -> voices from best speakers
                                                                           after QC; ASR
  B   some native speech (< 10 h spontaneous)                           -> ASR / prompts; record
                                                                           studio data with the kit
  C   no open native speech found                                       -> recording kit first
"""
from __future__ import annotations

import argparse
import csv
import json
from collections import defaultdict
from functools import lru_cache
from pathlib import Path

import yaml

from .. import config

_DIR = config.CONFIGS / "speech"
OMNI_BYTES_PER_SEC = 49_000          # measured on sample files; used only when no exact scan exists
STYLE_RANK = {"studio_read": 3, "read": 2, "spontaneous": 1}


@lru_cache(maxsize=1)
def africa() -> dict[str, dict]:
    with open(_DIR / "africa_languages.csv", encoding="utf-8") as f:
        return {r["iso"]: r for r in csv.DictReader(f)}


def africa_iso() -> set[str]:
    return set(africa())


def sources() -> dict:
    return yaml.safe_load((_DIR / "sources.yaml").read_text(encoding="utf-8"))


def _waxal_commercial(code: str, source: str) -> str:
    if source == "waxal_asr":
        lic = config.sources()["waxal_asr"]["licenses"]
        return "yes" if code in lic.get("CC-BY-4.0", []) else "review"
    com = config.waxal_licence(code)[1]
    return "review" if com == "no" else com     # unknown -> review, never assume yes


def omni_hours(scan: Path | None) -> dict[str, dict]:
    """{iso: {hours, speakers, exact}} for Omnilingual. Exact when a scan file exists."""
    out: dict[str, dict] = {}
    if scan and Path(scan).exists():
        agg = defaultdict(lambda: {"hours": 0.0, "speakers": set()})
        for line in open(scan, encoding="utf-8"):
            r = json.loads(line)
            iso = r["lang"].split("_")[0]
            agg[iso]["hours"] += r["hours"]
            agg[iso]["speakers"].update(f"{r['lang']}:{s}" for s in r["speakers"])
        for iso, v in agg.items():
            out[iso] = {"hours": round(v["hours"], 1), "speakers": len(v["speakers"]), "exact": True}
    from huggingface_hub import HfApi
    info = HfApi().dataset_info("facebook/omnilingual-asr-corpus", files_metadata=True)
    size = defaultdict(int)
    for s in info.siblings:
        if s.rfilename.startswith("data/") and s.size:
            size[s.rfilename.split("/")[1].split("_")[0]] += s.size
    for iso, b in size.items():
        if iso in africa() and iso not in out:
            out[iso] = {"hours": round(b / OMNI_BYTES_PER_SEC / 3600, 1), "speakers": None, "exact": False}
    return out


def build(omni_scan: Path | None = None) -> dict[str, dict]:
    langs: dict[str, dict] = {}

    def entry(iso: str, display: str | None = None) -> dict:
        if iso not in langs:
            a = africa().get(iso)
            langs[iso] = {"iso": iso, "name": (a or {}).get("name") or display or iso,
                          "family": (a or {}).get("family", ""), "countries": (a or {}).get("countries", ""),
                          "in_glottolog_africa": a is not None, "sources": {}}
        return langs[iso]

    for sid, s in sources().items():
        if sid == "omnilingual":
            for iso, h in omni_hours(omni_scan).items():
                entry(iso)["sources"][sid] = {"style": s["style"], "commercial": "yes", **h}
            continue
        if not isinstance(s.get("languages"), list):
            continue
        for code in s["languages"]:
            iso = (s.get("iso") or {}).get(code, code)
            display = (s.get("names") or {}).get(code)
            com = s["commercial"]
            if com == "per_language":
                com = _waxal_commercial(code, sid)
            src = entry(iso, display or code)["sources"].setdefault(sid, {"style": s["style"], "commercial": com, "codes": []})
            src.setdefault("codes", []).append(code)
            if com == "yes":
                src["commercial"] = "yes"          # e.g. Akan: Twi (CC-BY) + Fante
    for lg in langs.values():
        lg["tier"] = tier(lg["sources"])
    return langs


def tier(srcs: dict) -> str:
    studio = [v for v in srcs.values() if v["style"] == "studio_read"]
    if any(v["commercial"] == "yes" for v in studio):
        return "S"
    if studio:
        return "S*"
    if any(v["style"] == "read" for v in srcs.values()):
        return "A"
    if sum((v.get("hours") or 0) for v in srcs.values() if v["style"] == "spontaneous") >= 10:
        return "A"
    if any(k for k in srcs if k in ("swivuriso", "afrivoices_ke", "anv_nigeria", "kallaama")):
        return "A"                                  # thousands of hours per language, gated/manual
    return "B" if srcs else "C"


def report(langs: dict[str, dict], out_md: Path) -> str:
    tiers = defaultdict(list)
    for lg in langs.values():
        tiers[lg["tier"]].append(lg)
    with_audio = [l for l in langs.values() if l["sources"]]
    total_africa = len(africa())
    omni_total = sum((l["sources"].get("omnilingual") or {}).get("hours") or 0 for l in langs.values())
    L = ["# Native African speech — coverage map", "",
         f"Glottolog lists **{total_africa:,}** languages in Africa. Open native speech exists for "
         f"**{len(with_audio)}** of them across the sources in `configs/speech/sources.yaml` "
         f"(Omnilingual alone: ≈{omni_total:,.0f} h of spontaneous native speech).", "",
         "| Tier | Meaning | Languages |", "|---|---|---|",
         f"| S | Studio native recordings, commercial licence → flagship voice now | {len(tiers['S'])} |",
         f"| S* | Studio native recordings, open/share-alike or non-commercial licence → voice now (policy open/all) | {len(tiers['S*'])} |",
         f"| A | Multi-speaker read or large spontaneous native speech → voices from best speakers | {len(tiers['A'])} |",
         f"| B | Some spontaneous native speech → record studio data with the kit | {len(tiers['B'])} |",
         f"| C | Nothing open → recording kit first | {total_africa - len(with_audio)} |", ""]

    def fmt_src(lg):
        parts = []
        for sid, v in sorted(lg["sources"].items(), key=lambda kv: -STYLE_RANK[kv[1]["style"]]):
            h = v.get("hours")
            extra = f" {h:g} h" + ("" if v.get("exact", True) else "≈") if h else ""
            if v.get("speakers"):
                extra += f", {v['speakers']} spk ≈{60 * h / v['speakers']:.0f} min each" if h else f", {v['speakers']} spk"
            lic = "" if v["commercial"] == "yes" else f" ({v['commercial']})"
            parts.append(f"{sid}{extra}{lic}")
        return "; ".join(parts)

    for t, title in [("S", "Tier S — voice-ready now"), ("S*", "Tier S* — studio data (open / share-alike / non-commercial licences)"),
                     ("A", "Tier A — voices from the best native speakers after QC")]:
        if not tiers[t]:
            continue
        L += [f"## {title}", "", "| Language | ISO | Family | Sources |", "|---|---|---|---|"]
        for lg in sorted(tiers[t], key=lambda l: l["name"]):
            L.append(f"| {lg['name']} | {lg['iso']} | {lg['family']} | {fmt_src(lg)} |")
        L.append("")
    b = sorted(tiers["B"], key=lambda l: -sum((v.get("hours") or 0) for v in l["sources"].values()))
    L += [f"## Tier B — {len(b)} languages with some native speech", "",
          "Largest first. These get ASR now and studio voices once recorded with the kit.", "",
          "| Language | ISO | Family | Sources |", "|---|---|---|---|"]
    L += [f"| {lg['name']} | {lg['iso']} | {lg['family']} | {fmt_src(lg)} |" for lg in b]
    L.append("")
    text = "\n".join(L) + "\n"
    out_md.parent.mkdir(parents=True, exist_ok=True)
    out_md.write_text(text, encoding="utf-8")
    return text


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--omni-scan", type=Path, default=_DIR / "omni_scan.jsonl",
                    help="exact per-file hours/speakers from nuru.speech.scan_omni (shipped in configs/speech)")
    ap.add_argument("--report", type=Path, default=config.ROOT / "docs" / "reports" / "speech_coverage.md")
    a = ap.parse_args(argv)
    langs = build(a.omni_scan)
    a.out.mkdir(parents=True, exist_ok=True)
    (a.out / "coverage.json").write_text(json.dumps(langs, indent=1, ensure_ascii=False), encoding="utf-8")
    text = report(langs, a.report)
    print(text[:1500])


if __name__ == "__main__":
    main()
