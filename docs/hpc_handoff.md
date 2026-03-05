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

## 4) Baseline Training Commands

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

## 5) Evaluation Commands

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

## 6) Expected Baseline Targets (With Constraint)

- PredCLS `R@20`: `71.8`
- SGCLS `R@20`: `47.5`
- SGDET `R@20`: `34.1`

## 7) Optional SLURM Template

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
