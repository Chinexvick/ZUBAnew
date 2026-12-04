"""Which native-speech sources to pull for a language, as ready-to-use `--src` flags.

python -m nuru.speech.plan yor              # -> --src waxal_tts:yor:yor --src bibletts:yoruba:yor ...
python -m nuru.speech.plan yor --commercial-only
python -m nuru.speech.plan --all > plans.tsv

Scales the voice builder to every language in the catalogue without hand-written mappings.
"""
from __future__ import annotations

import argparse
import json
from functools import lru_cache

from ..lang import resolve
from .catalogue import sources

FLEURS = {"afr": "af_za", "amh": "am_et", "fuc": "ff_sn", "hau": "ha_ng", "ibo": "ig_ng", "kam": "kam_ke",
          "kea": "kea_cv", "lug": "lg_ug", "lin": "ln_cd", "luo": "luo_ke", "nso": "nso_za", "nya": "ny_mw",
          "gaz": "om_et", "sna": "sn_zw", "som": "so_so", "swh": "sw_ke", "umb": "umb_ao", "wol": "wo_sn",
          "xho": "xh_za", "yor": "yo_ng", "zul": "zu_za"}
BIBLETTS = {"yor": ["yoruba"], "hau": ["hausa"], "ewe": ["ewe"], "lin": ["lingala"],
            "aka": ["asante-twi", "akuapem-twi"]}
KALLAAMA = {"wol": "wol", "fuc": "fuc", "srr": "srr"}
SLR = {"yor": ["slr86"], "afr": ["slr32_af"], "sot": ["slr32_st"], "tsn": ["slr32_tn"], "xho": ["slr32_xh"]}
HF = {"naijavoices": ({"yor", "ibo", "hau"}, "no", "read"),
      "anv_za": ({"nbl", "sot", "tsn", "tso", "ven", "xho", "zul"}, "yes", "spontaneous"),
      "voiceafrica": ({"bcz", "ble", "bvb", "fan", "igl", "knc", "krx", "nup", "pov", "srr", "urh"}, "no", "spontaneous")}
# Nuru registry codes that differ from ISO 639-3 individual codes used by sources
ISO_ALIASES = {"twi": "aka", "swa": "swh", "orm": "gaz", "mlg": "plt", "kau": "knc"}
LICENCE = {"waxal_tts": None, "waxal_asr": None, "omni": "yes", "fleurs": "yes", "bibletts": "review",
           "kallaama": "yes"}


@lru_cache(maxsize=1)
def _omni_configs() -> dict[str, list[str]]:
    from huggingface_hub import HfApi
    out: dict[str, list[str]] = {}
    for f in HfApi().list_repo_files("facebook/omnilingual-asr-corpus", repo_type="dataset"):
        if f.startswith("data/") and f.count("/") == 2:
            cfg = f.split("/")[1]
            out.setdefault(cfg.split("_")[0], [])
            if cfg not in out[cfg.split("_")[0]]:
                out[cfg.split("_")[0]].append(cfg)
    return out


def plan(code: str, commercial_only: bool = False, include_omni: bool = True, policy: str | None = None) -> list[dict]:
    """Sources for a language, filtered by data policy (commercial_only forces 'commercial')."""
    lg = resolve(code)
    nuru = lg.code if lg else code
    iso = ISO_ALIASES.get(nuru, nuru)
    srcs = sources()
    out = []
    for sid in ("waxal_tts", "waxal_asr"):
        s = srcs[sid]
        inv = {v: k for k, v in (s.get("iso") or {}).items()}
        for c in s["languages"]:
            if c == iso or c == nuru or inv.get(iso) == c or (s.get("iso") or {}).get(c) == iso:
                from .catalogue import _waxal_commercial
                out.append({"src": f"{sid}:{c}:{nuru}", "commercial": _waxal_commercial(c, sid),
                            "style": s["style"]})
    for name in BIBLETTS.get(iso, []):
        out.append({"src": f"bibletts:{name}:{nuru}", "commercial": "review", "style": "studio_read"})
    if iso in FLEURS:
        out.append({"src": f"fleurs:{FLEURS[iso]}:{nuru}", "commercial": "yes", "style": "read"})
    for key in SLR.get(iso, []):
        out.append({"src": f"slr:{key}:{nuru}", "commercial": "review", "style": "studio_read"})
    for name, (codes, com, style) in HF.items():
        if iso in codes:
            out.append({"src": f"hf:{name}:{iso}:{nuru}", "commercial": com, "style": style,
                        "note": "gated: accept the terms on the dataset page with your HF account"})
    if iso in KALLAAMA:
        out.append({"src": f"kallaama:{KALLAAMA[iso]}:{nuru}", "commercial": "yes", "style": "spontaneous"})
    if include_omni:
        for cfg in _omni_configs().get(iso, []):
            out.append({"src": f"omni:{cfg}:{nuru}", "commercial": "yes", "style": "spontaneous"})
    # dedupe (Akan Twi + Fante both map to aka)
    seen, uniq = set(), []
    for p in out:
        if p["src"] not in seen:
            seen.add(p["src"])
            uniq.append(p)
    from ..platform.switches import is_enabled
    pol = "commercial" if commercial_only else policy
    out = []
    for p in uniq:
        src_name = p["src"].split(":")[1] if p["src"].startswith("hf:") else p["src"].split(":")[0]
        on, why = is_enabled(p["src"], p["commercial"], [src_name], policy=pol) if not commercial_only \
            else (p["commercial"] == "yes", "commercial only")
        if on:
            out.append(dict(p, why=why))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("lang", nargs="?")
    ap.add_argument("--commercial-only", action="store_true")
    ap.add_argument("--policy", default=None, help="commercial | open (default) | all")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--all", action="store_true", help="plans for every language in the coverage map")
    a = ap.parse_args(argv)
    if a.all:
        from .catalogue import build
        for iso, lg in sorted(build().items()):
            p = plan(iso, a.commercial_only, policy=a.policy)
            if p:
                print(f"{iso}\t{lg['tier']}\t{lg['name']}\t" + " ".join(f"--src {x['src']}" for x in p))
        return
    p = plan(a.lang, a.commercial_only, policy=a.policy)
    print(json.dumps(p, indent=1) if a.json else " ".join(f"--src {x['src']}" for x in p))


if __name__ == "__main__":
    main()
