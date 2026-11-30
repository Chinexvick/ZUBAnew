import unicodedata

import numpy as np

from nuru import audio as A
from nuru.qc import gate
from nuru.segment import split
from nuru.text import has_digits, normalise, verbalise_numbers
from nuru import config

SR = 24000


def tone(sec, f=180.0, amp=0.3, sr=SR):
    t = np.arange(int(sec * sr)) / sr
    # voiced-like signal with harmonics so bandwidth reaches high frequencies
    x = sum(amp / k * np.sin(2 * np.pi * f * k * t) for k in range(1, 40))
    return (x / np.max(np.abs(x)) * amp).astype(np.float32)


def silence(sec, sr=SR):
    return np.zeros(int(sec * sr), dtype=np.float32) + 1e-5 * np.random.default_rng(0).standard_normal(int(sec * sr)).astype(np.float32)


def test_normalise_keeps_tone_marks_and_cleans_debris():
    raw = "Ọjọ́  ìrántí jẹ́ = nígbàgbogbo ,  ní May.."
    out = normalise(raw)
    assert out == unicodedata.normalize("NFC", "Ọjọ́ ìrántí jẹ́ nígbàgbogbo, ní May.")
    assert "́" in unicodedata.normalize("NFD", out)  # combining acute survives


def test_normalise_quotes_and_brackets():
    assert normalise("“Akwaaba” [noise] — welcome") == '"Akwaaba" - welcome'


def test_digits():
    assert has_digits("Kwata sau 20")
    assert not has_digits("ashirin")
    assert verbalise_numbers("I get 3 pikin", "en") == "I get three pikin"


def test_gate_passes_clean_and_rejects_bad():
    cfg = config.qc()
    x = np.concatenate([silence(0.3), tone(4.0), silence(0.3)])
    m = A.measure(x, SR, top_db=cfg["trim_top_db"], with_f0=False)
    assert gate(m, "Wɔabue kuntunkuni bi mu", cfg) is None
    assert gate(m, "Kwata 20", cfg) == "digits_in_text"
    short = A.measure(tone(0.5), SR, with_f0=False)
    assert gate(short, "Akwaaba o", cfg) == "too_short"
    clipped = np.clip(tone(4.0) * 10, -1, 1)
    assert gate(A.measure(clipped, SR, with_f0=False), "Akwaaba o", cfg) == "clipping"


def test_clean_output_level_and_rate():
    cfg = config.qc()
    x = np.concatenate([silence(1.0), tone(3.0, amp=0.05), silence(1.0)])
    y = A.clean(x, 48000 // 2, cfg["target_sr"], cfg["trim_top_db"], cfg["pad_sec"], cfg["loudness_lufs"])
    assert np.max(np.abs(y)) <= 0.97 + 1e-6
    assert len(y) / cfg["target_sr"] < 3.0 + 2 * cfg["pad_sec"] + 0.1  # silences trimmed


def test_split_long_passage_at_pauses():
    parts = [tone(6.0), silence(0.6), tone(9.0), silence(0.6), tone(7.5)]
    x = np.concatenate([silence(0.3)] + parts + [silence(0.3)])
    text = "A" * 40 + ". " + "B" * 60 + ". " + "C" * 50 + "."
    out = split(x, SR, text, max_sec=12.0, min_sec=2.0)
    assert out is not None and len(out) == 3
    assert [t[0] for _, t in out] == ["A", "B", "C"]


def test_split_refuses_when_no_pause():
    x = tone(40.0)
    assert split(x, SR, "One sentence. Two sentence. Three.", max_sec=12.0) is None


def test_frontend_flags_missing_tones():
    from nuru.frontend import prepare, tone_coverage
    assert tone_coverage("Ẹ káàárọ̀, ṣé dáadáa ni?") > 0.5
    t, w = prepare("E kaaro, se daadaa ni o?", "yor")
    # without a trained restorer Nuru warns; with one it restores the marks itself
    assert any(x.startswith("tones") for x in w) or any(x.startswith("orthography") for x in w)
    t, w = prepare("I get 2 pikin", "pcm")
    assert t == "I get two pikin" and not w
