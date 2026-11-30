# Onboarding a language into Nuru, one language at a time

The same 8 steps for every language, from Yoruba to a language with no data at all.

| # | Step | Command / owner | Done when |
|---|---|---|---|
| 1 | **Register** the language: codes, script, tone type, special letters, keyboard folding | `configs/lang/registry.yaml` + language reviewer | `nuru.lang.get("<code>")` works; reviewer signs the letters list |
| 2 | **Text**: build the corpus (SMOL/GATITOS, plus reviewed local text) | `python -m nuru.corpus.build --out data/text --sources smol --langs <code>` | ≥ 3,000 clean sentences, or reviewer-written text |
| 3 | **Find native speech** | `python -m nuru.speech.plan <code>` / `docs/reports/speech_coverage.md` | Tier known (S / A / B / C) |
| 4 | **Record** if Tier B/C, or for flagship voices | `python -m nuru.speech.scripts …` + `docs/RECORDING_KIT.md` | 2 lead talents + 20–50 community speakers recorded and QC'd |
| 5 | **Build data** from all sources | `python -m nuru.cli build $(python -m nuru.speech.plan <code>) --out data/build_<code>` | REPORT.md reviewed; listen to every speaker's reference clip |
| 6 | **Train**: language adaptation on all native speakers, then one voice per speaker | Colab notebook steps 5b–7 | Best checkpoints saved to Drive |
| 7 | **Text front-end**: restorer (tonal languages), number reader, lexicon | `train_restore.py`, `tests/numbers/<code>.tsv`, `configs/lexicon/<code>.tsv` | Number sheet signed by the reviewer; restorer beats the dictionary baseline |
| 8 | **Gate** | `eval/evaluate.py` + native listening test + tone pairs | ASR intelligibility, MOS ≥ 4.0, tone accuracy ≥ 95 % |

Only after step 8 is a voice listed in `/v1/nuru/voices`. Each step writes a file into the
repo or the model registry, so anyone can see where any language stands.
