"""Fine-tune MADLAD-400 MT (Apache-2.0) on SMOL/GATITOS with LoRA, scoring chrF++ before/after.

Colab A100/L4:
    python recipes/mt/finetune_madlad.py --corpus data/text --langs yor,ibo,hau,swa,twi,ewe,pcm,zul \
        --model google/madlad400-3b-mt --out runs/mt-madlad3b-v1
CPU smoke test (tiny random model, no download):
    python recipes/mt/finetune_madlad.py --corpus ../data/text --langs yor --smoke --out /tmp/mt-smoke

Notes
- Only `commercial: yes` pairs are used (SMOL is CC-BY-4.0).
- Evaluation uses the corpus test split (document-disjoint from training) in both directions.
- MADLAD drops tone marks less than most MT models, but outputs into tonal languages can be
  passed through Nuru's restorer; the script reports chrF with and without it.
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

from eval.text_metrics import chrf  # noqa: E402
from recipes.mt.data import load_pairs, madlad_examples  # noqa: E402


def load_model(name: str, smoke: bool, device: str):
    from transformers import AutoTokenizer, T5Config, T5ForConditionalGeneration
    if smoke:
        from transformers import ByT5Tokenizer
        tok = ByT5Tokenizer()
        cfg = T5Config(vocab_size=tok.vocab_size + 3, d_model=64, d_ff=128, num_layers=2, num_heads=2,
                       d_kv=32, decoder_start_token_id=0, pad_token_id=0, eos_token_id=1)
        return tok, T5ForConditionalGeneration(cfg).to(device)
    tok = AutoTokenizer.from_pretrained(name)
    dtype = torch.bfloat16 if device.startswith("cuda") and torch.cuda.is_bf16_supported() else torch.float32
    model = T5ForConditionalGeneration.from_pretrained(name, torch_dtype=dtype).to(device)
    return tok, model


def add_lora(model, r: int):
    from peft import LoraConfig, get_peft_model
    cfg = LoraConfig(r=r, lora_alpha=2 * r, lora_dropout=0.05, task_type="SEQ_2_SEQ_LM",
                     target_modules=["q", "k", "v", "o", "wi_0", "wi_1", "wo"])
    model = get_peft_model(model, cfg)
    model.print_trainable_parameters()
    return model


@torch.no_grad()
def translate(model, tok, srcs, device, bs=16, max_new=256):
    model.eval()
    out = []
    for i in range(0, len(srcs), bs):
        enc = tok(srcs[i:i + bs], return_tensors="pt", padding=True, truncation=True, max_length=256).to(device)
        gen = model.generate(**enc, max_new_tokens=max_new, num_beams=4)
        out.extend(tok.batch_decode(gen, skip_special_tokens=True))
    return out


def evaluate(model, tok, pairs, device, limit=300):
    from nuru.lang import resolve
    rng = random.Random(0)
    pairs = [p for p in pairs if p["kind"] == "sentence"]
    rng.shuffle(pairs)
    res = {}
    for lang in sorted({p["lang"] for p in pairs}):
        ps = [p for p in pairs if p["lang"] == lang][:limit]
        code = resolve(lang).ext("madlad") or resolve(lang).ext("iso1") or lang
        to_xx = translate(model, tok, [f"<2{code}> {p['en']}" for p in ps], device)
        refs = [p["xx"] for p in ps]
        res[f"en->{lang}"] = chrf(to_xx, refs)
        back = translate(model, tok, [f"<2en> {p['xx']}" for p in ps], device)
        res[f"{lang}->en"] = chrf(back, [p["en"] for p in ps])
        try:
            from nuru import engine
            r = engine.restorer(lang)
            if r is not None:
                res[f"en->{lang}+restore"] = chrf(r.restore_batch(to_xx), refs)
        except Exception:
            pass
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", type=Path, required=True)
    ap.add_argument("--langs", required=True)
    ap.add_argument("--model", default="google/madlad400-3b-mt")
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--epochs", type=float, default=2)
    ap.add_argument("--batch", type=int, default=16)
    ap.add_argument("--grad-accum", type=int, default=2)
    ap.add_argument("--lr", type=float, default=3e-4)
    ap.add_argument("--lora-r", type=int, default=32)
    ap.add_argument("--eval-limit", type=int, default=300)
    ap.add_argument("--smoke", action="store_true")
    a = ap.parse_args()
    device = "cuda" if torch.cuda.is_available() else "cpu"
    langs = a.langs.split(",")
    a.out.mkdir(parents=True, exist_ok=True)

    train_pairs = load_pairs(a.corpus, langs, "train")
    test_pairs = load_pairs(a.corpus, langs, "test", include_terms=False)
    if a.smoke:
        train_pairs, test_pairs, a.eval_limit = train_pairs[:64], test_pairs[:8], 8
    train_ex = madlad_examples(train_pairs)
    print(f"train examples {len(train_ex)}, test pairs {len(test_pairs)}")

    tok, model = load_model(a.model, a.smoke, device)
    before = evaluate(model, tok, test_pairs, device, a.eval_limit) if not a.smoke else {}
    print("before", before)
    if not a.smoke:
        model = add_lora(model, a.lora_r)
        model.gradient_checkpointing_enable()
        model.enable_input_require_grads()
    params = [p for p in model.parameters() if p.requires_grad]
    opt = torch.optim.AdamW(params, lr=a.lr, weight_decay=0.0)
    steps = math.ceil(len(train_ex) / a.batch * a.epochs / a.grad_accum)
    sched = torch.optim.lr_scheduler.LambdaLR(
        opt, lambda s: min(1.0, (s + 1) / max(1, steps // 20)) * max(0.0, 1 - s / max(1, steps)))
    model.train()
    step, t0, i = 0, time.time(), 0
    order = list(range(len(train_ex)))
    while step < steps:
        for _ in range(a.grad_accum):
            if i >= len(order):
                random.shuffle(order)
                i = 0
            batch = [train_ex[k] for k in order[i:i + a.batch]]
            i += a.batch
            enc = tok([s for s, _ in batch], return_tensors="pt", padding=True, truncation=True, max_length=256)
            lab = tok([t for _, t in batch], return_tensors="pt", padding=True, truncation=True, max_length=256).input_ids
            lab[lab == tok.pad_token_id] = -100
            loss = model(**enc.to(device), labels=lab.to(device)).loss / a.grad_accum
            loss.backward()
        torch.nn.utils.clip_grad_norm_(params, 1.0)
        opt.step()
        sched.step()
        opt.zero_grad()
        step += 1
        if step % 20 == 0 or step == steps:
            print(f"step {step}/{steps} loss {loss.item() * a.grad_accum:.4f} {(time.time()-t0)/60:.1f} min", flush=True)
    model.save_pretrained(a.out / "adapter" if not a.smoke else a.out / "smoke")
    after = evaluate(model, tok, test_pairs, device, a.eval_limit)
    print("after", after)
    (a.out / "metrics.json").write_text(json.dumps({"before": before, "after": after}, indent=1))
    if not a.smoke:
        from nuru.registry import register
        register(f"mt-{a.out.name}", "translation", a.model,
                 [{"name": "google/smol", "licence": "CC-BY-4.0", "commercial": "yes"}],
                 {"before": before, "after": after}, vars(a) | {"corpus": str(a.corpus), "out": str(a.out)},
                 languages=langs)


if __name__ == "__main__":
    main()
