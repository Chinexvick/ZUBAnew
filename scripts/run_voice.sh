#!/usr/bin/env bash
# End-to-end on a GPU machine: data -> codec tokens -> fine-tune -> evaluate.
#   bash scripts/run_voice.sh twi twi-kumasi-warm aka
# args: <waxal language> <voice name from configs/voices.yaml> <MMS ASR code for eval>
set -euo pipefail
LANG_CODE=${1:?waxal language, e.g. twi}
VOICE=${2:?voice name, e.g. twi-kumasi-warm}
ASR_LANG=${3:?ASR code for evaluation, e.g. aka}
BASE=${BASE_MODEL:-Qwen/Qwen3-TTS-12Hz-1.7B-Base}
BUILD=${BUILD_DIR:-data/build_${LANG_CODE}}
RUN=${RUN_DIR:-runs/${VOICE}}

python -m nuru.cli build --waxal "${LANG_CODE}" --split train --out "${BUILD}" --workers "$(nproc)"
python training/prepare_codes.py --voice-dir "${BUILD}/voices/${VOICE}"
accelerate launch training/train_voice.py \
  --voice-dir "${BUILD}/voices/${VOICE}" --speaker-name "${VOICE}" --out "${RUN}" \
  --init-model "${BASE}" --batch-size "${BATCH:-4}" --grad-accum "${ACCUM:-8}" \
  --lr "${LR:-2e-5}" --epochs "${EPOCHS:-8}" --eval-every "${EVAL_EVERY:-200}"
python eval/evaluate.py --checkpoint "${RUN}/best" --voice-dir "${BUILD}/voices/${VOICE}" \
  --asr-lang "${ASR_LANG}" --out "${RUN}/eval"
echo "done: ${RUN}/best  scores: ${RUN}/eval/scores.json"
