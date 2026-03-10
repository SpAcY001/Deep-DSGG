# Deep-DSGG

Semester project repository for **Dynamic Scene Graph Generation (DSGG)**.

Current priority is strict baseline reproduction of the ICCV 2021 STTran paper before any backbone replacement (ViT / DINO variants).

## Phase Plan

1. **Baseline first**: reproduce STTran on Action Genome and verify Recall@K.
2. **Understand flow deeply**: data prep, detector dependence, training/eval protocol, error cases.
3. **Controlled upgrades**: swap backbone only after baseline is stable and reproducible.

## Baseline Targets (from STTran paper)

- `PredCLS R@20 (With Constraint)`: **71.8**
- `SGCLS R@20 (With Constraint)`: **47.5**
- `SGDET R@20 (With Constraint)`: **34.1**

These are the first milestone checkpoints.

## Quick Start

1. Clone upstream STTran code into an external workspace:
   - `bash scripts/clone_upstream_sttran.sh`
2. Apply portability patches to STTran:
   - `python scripts/patch_sttran_portability.py --sttran-dir external/STTran`
3. Create legacy environment used by the paper implementation:
   - `conda env create -f env/sttran_legacy_py36.yml`
   - `conda activate sttran-legacy`
4. Build native extensions:
   - `bash scripts/build_sttran_extensions.sh`
5. Prepare Action Genome + Charades data and pretrained files (see `docs/manual_asset_checklist.md`).
6. Run preflight checks:
   - `python scripts/preflight_sttran.py --sttran-dir external/STTran --data-path dataset/ag`
7. Run training/evaluation commands from `docs/baseline_reproduction.md`.

## Repository Layout

- `docs/baseline_reproduction.md`: exact baseline workflow and expected metrics.
- `docs/manual_asset_checklist.md`: manual downloads and exact file placement.
- `README_baseline.md`: high-level summary of what we actually ran on HPC, the results we got vs. the STTran paper, and future directions (ViT / DINOv3 backbones).
- `env/sttran_legacy_py36.yml`: reproducible legacy environment spec.
- `scripts/clone_upstream_sttran.sh`: clones official STTran repo.
- `scripts/patch_sttran_portability.py`: patches known portability blockers in upstream STTran code.
- `scripts/build_sttran_extensions.sh`: compiles required native ops.
- `scripts/preflight_sttran.py`: validates train-readiness without starting training.
- `scripts/setup_sttran_train_ready.sh`: one-command clone/patch/build/preflight pipeline.

## Notes

- The original STTran code targets `python=3.6`, `pytorch=1.1`, `torchvision=0.3`.
- Reproduction is easiest on Linux + CUDA because of legacy compiled extensions.
