#!/bin/bash
#SBATCH --job-name=sttran_predcls
#SBATCH --partition=gpuqm
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --gres=gpu:p100:1
#SBATCH --cpus-per-task=32
#SBATCH --mem=128G
#SBATCH --time=4-00:00:00
#SBATCH --output=logs/slurm/%x-%j.out

set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$HOME/projects/Deep-DSGG}"
AG_ROOT="${AG_ROOT:-$HOME/ag}"
ENV_NAME="${ENV_NAME:-sttran-legacy}"
NUM_WORKERS="${NUM_WORKERS:-12}"
OMP_THREADS="${OMP_THREADS:-8}"

mkdir -p "$REPO_ROOT/logs/slurm"
cd "$REPO_ROOT/external/STTran"

module load nvhpc-hpcx-cuda12/24.11
module load miniconda3/3

echo "[sttran_predcls] repo_root=$REPO_ROOT"
echo "[sttran_predcls] ag_root=$AG_ROOT"
echo "[sttran_predcls] env_name=$ENV_NAME"
echo "[sttran_predcls] num_workers=$NUM_WORKERS"
echo "[sttran_predcls] omp_threads=$OMP_THREADS"

export STTRAN_NUM_WORKERS="$NUM_WORKERS"
export OMP_NUM_THREADS="$OMP_THREADS"

conda run -n "$ENV_NAME" python train.py \
  -mode predcls \
  -datasize large \
  -data_path "$AG_ROOT"
