# Manual Asset Checklist (What You Need To Download)

These assets must be prepared manually before STTran training can start.

## Required Assets

| Asset | Source | Place At |
|---|---|---|
| Charades videos (480p) | [Charades download](https://prior.allenai.org/projects/charades) | `dataset/ag/videos/` |
| Action Genome annotations package | [Action Genome annotations](https://drive.google.com/drive/folders/1LGGPK_QgGbh9gH9SDFv_9LIhBliZbZys?usp=sharing) | `dataset/ag/annotations/` |
| Dumped AG frames (from videos) | `python tools/dump_frames.py` in AG toolkit | `dataset/ag/frames/` |
| STTran detector checkpoint | [faster_rcnn_ag.pth](https://drive.google.com/file/d/1-u930Pk0JYz3ivS6V_HNTM1D5AxmN5Bs/view?usp=sharing) | `external/STTran/fasterRCNN/models/faster_rcnn_ag.pth` |
| SGCLS/SGDET filtered relationship file | [object_bbox_and_relationship_filtersmall.pkl](https://drive.google.com/file/d/19BkAwjCw5ByyGyZjFo174Oc3Ud56fkaT/view?usp=sharing) | `external/STTran/dataloader/object_bbox_and_relationship_filtersmall.pkl` |

## Annotation Files Expected In `dataset/ag/annotations/`

- `object_classes.txt`
- `relationship_classes.txt`
- `frame_list.txt`
- `person_bbox.pkl`
- `object_bbox_and_relationship.pkl`

## Optional But Useful

- Pretrained STTran task checkpoints (for quick eval smoke tests):
  - PredCLS: [Google Drive](https://drive.google.com/file/d/1Sk5qFLWTZmwr63fHpy_C7oIxZSQU16vU/view?usp=sharing)
  - SGCLS: [Google Drive](https://drive.google.com/file/d/1ZbJ7JkTEVM9mCI-9e5bCo6uDlKbWttgH/view?usp=sharing)
  - SGDET: [Google Drive](https://drive.google.com/file/d/1dBE90bQaXB-xogRdyAJa2A5S8RwYvjPp/view?usp=sharing)

## Verify Your Local Setup

Run:

```bash
python scripts/preflight_sttran.py --sttran-dir external/STTran --data-path dataset/ag
```

If this prints `Preflight PASSED`, you are ready to launch training on HPC.
