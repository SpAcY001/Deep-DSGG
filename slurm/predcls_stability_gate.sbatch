#!/bin/bash
#SBATCH --job-name=predcls_stability_gate
#SBATCH --partition=cpuqs
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --time=00:45:00
#SBATCH --output=logs/slurm/%x-%j.out

set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$HOME/projects/Deep-DSGG}"
PRED_JOB_ID="${PRED_JOB_ID:-}"
STABILITY_MINUTES="${STABILITY_MINUTES:-20}"
PRED_LOG_FILE="${PRED_LOG_FILE:-$REPO_ROOT/logs/slurm/sttran_predcls-${PRED_JOB_ID}.out}"

if [ -z "$PRED_JOB_ID" ]; then
  echo "PRED_JOB_ID is required"
  exit 2
fi

mkdir -p "$REPO_ROOT/logs/slurm"
cd "$REPO_ROOT"

echo "[predcls_stability_gate] pred_job_id=$PRED_JOB_ID"
echo "[predcls_stability_gate] pred_log_file=$PRED_LOG_FILE"
echo "[predcls_stability_gate] stability_minutes=$STABILITY_MINUTES"

sleep "$((STABILITY_MINUTES * 60))"

pred_state="$(squeue -h -j "$PRED_JOB_ID" -o "%T" || true)"
if [ -z "$pred_state" ]; then
  # If no longer in queue, require successful completion.
  pred_state="$(sacct -n -P -j "$PRED_JOB_ID" --format=State | awk -F'|' 'NF{print $1; exit}')"
fi
echo "[predcls_stability_gate] pred_state=$pred_state"

case "$pred_state" in
  RUNNING|COMPLETING|COMPLETED)
    ;;
  *)
    echo "PredCLS is not in a stable state: $pred_state"
    exit 1
    ;;
esac

if [ ! -f "$PRED_LOG_FILE" ]; then
  echo "PredCLS log file not found: $PRED_LOG_FILE"
  exit 1
fi

python3 - "$PRED_LOG_FILE" <<'PY'
import re
import sys
from pathlib import Path

log_path = Path(sys.argv[1])
text = log_path.read_text(errors="ignore")
fatal_patterns = [
    r"FileNotFoundError",
    r"Traceback \(most recent call last\)",
    r"RuntimeError:",
    r"CUDA out of memory",
    r"ERROR conda\.cli\.main_run",
]
for pattern in fatal_patterns:
    if re.search(pattern, text):
        print("Fatal log pattern detected: {}".format(pattern))
        sys.exit(1)

print("PredCLS stability log scan passed.")
PY

echo "[predcls_stability_gate] passed"
