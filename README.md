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
2. Create legacy environment used by the paper implementation:
   - `conda env create -f env/sttran_legacy_py36.yml`
   - `conda activate sttran-legacy`
3. Build native extensions:
   - `bash scripts/build_sttran_extensions.sh`
4. Prepare Action Genome + Charades data and pretrained files (see `docs/baseline_reproduction.md`).
5. Run training/evaluation commands from `docs/baseline_reproduction.md`.

## Repository Layout

- `docs/baseline_reproduction.md`: exact baseline workflow and expected metrics.
- `env/sttran_legacy_py36.yml`: reproducible legacy environment spec.
- `scripts/clone_upstream_sttran.sh`: clones official STTran repo.
- `scripts/build_sttran_extensions.sh`: compiles required native ops.

## Notes

- The original STTran code targets `python=3.6`, `pytorch=1.1`, `torchvision=0.3`.
- Reproduction is easiest on Linux + CUDA because of legacy compiled extensions.
