#!/bin/bash
#SBATCH --job-name=ag_frame_gate
#SBATCH --partition=cpuqs
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --time=02:00:00
#SBATCH --output=logs/slurm/%x-%j.out

set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$HOME/projects/Deep-DSGG}"
AG_ROOT="${AG_ROOT:-$HOME/ag}"
MISSING_OUT="${MISSING_OUT:-$REPO_ROOT/logs/slurm/ag_missing_frames-${SLURM_JOB_ID}.txt}"

mkdir -p "$REPO_ROOT/logs/slurm"
cd "$REPO_ROOT"

echo "[ag_frame_gate] repo_root=$REPO_ROOT"
echo "[ag_frame_gate] ag_root=$AG_ROOT"
echo "[ag_frame_gate] checking strict frame completeness"

python3 scripts/check_ag_frame_completeness.py \
  --ag-root "$AG_ROOT" \
  --missing-out "$MISSING_OUT"

echo "[ag_frame_gate] strict frame completeness passed"
