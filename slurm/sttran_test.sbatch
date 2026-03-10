#!/bin/bash
#SBATCH --job-name=sttran_test
#SBATCH --partition=gpuqm
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --gres=gpu:p100:1
#SBATCH --cpus-per-task=16
#SBATCH --mem=64G
#SBATCH --time=12:00:00
#SBATCH --output=logs/slurm/%x-%j.out

# Run STTran test.py for one mode. Set before sbatch:
#   export STTRAN_MODE=predcls|sgcls|sgdet
#   export STTRAN_MODEL_PATH=/abs/path/to/model_N.tar
# Optional: REPO_ROOT, AG_ROOT, ENV_NAME
#
# Example:
#   export STTRAN_MODE=sgdet
#   export STTRAN_MODEL_PATH=$HOME/projects/Deep-DSGG/external/STTran/data/model_9.tar
#   sbatch slurm/sttran_test.sbatch

set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$HOME/projects/Deep-DSGG}"
AG_ROOT="${AG_ROOT:-$HOME/ag}"
ENV_NAME="${ENV_NAME:-sttran-legacy}"
STTRAN_MODE="${STTRAN_MODE:?Set STTRAN_MODE to predcls, sgcls, or sgdet}"
STTRAN_MODEL_PATH="${STTRAN_MODEL_PATH:?Set STTRAN_MODEL_PATH to checkpoint .tar}"

if [[ ! -f "$STTRAN_MODEL_PATH" ]]; then
  echo "ERROR: model not found: $STTRAN_MODEL_PATH"
  exit 2
fi

mkdir -p "$REPO_ROOT/logs/slurm"
cd "$REPO_ROOT/external/STTran"

module load nvhpc-hpcx-cuda12/24.11
module load miniconda3/3

echo "[sttran_test] mode=$STTRAN_MODE"
echo "[sttran_test] model_path=$STTRAN_MODEL_PATH"
echo "[sttran_test] data_path=$AG_ROOT"

# Unbuffered so Slurm log shows progress
export PYTHONUNBUFFERED=1

conda run -n "$ENV_NAME" python -u test.py \
  -m "$STTRAN_MODE" \
  -datasize large \
  -data_path "$AG_ROOT" \
  -model_path "$STTRAN_MODEL_PATH"

echo "[sttran_test] finished"
