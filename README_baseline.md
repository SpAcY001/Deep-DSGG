# Deep-DSGG – STTran Baseline Status

## Overview

This README captures **what we implemented so far** for reproducing the **STTran (ICCV 2021) Action Genome baseline**, how it runs on HPC, and how our numbers compare to the paper. It also sketches the planned next steps (swapping the ResNet detector for ViT and experimenting with a frozen DINOv3 backbone).

For full step‑by‑step instructions, see:

- `docs/baseline_reproduction.md`
- `docs/hpc_handoff.md`
- `docs/eval_results.md`

This file is the high‑level “project status” view.

## Baseline goal

- **Project**: Deep-DSGG semester project.
- **Target**: Reproduce STTran on **Action Genome** as in the paper:
  - Modes: **PredCLS**, **SGCLS**, **SGDET**.
  - Metrics: Recall@K (R@10, R@20, R@50, R@100).
  - Protocols: **With constraint**, **Semi constraint** (0.9), **No constraint**.
- **Scope of this phase**: Match **With‑constraint** numbers and set up robust HPC pipelines; no architecture changes yet.

## Environment and setup (what we actually did)

- **Codebase**
  - Cloned this repo and upstream STTran via `scripts/clone_upstream_sttran.sh` into `external/STTran`.
  - Applied portability fixes with `scripts/patch_sttran_portability.py`:
    - Removed Python 3.7+ features to keep Python 3.6 compatible.
    - Fixed hard‑coded GloVe path in `lib/sttran.py`.
    - Fixed fragile path joins in `dataloader/action_genome.py`.
    - Patched CLI / epoch parser in `lib/config.py`.
- **Conda / CUDA**
  - Created legacy env: `conda env create -f env/sttran_legacy_py36.yml` → `sttran-legacy`.
  - On HPC, used:
    - `module load miniconda3/3`
    - `module load nvhpc-hpcx-cuda12/24.11` to provide CUDA runtime for the legacy PyTorch.
- **Data**
  - Action Genome root: `AG_ROOT=$HOME/ag` on HPC.
  - Structure under `AG_ROOT`:
    - `annotations/`
    - `videos/Charades_v1_480/`
    - `frames/` (dumped from videos on HPC).
  - Detector assets placed in `external/STTran`:
    - `fasterRCNN/models/faster_rcnn_ag.pth`
    - `dataloader/object_bbox_and_relationship_filtersmall.pkl`.
- **Native extensions**
  - Built with `scripts/build_sttran_extensions.sh` after patching it to normalize `STTRAN_DIR` to an absolute path.
  - Result: `lib/draw_rectangles`, `lib/fpn/box_intersections_cpu`, and `fasterRCNN/lib` fully compiled with GPU support (ROIAlign etc.).

## Frame dumping and gating

- **Frame dump** (HPC CPU job)
  - Used `ActionGenome/tools/dump_frames.py` to convert `Charades_v1_480` videos into individual frames under `$AG_ROOT/frames`.
  - Addressed issues:
    - Memory requests too high for `cpuqm` → adjusted `--mem` to fit available nodes.
    - Missing `tqdm` and `ffmpeg` → created an `ag-dump` conda env and ran the dumper via `conda run -n ag-dump ...`.
- **Preflight (sanity checks)**
  - `scripts/preflight_sttran.py --sttran-dir external/STTran --data-path "$AG_ROOT"`:
    - Checks key directories and required assets.
    - Verifies compiled extensions import cleanly.
    - Ensures the training script is callable.
- **Strict frame completeness gate**
  - Added `scripts/check_ag_frame_completeness.py`:
    - Reads `annotations/frame_list.txt`.
    - Verifies **every** listed frame file exists under `frames/`.
    - Returns:
      - `FRAME_CHECK_PASSED` / exit 0 if complete.
      - `FRAME_CHECK_FAILED` / exit 1 if any frame is missing.
  - Wrapped this in `slurm/ag_frame_gate.sbatch` so downstream jobs can depend on a successful gate.

## Training pipeline on HPC

We built an **overnight, dependency‑chained Slurm pipeline** (documented in `docs/hpc_handoff.md`) that does:

1. **Frame dump job** (external, long‑running CPU job).
2. **Frame completeness gate** – `ag_frame_gate.sbatch`.
3. **PredCLS training** – `slurm/sttran_predcls.sbatch`.
4. **PredCLS stability gate** – `slurm/predcls_stability_gate.sbatch`:
   - Watches the early PredCLS job for CUDA / extension failures.
5. **SGCLS training** – `slurm/sttran_sgcls.sbatch` (depends on PredCLS + stability gate).
6. **SGDET training** – `slurm/sttran_sgdet.sbatch` (depends on SGCLS).

Key characteristics:

- **Partition / hardware**
  - Final configuration uses `gpuqm` with **P100** GPUs (`--gres=gpu:p100:1`).
  - H100 runs were attempted but hit legacy cuDNN failures with the old PyTorch stack → fell back to P100 for stability.
- **Resources**
  - `--cpus-per-task=32`, `--mem=128G`, `--time=4-00:00:00` for each train job.
  - `NUM_WORKERS=12`, `OMP_NUM_THREADS=8`, wired into STTran via `STTRAN_NUM_WORKERS` and `OMP_NUM_THREADS`.
- **Training configuration**
  - STTran uses `lib/config.py`:
    - `nepoch = 10` for all modes.
    - `enc_layer = 1`, `dec_layer = 3`.
    - Optimizer: AdamW, `lr=1e-5`.
    - Batch size: 1.
  - Each epoch:
    - Trains on the training split.
    - Evaluates on the **test split** with `BasicSceneGraphEvaluator(constraint='with')`.
    - Prints test R@10,20,50,100.
    - Saves checkpoint: `save_path/model_<epoch>.tar`.

## Training jobs actually run

All three modes were trained end‑to‑end for 10 epochs each:

- **PredCLS**
  - Job script: `slurm/sttran_predcls.sbatch`.
  - Output: `logs/slurm/sttran_predcls-24002.out` (final successful run).
- **SGCLS**
  - Job script: `slurm/sttran_sgcls.sbatch`.
  - Output: `logs/slurm/sttran_sgcls-24004.out`.
- **SGDET**
  - Job script: `slurm/sttran_sgdet.sbatch`.
  - Output: `logs/slurm/sttran_sgdet-24005.out`.

Each of these logs contains **epoch‑by‑epoch test‑set R@** (With constraint) for its mode.

## Checkpoints and overwrite story

- STTran’s `Config` default:
  - `-save_path data/`
  - Checkpoints: `external/STTran/data/model_0.tar` … `model_9.tar`.
- The gated pipeline ran PredCLS → SGCLS → SGDET **all using the same `save_path`**.
- **Result**:
  - The last run (**SGDET**) overwrote `model_0.tar` … `model_9.tar`.
  - On disk **now**:
    - `external/STTran/data/model_*.tar` = **SGDET** weights only.
  - PredCLS / SGCLS checkpoints are **not** currently available as `.tar` files unless we retrain with a different `-save_path` (scripts for that exist; see below).
- Importantly, the **evaluation numbers for PredCLS and SGCLS** are still available from the **training logs**, because STTran evaluates on the test set at the end of each epoch before saving.

## Evaluation setup

There are two evaluation paths:

- **During training (what we used for comparison now)**
  - `train.py` runs the **test split** each epoch with:
    - `constraint='with'` (With‑constraint setting).
  - This yields R@10/20/50/100 on test, logged in:
    - PredCLS: `logs/slurm/sttran_predcls-24002.out`.
    - SGCLS: `logs/slurm/sttran_sgcls-24004.out`.
    - SGDET: `logs/slurm/sttran_sgdet-24005.out`.
- **Standalone `test.py` (paper‑style full eval)**
  - Command pattern (from `external/STTran`):
    - `python test.py -mode <mode> -datasize large -data_path $DATAPATH -model_path $MODELPATH`
  - Our HPC version uses:
    - `slurm/sttran_test.sbatch` (runs `python -u test.py ...` with `STTRAN_MODE` / `STTRAN_MODEL_PATH` / `AG_ROOT` env vars).
    - `scripts/submit_sttran_eval.sh` convenience wrapper.
  - As of this baseline summary:
    - A **SGDET** `test.py` job has been queued (job id like `25045`), using `external/STTran/data/model_9.tar`. The final With/Semi/No numbers will land in `logs/slurm/sttran_test-<jobid>.out`.
    - For **PredCLS / SGCLS**, we have not re‑trained into separate dirs yet, so full `test.py` With/Semi/No blocks are **optional future work**.

## Results vs paper (With constraint)

Paper targets are from the official STTran appendix (also recorded in `docs/baseline_reproduction.md` and `docs/eval_results.md`).

### Paper – With constraint (Action Genome)

| Mode    | R@10  | R@20  | R@50  |
|---------|-------|-------|-------|
| PredCLS | 68.6  | 71.8  | 71.8  |
| SGCLS   | 46.4  | 47.5  | 47.5  |
| SGDET   | 25.2  | 34.1  | 37.0  |

### Our runs – With constraint (test split, epoch 9)

Numbers are taken from the **training logs**, which run the same test‑set evaluator that `test.py` uses for the With‑constraint block:

- PredCLS: `logs/slurm/sttran_predcls-24002.out`
- SGCLS: `logs/slurm/sttran_sgcls-24004.out`
- SGDET: `logs/slurm/sttran_sgdet-24005.out`

| Mode    | Metric | Ours (epoch 9) | Paper |
|---------|--------|----------------|-------|
| PredCLS | R@10   | 67.96          | 68.6  |
|         | R@20   | 71.09          | 71.8  |
|         | R@50   | (needs test.py)| 71.8  |
| SGCLS   | R@10   | 45.77          | 46.4  |
|         | R@20   | 46.87          | 47.5  |
|         | R@50   | (needs test.py)| 47.5  |
| SGDET   | R@10   | 24.61          | 25.2  |
|         | R@20   | 33.41          | 34.1  |
|         | R@50   | 36.29          | 37.0  |

**Takeaway**: For the primary With‑constraint metrics, our reproduction is **within ~1 point** of the published numbers across all three modes, which is well within expected variation from detector quality, random seeds, and hardware differences.

### Semi / No constraint status

- **Paper** reports Semi (R@20) and No‑constraint Recall as additional curves.
- **Our status:**
  - SGDET Semi/No will be available once the queued `test.py` job log is parsed.
  - PredCLS/SGCLS Semi/No are **not yet run**, because their checkpoints were overwritten in `data/`. They can be obtained after a light retrain into separate dirs (see below).

## How to rerun evaluation cleanly (future you)

- **SGDET – full `test.py`**
  - Ensure `external/STTran/data/model_9.tar` exists (current SGDET checkpoint).
  - Submit:
    - `bash scripts/submit_sttran_eval.sh`
  - Then parse `logs/slurm/sttran_test-<jobid>.out` for With/Semi/No blocks.
- **PredCLS / SGCLS – dedicated save paths + test**
  - Retrain into separate dirs:
    - `sbatch slurm/sttran_predcls_save.sbatch` → writes `data_predcls/model_*.tar`.
    - `sbatch slurm/sttran_sgcls_save.sbatch` → writes `data_sgcls/model_*.tar`.
  - Evaluate:
    - `export STTRAN_MODE=predcls`
    - `export STTRAN_MODEL_PATH=$HOME/projects/Deep-DSGG/external/STTran/data_predcls/model_9.tar`
    - `sbatch slurm/sttran_test.sbatch`
    - Repeat with `STTRAN_MODE=sgcls`, `STTRAN_MODEL_PATH=.../data_sgcls/model_9.tar`.

## Future work: moving beyond the baseline

This baseline phase is **intentionally faithful** to the original STTran setup (legacy PyTorch, Faster R‑CNN / ResNet‑101 detector, Action Genome protocol). Now that we have a working end‑to‑end pipeline and near‑paper results, the next steps are:

- **Backbone upgrade: ResNet‑101 → ViT**
  - Replace the Faster R‑CNN detector backbone with a **Vision Transformer** while keeping:
    - The Action Genome dataset and splits.
    - The same downstream STTran relational head and evaluation protocol.
  - Questions to explore:
    - Impact on SGDET / SGCLS Recall.
    - Trade‑offs in training time and GPU memory.
- **Frozen DINOv3 features**
  - Experiment with using **frozen DINOv3** visual features as the backbone representation:
    - Replace or augment detector features fed into STTran.
    - Keep DINOv3 frozen initially to isolate the effect of better pre‑training.
  - Eventually compare:
    - Original ResNet‑101 detector (this baseline).
    - ViT backbone detector.
    - Frozen DINOv3 features.

The current repository state (scripts, Slurm pipeline, and results summarized above) serves as the **reference baseline** against which all ViT / DINOv3 variants can be measured.

