# Adapted from QwenLM/Qwen3-TTS finetuning/sft_12hz.py (Apache-2.0).
# Changes for Nuru: validation loss, warmup + cosine LR, best-checkpoint saving,
# step-based eval, text_projection applied as at inference, configurable attention (works without flash-attn), CPU smoke mode,
# JSON training log.
"""Fine-tune one Nuru voice on Qwen3-TTS-12Hz-Base.

    accelerate launch training/train_voice.py \
        --voice-dir data/build/voices/twi-kumasi-warm \
        --speaker-name twi-kumasi-warm --out runs/twi-kumasi-warm
"""
from __future__ import annotations

import argparse
import json
import math
import os
import shutil
import sys
import time
from pathlib import Path

import torch
from accelerate import Accelerator
from safetensors.torch import save_file
from torch.optim import AdamW
from torch.utils.data import DataLoader
from transformers import AutoConfig

sys.path.insert(0, str(Path(__file__).parent))
from qwen_dataset import TTSDataset  # noqa: E402
from qwen_tts.inference.qwen3_tts_model import Qwen3TTSModel  # noqa: E402

SPEAKER_SLOT = 3000  # codec-embedding row the voice's speaker vector is written to


def load_jsonl(p):
    return [json.loads(l) for l in Path(p).read_text(encoding="utf-8").splitlines() if l.strip()]


def step_loss(model, batch, fixed_spk=None):
    input_ids = batch["input_ids"]
    codec_ids = batch["codec_ids"]
    text_mask = batch["text_embedding_mask"]
    codec_emb_mask = batch["codec_embedding_mask"]
    attn = batch["attention_mask"]
    labels0 = batch["codec_0_labels"]
    codec_mask = batch["codec_mask"]

    spk = model.speaker_encoder(batch["ref_mels"].to(model.device).to(model.dtype)).detach()
    if fixed_spk is not None:
        spk = fixed_spk.expand_as(spk)

    # Inference passes text embeddings through talker.text_projection; the upstream SFT
    # script skips it, which breaks the 0.6B model (2048 -> 1024) and trains the 1.7B
    # model on inputs it never sees at inference. We match inference.
    emb = model.talker.text_projection(model.talker.model.text_embedding(input_ids[:, :, 0])) * text_mask
    cemb = model.talker.model.codec_embedding(input_ids[:, :, 1]) * codec_emb_mask
    cemb[:, 6, :] = spk
    emb = emb + cemb
    for i in range(1, 16):
        e = model.talker.code_predictor.get_input_embeddings()[i - 1](codec_ids[:, :, i])
        emb = emb + e * codec_mask.unsqueeze(-1)

    out = model.talker(inputs_embeds=emb[:, :-1, :], attention_mask=attn[:, :-1], labels=labels0[:, 1:],
                       output_hidden_states=True)
    hidden = out.hidden_states[0][-1]
    _, sub_loss = model.talker.forward_sub_talker_finetune(codec_ids[codec_mask], hidden[codec_mask[:, :-1]])
    return out.loss + 0.3 * sub_loss, spk


def lineage_of(voice_dir) -> dict:
    """Licence lineage of the training data, carried into every checkpoint so serving can apply
    the data policy (commercial / open / all) and the dashboard's per-voice switches."""
    for name in ("voice.json", "language_set.json"):
        p = Path(voice_dir) / name
        if p.exists():
            j = json.loads(p.read_text(encoding="utf-8"))
            return {"commercial": j.get("commercial", "review"), "licence": j.get("licence"),
                    "source": j.get("source"), "speakers": j.get("speakers")}
    return {"commercial": "review"}


def save_checkpoint(accelerator, model, base_path, out_dir, speaker, spk_vec, language, multi=False, lineage=None):
    out_dir = Path(out_dir)
    if out_dir.exists():
        shutil.rmtree(out_dir)
    shutil.copytree(base_path, out_dir, ignore=shutil.ignore_patterns("*.safetensors", "*.bin"))
    cfg = json.loads((Path(base_path) / "config.json").read_text(encoding="utf-8"))
    if multi:
        # language-adapted *base* model: keeps the speaker encoder so it can clone any native
        # speaker from a reference clip, and serves as --init-model for single-voice fine-tunes
        cfg["nuru"] = {"language_adapted": language, "saved": time.strftime("%Y-%m-%d %H:%M"), **(lineage or {})}
        (out_dir / "config.json").write_text(json.dumps(cfg, indent=2, ensure_ascii=False), encoding="utf-8")
        sd = {k: v.detach().to("cpu") for k, v in accelerator.unwrap_model(model).state_dict().items()}
        save_file(sd, str(out_dir / "model.safetensors"))
        return
    cfg["tts_model_type"] = "custom_voice"
    tc = cfg.get("talker_config", {})
    tc["spk_id"] = {speaker: SPEAKER_SLOT}
    tc["spk_is_dialect"] = {speaker: False}
    cfg["talker_config"] = tc
    cfg["nuru"] = {"voice": speaker, "language": language, "saved": time.strftime("%Y-%m-%d %H:%M"), **(lineage or {})}
    (out_dir / "config.json").write_text(json.dumps(cfg, indent=2, ensure_ascii=False), encoding="utf-8")
    sd = {k: v.detach().to("cpu") for k, v in accelerator.unwrap_model(model).state_dict().items()
          if not k.startswith("speaker_encoder")}
    w = sd["talker.model.codec_embedding.weight"]
    w[SPEAKER_SLOT] = spk_vec[0].detach().to(w.device).to(w.dtype)
    save_file(sd, str(out_dir / "model.safetensors"))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--voice-dir", required=True)
    p.add_argument("--speaker-name", required=True)
    p.add_argument("--multi-speaker", action="store_true",
                   help="language adaptation on many native speakers (each row uses its own speaker's reference); "
                        "saves a base model for cloning / later single-voice fine-tunes")
    p.add_argument("--out", required=True)
    p.add_argument("--init-model", default="Qwen/Qwen3-TTS-12Hz-1.7B-Base")
    p.add_argument("--batch-size", type=int, default=4)
    p.add_argument("--grad-accum", type=int, default=8)
    p.add_argument("--lr", type=float, default=2e-5)
    p.add_argument("--warmup-steps", type=int, default=100)
    p.add_argument("--epochs", type=int, default=8)
    p.add_argument("--eval-every", type=int, default=200)
    p.add_argument("--attn", default="flash_attention_2", help="flash_attention_2 | sdpa | eager")
    p.add_argument("--precision", default="bf16", help="bf16 | no")
    p.add_argument("--optim", default="adamw", help="adamw | adamw8bit (bitsandbytes; fits 1.7B on 24 GB GPUs)")
    p.add_argument("--grad-checkpointing", action="store_true", help="trade speed for memory")
    p.add_argument("--smoke", type=int, default=0, help="run N optimizer steps on CPU/GPU and exit (no save)")
    p.add_argument("--trainable", default="", help="regex of parameter names to train (default: all but speaker encoder);"
                   " e.g. 'talker.model.layers.2[67]|codec_head' for low-memory runs")
    a = p.parse_args()

    acc = Accelerator(gradient_accumulation_steps=a.grad_accum, mixed_precision=a.precision)
    from huggingface_hub import snapshot_download
    base_path = a.init_model if os.path.isdir(a.init_model) else snapshot_download(a.init_model)

    dtype = torch.bfloat16 if a.precision == "bf16" else torch.float32
    try:
        qwen = Qwen3TTSModel.from_pretrained(base_path, torch_dtype=dtype, attn_implementation=a.attn)
    except Exception as e:
        acc.print(f"attention '{a.attn}' unavailable ({e}); falling back to sdpa")
        qwen = Qwen3TTSModel.from_pretrained(base_path, torch_dtype=dtype, attn_implementation="sdpa")
    config = AutoConfig.from_pretrained(base_path)

    vdir = Path(a.voice_dir)
    train_rows = load_jsonl(vdir / "train_with_codes.jsonl")
    val_path = vdir / "val_with_codes.jsonl"
    val_rows = load_jsonl(val_path) if val_path.exists() else []
    language = train_rows[0].get("language", "auto")
    train_ds = TTSDataset(train_rows, qwen.processor, config)
    train_dl = DataLoader(train_ds, batch_size=a.batch_size, shuffle=True, collate_fn=train_ds.collate_fn)
    val_dl = None
    if val_rows:
        val_ds = TTSDataset(val_rows, qwen.processor, config)
        val_dl = DataLoader(val_ds, batch_size=a.batch_size, shuffle=False, collate_fn=val_ds.collate_fn)

    model = qwen.model
    import re
    pat = re.compile(a.trainable) if a.trainable else None
    params = []
    for n, p_ in model.named_parameters():
        train_it = not n.startswith("speaker_encoder") and (pat is None or bool(pat.search(n)))
        p_.requires_grad_(train_it)
        if train_it:
            params.append(p_)
    acc.print(json.dumps({"trainable_params_M": round(sum(x.numel() for x in params) / 1e6, 1)}))
    if a.grad_checkpointing and hasattr(model.talker, "gradient_checkpointing_enable"):
        model.talker.gradient_checkpointing_enable()
    if a.optim == "adamw8bit":
        import bitsandbytes as bnb
        opt = bnb.optim.AdamW8bit(params, lr=a.lr, weight_decay=0.01, betas=(0.9, 0.98))
    else:
        opt = AdamW(params, lr=a.lr, weight_decay=0.01, betas=(0.9, 0.98))
    total = max(1, math.ceil(len(train_dl) / a.grad_accum) * a.epochs)
    sched = torch.optim.lr_scheduler.LambdaLR(
        opt, lambda s: min(1.0, (s + 1) / a.warmup_steps) * 0.5 * (1 + math.cos(math.pi * min(s, total) / total)))
    model, opt, train_dl, sched = acc.prepare(model, opt, train_dl, sched)
    if val_dl is not None:
        val_dl = acc.prepare(val_dl)

    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    log = open(out / "train_log.jsonl", "a", encoding="utf-8")
    spk_vec, best, step = None, float("inf"), 0

    def evaluate():
        if val_dl is None:
            return float("nan")
        model.eval()
        losses = []
        with torch.no_grad():
            for b in val_dl:
                l, _ = step_loss(model, b, spk_vec)
                losses.append(acc.gather(l.detach()).mean().item())
        model.train()
        return sum(losses) / max(1, len(losses))

    model.train()
    for epoch in range(a.epochs):
        for batch in train_dl:
            with acc.accumulate(model):
                loss, spk = step_loss(model, batch)
                if spk_vec is None and not a.multi_speaker:
                    spk_vec = spk[:1].detach()  # one fixed speaker vector for the voice (ref audio is shared)
                acc.backward(loss)
                if acc.sync_gradients:
                    acc.clip_grad_norm_(model.parameters(), 1.0)
                opt.step()
                sched.step()
                opt.zero_grad()
            if acc.sync_gradients:
                step += 1
                rec = {"epoch": epoch, "step": step, "loss": round(loss.item(), 4), "lr": sched.get_last_lr()[0]}
                if step % 10 == 0 or a.smoke:
                    acc.print(json.dumps(rec))
                if a.smoke and step >= a.smoke:
                    acc.print(json.dumps({"smoke_ok": True, "val_loss": evaluate()}))
                    return
                if step % a.eval_every == 0:
                    rec["val_loss"] = evaluate()
                    acc.print(json.dumps(rec))
                    if rec["val_loss"] < best and acc.is_main_process:
                        best = rec["val_loss"]
                        save_checkpoint(acc, model, base_path, out / "best", a.speaker_name, spk_vec, language, a.multi_speaker, lineage_of(a.voice_dir))
                if acc.is_main_process:
                    log.write(json.dumps(rec) + "\n")
                    log.flush()
        if acc.is_main_process:
            vl = evaluate()
            acc.print(json.dumps({"epoch_end": epoch, "val_loss": vl}))
            save_checkpoint(acc, model, base_path, out / f"epoch-{epoch}", a.speaker_name, spk_vec, language, a.multi_speaker, lineage_of(a.voice_dir))
            if vl < best:
                best = vl
                save_checkpoint(acc, model, base_path, out / "best", a.speaker_name, spk_vec, language, a.multi_speaker, lineage_of(a.voice_dir))


if __name__ == "__main__":
    main()
