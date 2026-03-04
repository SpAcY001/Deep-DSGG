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

## 3) Build Native Extensions

- `bash scripts/build_sttran_extensions.sh`

This builds:

- `lib/draw_rectangles`
- `lib/fpn/box_intersections_cpu`
- `fasterRCNN/lib`

## 4) Data + Pretrained Assets

Inside `external/STTran`, prepare:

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

## 5) Train Baseline

Run from `external/STTran`:

- PredCLS:
  - `python train.py -mode predcls -datasize large -data_path $DATAPATH`
- SGCLS:
  - `python train.py -mode sgcls -datasize large -data_path $DATAPATH`
- SGDET:
  - `python train.py -mode sgdet -datasize large -data_path $DATAPATH`

## 6) Evaluate Baseline

Run from `external/STTran`:

- PredCLS:
  - `python test.py -m predcls -datasize large -data_path $DATAPATH -model_path $MODELPATH`
- SGCLS:
  - `python test.py -m sgcls -datasize large -data_path $DATAPATH -model_path $MODELPATH`
- SGDET:
  - `python test.py -m sgdet -datasize large -data_path $DATAPATH -model_path $MODELPATH`

## 7) Metric Targets

Primary milestone targets from the paper:

### With Constraint

- PredCLS: `R@10=68.6`, `R@20=71.8`, `R@50=71.8`
- SGCLS: `R@10=46.4`, `R@20=47.5`, `R@50=47.5`
- SGDET: `R@10=25.2`, `R@20=34.1`, `R@50=37.0`

### Semi Constraint

- PredCLS: `R@20=83.1`
- SGCLS: `R@20=56.5`
- SGDET: `R@20=35.9`

## 8) Paper Settings Checklist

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

## 9) Reproducibility Notes

- Start with PredCLS first because it isolates relationship prediction quality.
- SGCLS/SGDET are more sensitive to detector errors and small-object filtering.
- Keep a run log per experiment (commit id, command, checkpoint path, metrics).
