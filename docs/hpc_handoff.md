# HPC Handoff (Train-Ready Execution)

This document is the final handoff checklist for running STTran on college HPC.

## 1) Sync Repository

On HPC:

```bash
git clone https://github.com/SpAcY001/Deep-DSGG.git
cd Deep-DSGG
```

## 2) Prepare Conda Environment

```bash
conda env create -f env/sttran_legacy_py36.yml
conda activate sttran-legacy
```

## 3) Clone + Patch + Build + Preflight

Run one command from repo root:

```bash
bash scripts/setup_sttran_train_ready.sh external/STTran /absolute/path/to/dataset/ag
```

Expected final line:

```text
Preflight PASSED: setup is train-ready for required checks.
```

## 4) Strict Frame Completeness Gate (Required Before Final Training)

Run after frame dump to verify every frame listed by AG annotations exists:

```bash
python3 scripts/check_ag_frame_completeness.py --ag-root /absolute/path/to/dataset/ag
```

Expected final line for a clean baseline launch:

```text
FRAME_CHECK_PASSED
```

## 5) Overnight Gated Slurm Pipeline (Recommended)

This submits a dependency chain:

1. wait for frame dump job to finish successfully,
2. strict frame completeness gate,
3. PredCLS launch,
4. PredCLS stability gate,
5. SGCLS (queued only after PredCLS stability + PredCLS success),
6. SGDET (queued after SGCLS success).

```bash
bash scripts/submit_sttran_baseline_pipeline.sh <frame_dump_job_id>
```

Example:

```bash
bash scripts/submit_sttran_baseline_pipeline.sh 23847
```

Monitor:

```bash
squeue -u $USER
sacct -j <job_ids_comma_separated> --format=JobID,JobName,Partition,State,Elapsed,ExitCode
```

Logs:

- `logs/slurm/sttran_predcls-<jobid>.out`
- `logs/slurm/sttran_sgcls-<jobid>.out`
- `logs/slurm/sttran_sgdet-<jobid>.out`
- `logs/slurm/ag_frame_gate-<jobid>.out`
- `logs/slurm/predcls_stability_gate-<jobid>.out`

## 6) Baseline Training Commands (Manual Fallback)

Run from `external/STTran`:

```bash
cd external/STTran
```

PredCLS:

```bash
python train.py -mode predcls -datasize large -data_path /absolute/path/to/dataset/ag
```

SGCLS:

```bash
python train.py -mode sgcls -datasize large -data_path /absolute/path/to/dataset/ag
```

SGDET:

```bash
python train.py -mode sgdet -datasize large -data_path /absolute/path/to/dataset/ag
```

## 7) Evaluation Commands

PredCLS:

```bash
python test.py -mode predcls -datasize large -data_path /absolute/path/to/dataset/ag -model_path /absolute/path/to/model.tar
```

SGCLS:

```bash
python test.py -mode sgcls -datasize large -data_path /absolute/path/to/dataset/ag -model_path /absolute/path/to/model.tar
```

SGDET:

```bash
python test.py -mode sgdet -datasize large -data_path /absolute/path/to/dataset/ag -model_path /absolute/path/to/model.tar
```

Slurm (GPU, prints With/Semi/No blocks):

```bash
export STTRAN_MODE=sgdet   # or predcls, sgcls
export STTRAN_MODEL_PATH=/absolute/path/to/model_9.tar
export AG_ROOT=/absolute/path/to/dataset/ag
sbatch slurm/sttran_test.sbatch
```

Submit SGDET test only (uses `external/STTran/data/model_9.tar`):

```bash
bash scripts/submit_sttran_eval.sh
```

If PredCLS/SGCLS checkpoints were overwritten by a later training stage, retrain into dedicated dirs then test:

```bash
sbatch slurm/sttran_predcls_save.sbatch   # writes data_predcls/
sbatch slurm/sttran_sgcls_save.sbatch    # writes data_sgcls/
# then STTRAN_MODEL_PATH=data_predcls/model_9.tar etc.
```

Paper vs our numbers (including log-extracted With constraint): [docs/eval_results.md](eval_results.md).

## 8) Expected Baseline Targets (With Constraint)

- PredCLS `R@20`: `71.8`
- SGCLS `R@20`: `47.5`
- SGDET `R@20`: `34.1`

## 9) Optional tmux Monitoring (Not Required for Job Persistence)

`tmux` can help with monitoring convenience, but Slurm keeps jobs alive even if your laptop sleeps/disconnects.

```bash
tmux new -s sttran-monitor
# pane 1
watch -n 30 "squeue -u $USER"
# pane 2
tail -f logs/slurm/sttran_predcls-<jobid>.out
```

## 10) Optional Single-Job SLURM Template

Adjust paths/module commands to your cluster:

```bash
#!/bin/bash
#SBATCH --job-name=sttran_predcls
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=24:00:00
#SBATCH --output=logs/%x-%j.out

set -euo pipefail

cd /path/to/Deep-DSGG
source ~/.bashrc
conda activate sttran-legacy

# One-time setup per environment/node image:
# bash scripts/setup_sttran_train_ready.sh external/STTran /path/to/dataset/ag

cd external/STTran
python train.py -mode predcls -datasize large -data_path /path/to/dataset/ag
```
