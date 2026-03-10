# STTran Baseline Reproduction Guide

This guide is for reproducing the **original STTran** setup before any architectural changes.

## Goal

Reproduce the reported Action Genome metrics and fully understand:

- data flow (Charades -> frames -> AG annotations),
- detector dependencies (Faster R-CNN quality strongly affects SGDET/SGCLS),
- evaluation protocols (With/Semi/No Constraint, Recall@K).

## Official Upstream

- STTran code: [https://github.com/yrcong/STTran](https://github.com/yrcong/STTran)
- Paper: [https://arxiv.org/abs/2107.12309](https://arxiv.org/abs/2107.12309)

## 1) Environment

Use the provided legacy environment:

- `conda env create -f env/sttran_legacy_py36.yml`
- `conda activate sttran-legacy`

## 2) Clone Upstream Code

- `bash scripts/clone_upstream_sttran.sh`

This clones to `external/STTran`.

## 3) Apply Portability Patches

- `python scripts/patch_sttran_portability.py --sttran-dir external/STTran`

This patches common reproducibility blockers in upstream STTran:

- hardcoded GloVe path in `lib/sttran.py`
- path-join fragility in `dataloader/action_genome.py`
- CLI/epoch parser fixes in `lib/config.py`

## 4) Build Native Extensions

- `bash scripts/build_sttran_extensions.sh`

This builds:

- `lib/draw_rectangles`
- `lib/fpn/box_intersections_cpu`
- `fasterRCNN/lib`

## 5) Data + Pretrained Assets

Prepare manual assets using:

- `docs/manual_asset_checklist.md`

Then ensure your local paths are:

1. Action Genome / Charades structure:

```text
action_genome/
├── annotations/
├── frames/
└── videos/
```

2. Download and place official pretrained detector:

- `fasterRCNN/models/faster_rcnn_ag.pth`

3. Download and place filtered bbox file used for SGCLS/SGDET:

- `dataloader/object_bbox_and_relationship_filtersmall.pkl`

## 6) Preflight Validation (No Training)

Run:

- `python scripts/preflight_sttran.py --sttran-dir external/STTran --data-path dataset/ag`

Expected final line:

- `Preflight PASSED: setup is train-ready for required checks.`

## 7) Strict Frame Completeness Check (Required for Final Runs)

Preflight ensures frames are non-empty, but final training should only start after full
annotation coverage is available.

Run:

- `python3 scripts/check_ag_frame_completeness.py --ag-root /absolute/path/to/action_genome`

Expected final line:

- `FRAME_CHECK_PASSED`

## 8) Train Baseline

Run from `external/STTran`:

- PredCLS:
  - `python train.py -mode predcls -datasize large -data_path $DATAPATH`
- SGCLS:
  - `python train.py -mode sgcls -datasize large -data_path $DATAPATH`
- SGDET:
  - `python train.py -mode sgdet -datasize large -data_path $DATAPATH`

For overnight HPC execution with dependencies (frame dump -> gate -> PredCLS -> SGCLS -> SGDET):

- `bash scripts/submit_sttran_baseline_pipeline.sh <frame_dump_job_id>`

## 9) Evaluate Baseline

Run from `external/STTran`:

- PredCLS:
  - `python test.py -mode predcls -datasize large -data_path $DATAPATH -model_path $MODELPATH`
- SGCLS:
  - `python test.py -mode sgcls -datasize large -data_path $DATAPATH -model_path $MODELPATH`
- SGDET:
  - `python test.py -mode sgdet -datasize large -data_path $DATAPATH -model_path $MODELPATH`

## 10) Metric Targets

Primary milestone targets from the paper:

### With Constraint

- PredCLS: `R@10=68.6`, `R@20=71.8`, `R@50=71.8`
- SGCLS: `R@10=46.4`, `R@20=47.5`, `R@50=47.5`
- SGDET: `R@10=25.2`, `R@20=34.1`, `R@50=37.0`

### Semi Constraint

- PredCLS: `R@20=83.1`
- SGCLS: `R@20=56.5`
- SGDET: `R@20=35.9`

## 11) Paper Settings Checklist

From STTran technical details:

- detector backbone: Faster R-CNN with ResNet-101
- detector mAP: 24.6 at IoU 0.5 (AG training split)
- optimizer: AdamW
- learning rate: `1e-5`
- batch size: `1`
- gradient clip norm: `5`
- temporal window size `eta=2`, stride `1`
- encoder layers: `1`
- decoder layers: `3`
- attention heads: `8`
- `d_model=1936`, dropout `0.1`
- Semi Constraint confidence threshold: `0.9`

## 12) Reproducibility Notes

- Start with PredCLS first because it isolates relationship prediction quality.
- SGCLS/SGDET are more sensitive to detector errors and small-object filtering.
- Keep a run log per experiment (commit id, command, checkpoint path, metrics).

## 13) HPC Handoff

For HPC-oriented setup/training command templates, see:

- `docs/hpc_handoff.md`
