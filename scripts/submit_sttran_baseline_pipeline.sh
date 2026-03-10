#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FRAME_DUMP_JOB_ID="${1:-}"
AG_ROOT="${AG_ROOT:-$HOME/ag}"
ENV_NAME="${ENV_NAME:-sttran-legacy}"
GPU_PARTITION="${GPU_PARTITION:-gpuqm}"
CPU_PARTITION="${CPU_PARTITION:-cpuqs}"
STABILITY_MINUTES="${STABILITY_MINUTES:-20}"
NUM_WORKERS="${NUM_WORKERS:-12}"
OMP_THREADS="${OMP_THREADS:-8}"
LOG_DIR="${ROOT_DIR}/logs/slurm"

if [ -z "$FRAME_DUMP_JOB_ID" ]; then
  echo "Usage: bash scripts/submit_sttran_baseline_pipeline.sh <frame_dump_job_id>"
  exit 1
fi

mkdir -p "$LOG_DIR"

submit_and_get_job_id() {
  local output
  output="$("$@")"
  echo "$output" >&2
  echo "$output" | awk '{print $4}'
}

echo "Submitting baseline pipeline with dependencies..."
echo "frame_dump_job_id=$FRAME_DUMP_JOB_ID"
echo "ag_root=$AG_ROOT"
echo "env_name=$ENV_NAME"
echo "gpu_partition=$GPU_PARTITION"
echo "cpu_partition=$CPU_PARTITION"
echo "stability_minutes=$STABILITY_MINUTES"
echo "num_workers=$NUM_WORKERS"
echo "omp_threads=$OMP_THREADS"

frame_gate_job_id="$(
  submit_and_get_job_id \
    sbatch \
      --partition="$CPU_PARTITION" \
      --dependency="afterok:${FRAME_DUMP_JOB_ID}" \
      --chdir="$ROOT_DIR" \
      --export="ALL,REPO_ROOT=$ROOT_DIR,AG_ROOT=$AG_ROOT" \
      "$ROOT_DIR/slurm/ag_frame_gate.sbatch"
)"

predcls_job_id="$(
  submit_and_get_job_id \
    sbatch \
      --partition="$GPU_PARTITION" \
      --dependency="afterok:${frame_gate_job_id}" \
      --chdir="$ROOT_DIR" \
      --export="ALL,REPO_ROOT=$ROOT_DIR,AG_ROOT=$AG_ROOT,ENV_NAME=$ENV_NAME,NUM_WORKERS=$NUM_WORKERS,OMP_THREADS=$OMP_THREADS" \
      "$ROOT_DIR/slurm/sttran_predcls.sbatch"
)"

predcls_log_file="${LOG_DIR}/sttran_predcls-${predcls_job_id}.out"
predcls_stability_job_id="$(
  submit_and_get_job_id \
    sbatch \
      --partition="$CPU_PARTITION" \
      --dependency="after:${predcls_job_id}" \
      --chdir="$ROOT_DIR" \
      --export="ALL,REPO_ROOT=$ROOT_DIR,PRED_JOB_ID=$predcls_job_id,PRED_LOG_FILE=$predcls_log_file,STABILITY_MINUTES=$STABILITY_MINUTES" \
      "$ROOT_DIR/slurm/predcls_stability_gate.sbatch"
)"

sgcls_job_id="$(
  submit_and_get_job_id \
    sbatch \
      --partition="$GPU_PARTITION" \
      --dependency="afterok:${predcls_job_id},afterok:${predcls_stability_job_id}" \
      --chdir="$ROOT_DIR" \
      --export="ALL,REPO_ROOT=$ROOT_DIR,AG_ROOT=$AG_ROOT,ENV_NAME=$ENV_NAME,NUM_WORKERS=$NUM_WORKERS,OMP_THREADS=$OMP_THREADS" \
      "$ROOT_DIR/slurm/sttran_sgcls.sbatch"
)"

sgdet_job_id="$(
  submit_and_get_job_id \
    sbatch \
      --partition="$GPU_PARTITION" \
      --dependency="afterok:${sgcls_job_id}" \
      --chdir="$ROOT_DIR" \
      --export="ALL,REPO_ROOT=$ROOT_DIR,AG_ROOT=$AG_ROOT,ENV_NAME=$ENV_NAME,NUM_WORKERS=$NUM_WORKERS,OMP_THREADS=$OMP_THREADS" \
      "$ROOT_DIR/slurm/sttran_sgdet.sbatch"
)"

echo ""
echo "Pipeline submitted:"
echo "  frame_dump_job_id         : $FRAME_DUMP_JOB_ID"
echo "  frame_gate_job_id         : $frame_gate_job_id"
echo "  predcls_job_id            : $predcls_job_id"
echo "  predcls_stability_job_id  : $predcls_stability_job_id"
echo "  sgcls_job_id              : $sgcls_job_id"
echo "  sgdet_job_id              : $sgdet_job_id"
echo ""
echo "Track jobs with:"
echo "  squeue -u \$USER"
echo "  sacct -j ${frame_gate_job_id},${predcls_job_id},${predcls_stability_job_id},${sgcls_job_id},${sgdet_job_id} --format=JobID,JobName,Partition,State,Elapsed,ExitCode"
