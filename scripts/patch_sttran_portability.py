#!/usr/bin/env python3
"""Apply reproducibility and portability patches to STTran.

This script is idempotent. If a patch is already present, it is left unchanged.
"""

from __future__ import annotations

import argparse
from pathlib import Path


def replace_or_noop(text: str, old: str, new: str, desc: str, file_path: Path) -> tuple[str, bool]:
    if new in text:
        return text, False
    if old in text:
        return text.replace(old, new), True
    raise RuntimeError(
        f"Could not apply patch '{desc}' in {file_path}. "
        "Neither old nor new snippet was found."
    )


def patch_sttran_py(file_path: Path) -> bool:
    text = file_path.read_text()
    changed = False

    replacements = [
        (
            "import torch\nimport torch.nn as nn\n",
            "import torch\nimport torch.nn as nn\nimport os\n",
            "import os",
        ),
        (
            "        self.classes = obj_classes\n        self.mode = mode\n",
            "        self.classes = obj_classes\n        self.mode = mode\n        self.glove_dir = os.environ.get('STTRAN_GLOVE_DIR', 'data')\n",
            "ObjectClassifier glove dir",
        ),
        (
            "        embed_vecs = obj_edge_vectors(obj_classes[1:], wv_type='glove.6B', wv_dir='data', wv_dim=200)\n",
            "        embed_vecs = obj_edge_vectors(obj_classes[1:], wv_type='glove.6B', wv_dir=self.glove_dir, wv_dim=200)\n",
            "ObjectClassifier GloVe path",
        ),
        (
            "        super(STTran, self).__init__()\n        self.obj_classes = obj_classes\n",
            "        super(STTran, self).__init__()\n        self.glove_dir = os.environ.get('STTRAN_GLOVE_DIR', 'data')\n        self.obj_classes = obj_classes\n",
            "STTran glove dir",
        ),
        (
            "        embed_vecs = obj_edge_vectors(obj_classes, wv_type='glove.6B', wv_dir='/home/cong/Dokumente/neural-motifs-master/data', wv_dim=200)\n",
            "        embed_vecs = obj_edge_vectors(obj_classes, wv_type='glove.6B', wv_dir=self.glove_dir, wv_dim=200)\n",
            "STTran hardcoded GloVe path",
        ),
    ]

    for old, new, desc in replacements:
        text, patch_changed = replace_or_noop(text, old, new, desc, file_path)
        changed = changed or patch_changed

    if changed:
        file_path.write_text(text)
    return changed


def patch_action_genome_py(file_path: Path) -> bool:
    text = file_path.read_text()
    changed = False

    replacements = [
        (
            "        root_path = data_path\n        self.frames_path = os.path.join(root_path, 'frames/')\n",
            "        root_path = data_path\n        self.frames_path = os.path.join(root_path, 'frames/')\n        annotations_path = os.path.join(root_path, 'annotations')\n",
            "annotations_path variable",
        ),
        (
            "        with open(os.path.join(root_path, 'annotations/object_classes.txt'), 'r') as f:\n",
            "        with open(os.path.join(annotations_path, 'object_classes.txt'), 'r') as f:\n",
            "object_classes path join",
        ),
        (
            "        with open(os.path.join(root_path, 'annotations/relationship_classes.txt'), 'r') as f:\n",
            "        with open(os.path.join(annotations_path, 'relationship_classes.txt'), 'r') as f:\n",
            "relationship_classes path join",
        ),
        (
            "            with open(root_path + 'annotations/person_bbox.pkl', 'rb') as f:\n",
            "            with open(os.path.join(annotations_path, 'person_bbox.pkl'), 'rb') as f:\n",
            "filtersmall person bbox path",
        ),
        (
            "            with open('dataloader/object_bbox_and_relationship_filtersmall.pkl', 'rb') as f:\n",
            "            filtersmall_path = os.path.join(os.path.dirname(__file__), 'object_bbox_and_relationship_filtersmall.pkl')\n            with open(filtersmall_path, 'rb') as f:\n",
            "filtersmall pkl path",
        ),
        (
            "            with open(root_path + 'annotations/person_bbox.pkl', 'rb') as f:\n",
            "            with open(os.path.join(annotations_path, 'person_bbox.pkl'), 'rb') as f:\n",
            "person bbox path join",
        ),
        (
            "            with open(root_path+'annotations/object_bbox_and_relationship.pkl', 'rb') as f:\n",
            "            with open(os.path.join(annotations_path, 'object_bbox_and_relationship.pkl'), 'rb') as f:\n",
            "object bbox path join",
        ),
    ]

    for old, new, desc in replacements:
        text, patch_changed = replace_or_noop(text, old, new, desc, file_path)
        changed = changed or patch_changed

    if changed:
        file_path.write_text(text)
    return changed


def patch_config_py(file_path: Path) -> bool:
    text = file_path.read_text()
    changed = False

    replacements = [
        (
            "        parser.add_argument('-mode', dest='mode', help='predcls/sgcls/sgdet', default='predcls', type=str)\n",
            "        parser.add_argument('-mode', '-m', dest='mode', help='predcls/sgcls/sgdet', default='predcls', type=str)\n",
            "mode short alias",
        ),
        (
            "        parser.add_argument('-nepoch', help='epoch number', default=10, type=float)\n",
            "        parser.add_argument('-nepoch', help='epoch number', default=10, type=int)\n",
            "nepoch int type",
        ),
    ]

    for old, new, desc in replacements:
        text, patch_changed = replace_or_noop(text, old, new, desc, file_path)
        changed = changed or patch_changed

    if changed:
        file_path.write_text(text)
    return changed


def main() -> int:
    parser = argparse.ArgumentParser(description="Apply STTran portability patches.")
    parser.add_argument(
        "--sttran-dir",
        default="external/STTran",
        help="Path to STTran clone (default: external/STTran).",
    )
    args = parser.parse_args()

    sttran_dir = Path(args.sttran_dir).expanduser().resolve()
    if not sttran_dir.exists():
        raise FileNotFoundError(f"STTran directory not found: {sttran_dir}")

    targets = {
        sttran_dir / "lib" / "sttran.py": patch_sttran_py,
        sttran_dir / "dataloader" / "action_genome.py": patch_action_genome_py,
        sttran_dir / "lib" / "config.py": patch_config_py,
    }

    any_changed = False
    for target, patch_fn in targets.items():
        if not target.exists():
            raise FileNotFoundError(f"Expected file not found: {target}")
        changed = patch_fn(target)
        status = "patched" if changed else "already patched"
        print(f"[{status}] {target}")
        any_changed = any_changed or changed

    if any_changed:
        print("STTran portability patches applied.")
    else:
        print("STTran portability patches already present.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
