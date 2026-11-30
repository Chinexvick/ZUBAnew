"""Score a trained Nuru voice on its held-out sentences.

    python eval/evaluate.py --checkpoint runs/twi-kumasi-warm/best \
        --voice-dir data/build/voices/twi-kumasi-warm --asr-lang aka --out runs/twi-kumasi-warm/eval

Metrics (written to <out>/scores.json, audio to <out>/wavs):
  cer          Character error rate of an ASR model listening to Nuru vs the input text.
               Measures "does it say the right words". Lower is better.
  cer_human    Same ASR on the real recordings of those sentences: the floor the ASR itself reaches.
  speaker_sim  Cosine similarity between Nuru and the voice's reference recording,
               using Qwen3-TTS's own speaker encoder. Higher = sounds like the same person.
  rtf          Real-time factor of generation (seconds of compute per second of audio).

Naturalness (MOS) is not automated here on purpose: run the native-speaker
listening test in docs/EVALUATION.md before any voice ships.

ASR note: the default ASR (facebook/mms-1b-all) is CC-BY-NC. It is used only to
measure our models internally and is never part of the product.
"""
from __future__ import annotations

import argparse
import json
import time
from pathlib import Path

import jiwer
import librosa
import numpy as np
import soundfile as sf
import torch


def load_jsonl(p):
    return [json.loads(l) for l in Path(p).read_text(encoding="utf-8").splitlines() if l.strip()]


class ASR:
    def __init__(self, model_id: str, lang: str, device: str):
        from transformers import AutoProcessor, Wav2Vec2ForCTC
        self.proc = AutoProcessor.from_pretrained(model_id)
        self.model = Wav2Vec2ForCTC.from_pretrained(model_id).to(device).eval()
        if hasattr(self.proc.tokenizer, "set_target_lang"):
            self.proc.tokenizer.set_target_lang(lang)
            self.model.load_adapter(lang)
        self.device = device

    @torch.inference_mode()
    def __call__(self, wav: np.ndarray, sr: int) -> str:
        x = librosa.resample(wav, orig_sr=sr, target_sr=16000) if sr != 16000 else wav
        inp = self.proc(x, sampling_rate=16000, return_tensors="pt").to(self.device)
        ids = self.model(**inp).logits.argmax(-1)[0]
        return self.proc.decode(ids)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--checkpoint", required=True)
    p.add_argument("--voice-dir", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--asr-model", default="facebook/mms-1b-all")
    p.add_argument("--asr-lang", required=True, help="MMS code, e.g. yor, hau, ibo, swh, aka, ewe, pcm")
    p.add_argument("--n", type=int, default=50)
    p.add_argument("--device", default="cuda:0" if torch.cuda.is_available() else "cpu")
    a = p.parse_args()

    from qwen_tts import Qwen3TTSModel
    voice = json.loads((Path(a.voice_dir) / "voice.json").read_text(encoding="utf-8"))
    rows = load_jsonl(Path(a.voice_dir) / "val_raw.jsonl")[: a.n]
    tts = Qwen3TTSModel.from_pretrained(a.checkpoint, device_map=a.device,
                                        dtype=torch.bfloat16 if "cuda" in a.device else torch.float32)
    asr = ASR(a.asr_model, a.asr_lang, a.device)
    out = Path(a.out)
    (out / "wavs").mkdir(parents=True, exist_ok=True)

    ref, ref_sr = sf.read(voice["ref_audio"], dtype="float32")
    enc = tts.model.speaker_encoder

    def spk(wav, sr):
        from qwen_tts.core.models.modeling_qwen3_tts import mel_spectrogram
        x = librosa.resample(wav, orig_sr=sr, target_sr=24000) if sr != 24000 else wav
        mel = mel_spectrogram(torch.from_numpy(x).unsqueeze(0), n_fft=1024, num_mels=128, sampling_rate=24000,
                              hop_size=256, win_size=1024, fmin=0, fmax=12000).transpose(1, 2)
        with torch.inference_mode():
            e = enc(mel.to(tts.model.device).to(tts.model.dtype))[0].float()
        return e / e.norm()

    ref_e = spk(ref, ref_sr)
    hyps, hyps_h, refs, sims, gen_t, gen_s = [], [], [], [], 0.0, 0.0
    for r in rows:
        t0 = time.time()
        wavs, sr = tts.generate_custom_voice(text=r["text"], speaker=voice["voice"])
        gen_t += time.time() - t0
        w = wavs[0]
        gen_s += len(w) / sr
        sf.write(out / "wavs" / f"{r['id']}.wav", w, sr)
        human, hsr = sf.read(r["audio"], dtype="float32")
        refs.append(r["text"])
        hyps.append(asr(w, sr))
        hyps_h.append(asr(human, hsr))
        sims.append(float(spk(w, sr) @ ref_e))

    scores = {
        "voice": voice["voice"], "checkpoint": a.checkpoint, "n": len(rows),
        "cer": round(jiwer.cer([x.lower() for x in refs], [x.lower() for x in hyps]), 4),
        "cer_human": round(jiwer.cer([x.lower() for x in refs], [x.lower() for x in hyps_h]), 4),
        "speaker_sim": round(float(np.mean(sims)), 4),
        "rtf": round(gen_t / max(gen_s, 1e-6), 3),
        "asr_model": a.asr_model,
    }
    (out / "scores.json").write_text(json.dumps(scores, indent=2, ensure_ascii=False), encoding="utf-8")
    with open(out / "transcripts.tsv", "w", encoding="utf-8") as f:
        f.write("id\ttext\tasr_nuru\tasr_human\n")
        for r, h, hh in zip(rows, hyps, hyps_h):
            f.write(f"{r['id']}\t{r['text']}\t{h}\t{hh}\n")
    print(json.dumps(scores, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
