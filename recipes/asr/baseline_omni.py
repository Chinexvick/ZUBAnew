"""Score Meta Omnilingual ASR (Apache-2.0) on our held-out speech, before any fine-tuning.

    pip install omnilingual-asr
    python recipes/asr/baseline_omni.py --manifest data/twi_train/clips.jsonl --model omniASR_CTC_1B \
        --limit 300 --out runs/asr-baseline-twi.json

The manifest is any Nuru clips.jsonl (fields: audio, text, language). Reports WER/CER
mark-sensitive (tones and special letters must be right) and keyboard-insensitive
(ignores marks) so we can see how much error is orthographic vs. acoustic, and the
effect of running Nuru's restorer on the transcript.
"""
import argparse
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from eval.text_metrics import cer, wer  # noqa: E402
from nuru.lang import resolve  # noqa: E402


def omni_code(lang: str, supported: set) -> str | None:
    lg = resolve(lang)
    for cand in (lg.ext("omni"), f"{lg.code}_{lg.script}"):
        if cand and cand in supported:
            return cand
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", type=Path, required=True)
    ap.add_argument("--model", default="omniASR_CTC_1B")
    ap.add_argument("--limit", type=int, default=300)
    ap.add_argument("--batch", type=int, default=8)
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    from omnilingual_asr.models.inference.pipeline import ASRInferencePipeline
    from omnilingual_asr.models.wav2vec2_llama.lang_ids import supported_langs

    rows = [json.loads(l) for l in a.manifest.open(encoding="utf-8")]
    random.Random(0).shuffle(rows)
    rows = [r for r in rows if r.get("duration_out", 0) < 39][: a.limit]   # model accepts < 40 s
    pipe = ASRInferencePipeline(model_card=a.model)
    sup = set(supported_langs)
    by_lang = {}
    for r in rows:
        by_lang.setdefault(r["language"], []).append(r)
    report = {"model": a.model, "languages": {}}
    for lang, rs in by_lang.items():
        code = omni_code(lang, sup)
        hyps = pipe.transcribe([r["audio"] for r in rs], lang=[code] * len(rs) if code else None,
                               batch_size=a.batch)
        refs = [r["text"] for r in rs]
        m = {"n": len(rs), "omni_lang": code,
             "wer": wer(hyps, refs), "cer": cer(hyps, refs),
             "wer_keyboard": wer(hyps, refs, lang, True), "cer_keyboard": cer(hyps, refs, lang, True)}
        try:
            from nuru import engine
            rst = engine.restorer(lang)
            if rst is not None:
                fixed = rst.restore_batch(hyps)
                m["wer_restored"], m["cer_restored"] = wer(fixed, refs), cer(fixed, refs)
        except Exception as e:  # restorer optional
            m["restore_error"] = str(e)
        m["examples"] = [{"ref": r, "hyp": h} for r, h in list(zip(refs, hyps))[:5]]
        report["languages"][lang] = m
        print(lang, {k: v for k, v in m.items() if k != "examples"}, flush=True)
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text(json.dumps(report, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
