#!/bin/bash
#SBATCH --job-name=sttran_sgcls_save
#SBATCH --partition=gpuqm
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --gres=gpu:p100:1
#SBATCH --cpus-per-task=32
#SBATCH --mem=128G
#SBATCH --time=4-00:00:00
#SBATCH --output=logs/slurm/%x-%j.out

# Train SGCLS into data_sgcls/ so checkpoints persist for test.py.
# Optional dependency: sbatch --dependency=afterok:<predcls_job> ... if you want ordering only.
# Evaluate after completion:
#   STTRAN_MODE=sgcls STTRAN_MODEL_PATH=$REPO_ROOT/external/STTran/data_sgcls/model_9.tar sbatch slurm/sttran_test.sbatch

set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$HOME/projects/Deep-DSGG}"
AG_ROOT="${AG_ROOT:-$HOME/ag}"
ENV_NAME="${ENV_NAME:-sttran-legacy}"
NUM_WORKERS="${NUM_WORKERS:-12}"
OMP_THREADS="${OMP_THREADS:-8}"
SAVE_PATH="${SAVE_PATH:-data_sgcls}"

mkdir -p "$REPO_ROOT/logs/slurm"
cd "$REPO_ROOT/external/STTran"
mkdir -p "$SAVE_PATH"

module load nvhpc-hpcx-cuda12/24.11
module load miniconda3/3

echo "[sttran_sgcls_save] save_path=$SAVE_PATH ag_root=$AG_ROOT"
export STTRAN_NUM_WORKERS="$NUM_WORKERS"
export OMP_NUM_THREADS="$OMP_THREADS"

conda run -n "$ENV_NAME" python train.py \
  -mode sgcls \
  -datasize large \
  -data_path "$AG_ROOT" \
  -save_path "$SAVE_PATH/"
