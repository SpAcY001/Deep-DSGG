#!/usr/bin/env bash
# Submit STTran test.py jobs. Usage:
#   bash scripts/submit_sttran_eval.sh              # submit SGDET test only (uses data/model_9.tar)
#   bash scripts/submit_sttran_eval.sh --all        # submit SGDET now; PredCLS/SGCLS if checkpoints exist
#   bash scripts/submit_sttran_eval.sh --retrain    # submit PredCLS+SGCLS save jobs then tests afterok
set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$HOME/projects/Deep-DSGG}"
cd "$REPO_ROOT"
mkdir -p logs/slurm

AG_ROOT="${AG_ROOT:-$HOME/ag}"
STTRAN_DIR="$REPO_ROOT/external/STTran"
SGDET_MODEL="$STTRAN_DIR/data/model_9.tar"
PREDCLS_MODEL="$STTRAN_DIR/data_predcls/model_9.tar"
SGCLS_MODEL="$STTRAN_DIR/data_sgcls/model_9.tar"

submit_test() {
  local mode="$1"
  local model="$2"
  if [[ ! -f "$model" ]]; then
    echo "Skip test $mode: missing $model"
    return 0
  fi
  export STTRAN_MODE="$mode"
  export STTRAN_MODEL_PATH="$model"
  export AG_ROOT
  sbatch slurm/sttran_test.sbatch
}

if [[ "${1:-}" == "--retrain" ]]; then
  echo "Submitting PredCLS save job..."
  PRED_JOB=$(sbatch --parsable slurm/sttran_predcls_save.sbatch)
  echo "PredCLS save job: $PRED_JOB"
  echo "Submitting SGCLS save job after PredCLS..."
  SGCLS_JOB=$(sbatch --parsable --dependency=afterok:"$PRED_JOB" slurm/sttran_sgcls_save.sbatch)
  echo "SGCLS save job: $SGCLS_JOB"
  echo "After SGCLS completes, run:"
  echo "  STTRAN_MODE=predcls STTRAN_MODEL_PATH=$PREDCLS_MODEL AG_ROOT=$AG_ROOT sbatch slurm/sttran_test.sbatch"
  echo "  STTRAN_MODE=sgcls STTRAN_MODEL_PATH=$SGCLS_MODEL AG_ROOT=$AG_ROOT sbatch slurm/sttran_test.sbatch"
  exit 0
fi

echo "Submitting SGDET test with $SGDET_MODEL"
if [[ ! -f "$SGDET_MODEL" ]]; then
  echo "ERROR: $SGDET_MODEL not found"
  exit 1
fi
submit_test sgdet "$SGDET_MODEL"

if [[ "${1:-}" == "--all" ]]; then
  submit_test predcls "$PREDCLS_MODEL"
  submit_test sgcls "$SGCLS_MODEL"
fi

echo "Done. Monitor: squeue -u \$USER"
echo "Logs: logs/slurm/sttran_test-*.out"
