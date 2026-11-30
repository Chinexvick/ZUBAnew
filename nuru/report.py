"""Markdown data report: what we kept, what we dropped and why, per language and speaker."""
from __future__ import annotations

from collections import Counter, defaultdict

from .text import charset


def build(clips: list[dict], rejected: list[dict], speakers: list[dict], voices: list[dict]) -> str:
    L = ["# Nuru voice data report", ""]
    total = len(clips) + len(rejected)
    hours = sum(c["duration_out"] for c in clips) / 3600
    L += [f"**{len(clips):,} of {total:,} clips kept ({len(clips) / max(total, 1):.0%}) · {hours:.2f} h of clean audio**", ""]

    L += ["## By language", "", "| Language | Kept | Rejected | Clean minutes | Speakers | Licence | Commercial |", "|---|---:|---:|---:|---:|---|---|"]
    by_k, by_r = defaultdict(list), Counter(r["language"] for r in rejected if "language" in r)
    for c in clips:
        by_k[c["language"]].append(c)
    for lang in sorted(set(by_k) | set(by_r)):
        cs = by_k.get(lang, [])
        lic = cs[0]["licence"] if cs else "-"
        com = cs[0]["commercial"] if cs else "-"
        L.append(f"| {lang} | {len(cs)} | {by_r.get(lang, 0)} | {sum(c['duration_out'] for c in cs) / 60:.1f} | "
                 f"{len({c['speaker'] for c in cs})} | {lic} | {com} |")

    L += ["", "## Why clips were rejected", "", "| Reason | Clips |", "|---|---:|"]
    for reason, n in Counter(r["reason"] for r in rejected).most_common():
        L.append(f"| {reason} | {n} |")

    L += ["", "## Speakers", "", "| Language | Speaker | Gender | Clips | Minutes | Median SNR dB | F0 Hz | F0 spread |", "|---|---|---|---:|---:|---:|---:|---:|"]
    for s in speakers:
        L.append(f"| {s['language']} | {s['speaker']} | {s['gender'] or '-'} | {s['clips']} | {s['minutes']} | "
                 f"{s['median_snr_db']} | {s['f0_hz']} | {s['f0_spread']} |")

    if voices:
        L += ["", "## Voices ready for fine-tuning", "", "| Voice | Speaker | Train / val clips | Minutes | Licence | Note |", "|---|---|---|---:|---|---|"]
        for v in voices:
            L.append(f"| {v['voice']} | {v['speaker']} | {v['train_clips']} / {v['val_clips']} | {v['minutes']} | "
                     f"{v['licence']} ({v['commercial']}) | {v['warning'] or 'ok'} |")

    L += ["", "## Characters seen per language", "",
          "Check these against each orthography: unexpected symbols usually mean transcription debris.", ""]
    for lang in sorted(by_k):
        cs = charset(c["text"] for c in by_k[lang])
        special = "".join(ch for ch in cs if not (ch.isascii() and (ch.isalnum() or ch in " .,;:!?'-\"")))
        L.append(f"- **{lang}** ({len(cs)} symbols). Non-ASCII / special: `{special or '-'}`")

    L += ["", "## Example transcripts (after normalisation)", ""]
    for lang in sorted(by_k):
        for c in by_k[lang][:3]:
            L.append(f"- `{lang}` {c['text']}")
    return "\n".join(L) + "\n"
