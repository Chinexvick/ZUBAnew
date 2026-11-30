"""LoRA supervised fine-tuning of an open Apache-2.0 instruction model on Nuru SFT data.

Colab A100:
    pip install peft
    python recipes/llm/sft_lora.py --data runs/sft-v1 --model Qwen/Qwen3-4B-Instruct-2507 --out runs/nuru-brain-v0
Check for the newest Apache-2.0 Qwen (or equivalent) instruction model before training and
record it in the model card. Loss is computed on assistant tokens only.
"""
import argparse
import json
import math
import random
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
import torch  # noqa: E402


def encode(tok, messages, max_len):
    prompt = tok.apply_chat_template(messages[:-1], tokenize=False, add_generation_prompt=True)
    full = prompt + messages[-1]["content"] + (tok.eos_token or "")
    p_ids = tok(prompt, add_special_tokens=False).input_ids
    ids = tok(full, add_special_tokens=False).input_ids[:max_len]
    labels = [-100] * min(len(p_ids), len(ids)) + ids[len(p_ids):]
    return ids, labels[: len(ids)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", type=Path, required=True)
    ap.add_argument("--model", required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--epochs", type=float, default=1)
    ap.add_argument("--batch", type=int, default=8)
    ap.add_argument("--grad-accum", type=int, default=4)
    ap.add_argument("--lr", type=float, default=1e-4)
    ap.add_argument("--lora-r", type=int, default=64)
    ap.add_argument("--max-len", type=int, default=512)
    a = ap.parse_args()
    from peft import LoraConfig, get_peft_model
    from transformers import AutoModelForCausalLM, AutoTokenizer

    tok = AutoTokenizer.from_pretrained(a.model)
    tok.pad_token = tok.pad_token or tok.eos_token
    model = AutoModelForCausalLM.from_pretrained(a.model, torch_dtype=torch.bfloat16, device_map="auto")
    model.gradient_checkpointing_enable()
    model.enable_input_require_grads()
    model = get_peft_model(model, LoraConfig(r=a.lora_r, lora_alpha=a.lora_r, lora_dropout=0.05, task_type="CAUSAL_LM",
                                             target_modules=["q_proj", "k_proj", "v_proj", "o_proj",
                                                             "gate_proj", "up_proj", "down_proj"]))
    model.print_trainable_parameters()
    rows = [json.loads(l) for l in open(a.data / "train.jsonl", encoding="utf-8")]
    data = [encode(tok, r["messages"], a.max_len) for r in rows]
    steps = math.ceil(len(data) * a.epochs / (a.batch * a.grad_accum))
    opt = torch.optim.AdamW([p for p in model.parameters() if p.requires_grad], lr=a.lr)
    sched = torch.optim.lr_scheduler.LambdaLR(
        opt, lambda s: min(1.0, (s + 1) / max(1, steps // 30)) * 0.5 * (1 + math.cos(math.pi * min(1.0, s / steps))))
    model.train()
    order, i, t0 = list(range(len(data))), 0, time.time()
    random.shuffle(order)
    for step in range(steps):
        for _ in range(a.grad_accum):
            if i + a.batch > len(order):
                random.shuffle(order)
                i = 0
            b = [data[k] for k in order[i:i + a.batch]]
            i += a.batch
            L = max(len(x) for x, _ in b)
            ids = torch.tensor([x + [tok.pad_token_id] * (L - len(x)) for x, _ in b], device=model.device)
            lab = torch.tensor([y + [-100] * (L - len(y)) for _, y in b], device=model.device)
            att = (torch.arange(L, device=model.device)[None] < torch.tensor([len(x) for x, _ in b], device=model.device)[:, None]).long()
            loss = model(input_ids=ids, attention_mask=att, labels=lab).loss / a.grad_accum
            loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        sched.step()
        opt.zero_grad()
        if step % 20 == 0:
            print(f"step {step}/{steps} loss {loss.item() * a.grad_accum:.4f} {(time.time()-t0)/60:.1f} min", flush=True)
    model.save_pretrained(a.out / "adapter")
    tok.save_pretrained(a.out / "adapter")
    print("saved", a.out / "adapter")


if __name__ == "__main__":
    main()
