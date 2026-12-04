"""Tests for the language core, text factory, text models and text API (CPU, no downloads)."""
import unicodedata

import pytest

from nuru.lang import all_languages, clusters, fold, get, resolve, split_marks, strip_marks
from nuru.lang import numbers


# ---------------------------------------------------------------- language core

def test_registry_resolves_external_codes():
    assert get("yo").code == "yor"
    assert get("ak").code == "twi"          # SMOL / MADLAD Akan -> Nuru Twi
    assert get("tw").code == "twi"          # Wikipedia
    assert get("bm-Nkoo").code == "bam_nkoo"
    assert get("yor_Latn").code == "yor"    # Omnilingual
    assert resolve("xx-not-a-language") is None
    assert len(all_languages()) >= 45


def test_registry_folds_are_single_characters():
    for lg in all_languages():
        for src, dst in lg.fold.items():
            assert len(src) == 1 and len(dst) == 1, (lg.code, src, dst)


def test_clusters_and_fold_are_aligned():
    t = "Ẹ̀kọ́ ọ̀ṣẹ́, ọmọ mi!"
    assert len(fold(t, "yor")) == len(clusters(t))
    assert fold(t, "yor") == "Eko ose, omo mi!"
    assert fold("Ɛyɛ dɛ", "twi") == "Eye de"
    assert fold("ƙasa ɓarna", "hau") == "kasa barna"
    assert split_marks("ẹ́") == ("e", "̣́")
    assert strip_marks("ọ̀") == "o"


# ---------------------------------------------------------------- numbers

@pytest.mark.parametrize("n,words", [
    (11, "kumi na moja"), (25, "ishirini na tano"), (105, "mia moja na tano"),
    (123, "mia moja ishirini na tatu"), (1050, "elfu moja na hamsini"), (2500, "elfu mbili mia tano"),
])
def test_swahili_numbers(n, words):
    assert numbers.reader("swa").to_words(n) == words


def test_unreviewed_readers_are_not_used_for_training_text():
    text, complete = numbers.verbalise("watu 25", "swa", reviewed_only=True)
    assert text == "watu 25" and not complete
    text, complete = numbers.verbalise("watu 25", "swa", reviewed_only=False)
    assert text == "watu ishirini na tano" and complete
    assert numbers.verbalise("I get 3 pikin", "pcm")[0] == "I get three pikin"


# ---------------------------------------------------------------- corpus

def test_split_is_stable_and_document_level():
    from nuru.corpus.schema import split_of
    assert split_of("doc-1") == split_of("doc-1")
    splits = [split_of(f"doc-{i}") for i in range(4000)]
    assert 0.85 < splits.count("train") / 4000 < 0.95


def test_clean_text_filters():
    from nuru.corpus.clean import clean_text, dedup_key
    assert clean_text("Ẹ káàrọ̀, ṣé dáadáa ni?", "Latn")[0]
    assert clean_text("see https://example.com now", "Latn")[1] == "url"
    assert clean_text("ሰላም ነው ወይ", "Latn")[1] == "script"
    assert dedup_key("Ẹ KÁÀRỌ̀!", "yor") == dedup_key("e kaaro", "yor")


# ---------------------------------------------------------------- restoration

def test_restore_targets_and_mask():
    from nuru.models.restore import Vocab, sentence_pairs, target_cluster
    i, o = sentence_pairs("Ẹ káàrọ̀", "yor")
    assert i == ["e", " ", "k", "a", "a", "r", "o"] and o[0] == "ẹ" and o[-1] == "ọ̀"
    assert target_cluster("à\u0300\u0301", "yor") == "à"   # one tone only
    assert target_cluster("ẹ\u0309", "yor") == "ẹ"         # non-orthographic mark (hook) dropped
    assert target_cluster("ɓ", "hau") == "ɓ"
    v = Vocab.build(["Ẹ káàrọ̀ o", "ṣé dáadáa ni", "ọmọ ọ̀rẹ́ mi"] * 3, "yor")
    m = v.allowed_mask()
    for ii, c in enumerate(v.inp):
        for oi in m[ii].nonzero().flatten().tolist():
            if oi:
                assert fold(v.out[oi], "yor").lower() == c   # can add marks, never change letters


def test_restore_score():
    from nuru.models.restore import score
    s = score(["Ẹ kaaro"], ["Ẹ káàrọ̀"], "yor")
    assert s["word_acc"] == 0.5 and 0 < s["der"] < 1


# ---------------------------------------------------------------- metrics

def test_text_metrics():
    import sys
    from pathlib import Path
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    from eval.text_metrics import cer, chrf, wer
    assert chrf(["mo fẹ́ jẹun"], ["mo fẹ́ jẹun"]) == 100.0
    assert wer(["mo fe jeun"], ["mo fẹ́ jẹun"]) == round(2 / 3, 4)
    assert wer(["mo fe jeun"], ["mo fẹ́ jẹun"], "yor", insensitive=True) == 0.0
    assert cer(["abc"], ["abd"]) == round(1 / 3, 4)


# ---------------------------------------------------------------- registry

def test_licence_verdict():
    from nuru.registry import verdict
    assert verdict(["yes", "yes"]) == "yes"
    assert verdict(["yes", "review"]) == "review"
    assert verdict(["yes", "no", "review"]) == "no"
    assert verdict(["yes", "eval-only"]) == "yes"


# ---------------------------------------------------------------- API

def test_text_api_languages_and_normalize():
    fastapi = pytest.importorskip("fastapi")
    from fastapi import FastAPI
    from fastapi.testclient import TestClient
    from serve.text_api import router
    app = FastAPI()
    app.include_router(router)
    c = TestClient(app)
    langs = c.get("/v1/nuru/languages").json()["languages"]
    assert any(l["code"] == "yor" for l in langs)
    r = c.post("/v1/nuru/normalize", json={"text": "Watu 25", "language": "sw"}).json()
    assert r["text"] == "Watu ishirini na tano"
    assert any("draft" in w for w in r["warnings"])


def test_normalise_drops_written_out_digits_and_noise_tags():
    from nuru.text import normalise
    assert normalise("Arah jẹ́ ẹgbẹ̀rin ó dín mẹ́ẹ̀ẹ́dọ́gbọ̀n (775)") == "Arah jẹ́ ẹgbẹ̀rin ó dín mẹ́ẹ̀ẹ́dọ́gbọ̀n"
    assert normalise("<noise> Raboke avao <laugh> zao") == "Raboke avao zao"
    assert normalise("Ọdún 2025 ni") == "Ọdún 2025 ni"


def test_session_splitter_finds_lines_at_long_pauses():
    import numpy as np
    from nuru.speech.split_session import split
    sr = 16000
    rng = np.random.default_rng(0)
    speech = lambda s: (0.2 * rng.standard_normal(int(s * sr))).astype("float32")
    gap = lambda s: (0.0005 * rng.standard_normal(int(s * sr))).astype("float32")
    # three lines; line 2 contains a short 0.4 s hesitation that must NOT split it
    x = np.concatenate([gap(0.5), speech(2), gap(2), speech(1), gap(0.4), speech(1), gap(2), speech(3), gap(0.5)])
    segs = split(x, sr, 3)
    assert segs is not None and len(segs) == 3
    lens = [(e - s) / sr for s, e in segs]
    assert 2.4 < lens[1] < 3.2          # 1 + 0.4 + 1 s plus padding: hesitation kept inside the line
    assert split(x, sr, 6) is None       # too few pauses -> refuse rather than misalign


def test_speech_plan_maps_sources():
    from nuru.speech.plan import plan
    srcs = [p["src"] for p in plan("yor", include_omni=False)]
    assert "bibletts:yoruba:yor" in srcs and "fleurs:yo_ng:yor" in srcs
    assert all(p["commercial"] == "yes" for p in plan("yor", commercial_only=True, include_omni=False))


def test_data_policy_levels(monkeypatch):
    from nuru import policy
    monkeypatch.delenv("NURU_DATA_POLICY", raising=False)
    assert policy.current() == "open"
    assert policy.allowed("yes") and policy.allowed("review") and not policy.allowed("no")
    assert not policy.allowed("review", "commercial")
    assert policy.allowed("no", "all")
    monkeypatch.setenv("NURU_DATA_POLICY", "all")
    assert policy.allowed("no")


def test_plan_respects_policy():
    from nuru.speech.plan import plan
    open_srcs = [p["src"] for p in plan("yor", include_omni=False, policy="open")]
    all_srcs = [p["src"] for p in plan("yor", include_omni=False, policy="all")]
    assert "slr:slr86:yor" in open_srcs and "hf:naijavoices:yor:yor" not in open_srcs
    assert "hf:naijavoices:yor:yor" in all_srcs
