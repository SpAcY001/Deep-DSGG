#!/usr/bin/env python3
"""Preflight checks for STTran baseline reproduction.

This script does NOT start training. It validates train-readiness:
- required data layout and files,
- required model artifacts,
- compiled extensions,
- portability patch presence,
- optional import smoke checks.
"""

import argparse
import glob
import sys
from pathlib import Path
from typing import List


class CheckResult:
    def __init__(self, label: str, ok: bool, detail: str, required: bool = True):
        self.label = label
        self.ok = ok
        self.detail = detail
        self.required = required


def _check_file(path: Path, label: str, required: bool = True) -> CheckResult:
    exists = path.is_file()
    return CheckResult(
        label=label,
        ok=exists,
        detail=str(path),
        required=required,
    )


def _check_dir(path: Path, label: str, required: bool = True) -> CheckResult:
    exists = path.is_dir()
    return CheckResult(
        label=label,
        ok=exists,
        detail=str(path),
        required=required,
    )


def _check_nonempty_glob(pattern: str, label: str, required: bool = True) -> CheckResult:
    matches = glob.glob(pattern)
    return CheckResult(
        label=label,
        ok=len(matches) > 0,
        detail=f"{pattern} (matches={len(matches)})",
        required=required,
    )


def _check_snippet(path: Path, snippet: str, label: str) -> CheckResult:
    try:
        text = path.read_text()
    except Exception as exc:
        return CheckResult(label=label, ok=False, detail=f"{path}: {exc}")
    return CheckResult(label=label, ok=snippet in text, detail=str(path))


def _resolve_under_repo(repo_root: Path, raw_path: str) -> Path:
    path = Path(raw_path).expanduser()
    if not path.is_absolute():
        path = repo_root / path
    return path.resolve()


def _import_smoke(sttran_dir: Path) -> List[CheckResult]:
    results: List[CheckResult] = []

    # Preserve existing sys.path order while ensuring STTran root is importable.
    sys.path.insert(0, str(sttran_dir))

    try:
        import torch  # noqa: F401

        results.append(CheckResult("Import torch", True, "torch import succeeded"))
    except Exception as exc:  # pragma: no cover - runtime environment dependent
        results.append(CheckResult("Import torch", False, f"torch import failed: {exc}"))
        return results

    module_checks = [
        ("Import draw_rectangles extension", "from lib.draw_rectangles.draw_rectangles import draw_union_boxes"),
        ("Import box_intersections extension", "from lib.fpn.box_intersections_cpu.bbox import bbox_overlaps"),
        ("Import FasterRCNN roi_layers extension", "from fasterRCNN.lib.model.roi_layers import nms, ROIAlign"),
    ]

    for label, stmt in module_checks:
        try:
            exec(stmt, {})  # noqa: S102
            results.append(CheckResult(label, True, "ok"))
        except Exception as exc:  # pragma: no cover - runtime environment dependent
            results.append(CheckResult(label, False, str(exc)))

    return results


def main() -> int:
    parser = argparse.ArgumentParser(description="STTran train-readiness preflight checks")
    parser.add_argument(
        "--sttran-dir",
        default="external/STTran",
        help="Path to STTran clone (default: external/STTran)",
    )
    parser.add_argument(
        "--data-path",
        default="dataset/ag",
        help="Path to Action Genome root (default: dataset/ag)",
    )
    parser.add_argument(
        "--skip-import-checks",
        action="store_true",
        help="Skip Python import smoke checks.",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Treat optional warnings as failures.",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[1]
    sttran_dir = _resolve_under_repo(repo_root, args.sttran_dir)
    data_path = _resolve_under_repo(repo_root, args.data_path)

    checks: List[CheckResult] = []

    # Core directories
    checks.append(_check_dir(sttran_dir, "STTran directory"))
    checks.append(_check_dir(data_path, "Action Genome root directory"))
    checks.append(_check_dir(data_path / "annotations", "AG annotations directory"))
    checks.append(_check_dir(data_path / "frames", "AG frames directory"))
    checks.append(_check_dir(data_path / "videos", "AG videos directory", required=False))

    # AG annotation files
    checks.append(_check_file(data_path / "annotations" / "object_classes.txt", "object_classes.txt"))
    checks.append(_check_file(data_path / "annotations" / "relationship_classes.txt", "relationship_classes.txt"))
    checks.append(_check_file(data_path / "annotations" / "frame_list.txt", "frame_list.txt"))
    checks.append(_check_file(data_path / "annotations" / "person_bbox.pkl", "person_bbox.pkl"))
    checks.append(
        _check_file(
            data_path / "annotations" / "object_bbox_and_relationship.pkl",
            "object_bbox_and_relationship.pkl",
        )
    )

    # STTran artifacts
    checks.append(
        _check_file(
            sttran_dir / "fasterRCNN" / "models" / "faster_rcnn_ag.pth",
            "faster_rcnn_ag.pth",
        )
    )
    checks.append(
        _check_file(
            sttran_dir / "dataloader" / "object_bbox_and_relationship_filtersmall.pkl",
            "object_bbox_and_relationship_filtersmall.pkl",
        )
    )

    # Non-empty content checks
    checks.append(
        _check_nonempty_glob(
            str(data_path / "frames" / "**" / "*.*"),
            "Frame files present",
        )
    )
    checks.append(
        _check_nonempty_glob(
            str(data_path / "videos" / "**" / "*.*"),
            "Video files present (optional if frames already dumped)",
            required=False,
        )
    )

    # Compiled extension checks
    checks.append(
        _check_nonempty_glob(
            str(sttran_dir / "lib" / "draw_rectangles" / "draw_rectangles*.so"),
            "draw_rectangles extension built",
        )
    )
    checks.append(
        _check_nonempty_glob(
            str(sttran_dir / "lib" / "fpn" / "box_intersections_cpu" / "bbox*.so"),
            "box_intersections extension built",
        )
    )
    checks.append(
        _check_nonempty_glob(
            str(sttran_dir / "fasterRCNN" / "lib" / "model" / "_C*.so"),
            "fasterRCNN model._C extension built",
        )
    )

    # Portability patch checks
    checks.append(
        _check_snippet(
            sttran_dir / "lib" / "sttran.py",
            "os.environ.get('STTRAN_GLOVE_DIR', 'data')",
            "Patched STTRAN_GLOVE_DIR support",
        )
    )
    checks.append(
        _check_snippet(
            sttran_dir / "lib" / "config.py",
            "parser.add_argument('-mode', '-m', dest='mode'",
            "Patched -m CLI alias support",
        )
    )
    checks.append(
        _check_snippet(
            sttran_dir / "lib" / "config.py",
            "parser.add_argument('-nepoch', help='epoch number', default=10, type=int)",
            "Patched integer epoch type",
        )
    )
    checks.append(
        _check_snippet(
            sttran_dir / "dataloader" / "action_genome.py",
            "filtersmall_path = os.path.join(os.path.dirname(__file__), 'object_bbox_and_relationship_filtersmall.pkl')",
            "Patched filtersmall path handling",
        )
    )

    if not args.skip_import_checks:
        checks.extend(_import_smoke(sttran_dir))

    # Report
    print("=== STTran Preflight Report ===")
    print(f"Repo root : {repo_root}")
    print(f"STTran dir: {sttran_dir}")
    print(f"Data path : {data_path}")
    print("")

    required_failures = []
    optional_failures = []
    for check in checks:
        status = "PASS" if check.ok else "FAIL"
        kind = "REQ" if check.required else "OPT"
        print(f"[{status}][{kind}] {check.label} -> {check.detail}")
        if not check.ok:
            if check.required:
                required_failures.append(check)
            else:
                optional_failures.append(check)

    print("")
    print(f"Required failures: {len(required_failures)}")
    print(f"Optional warnings: {len(optional_failures)}")

    if required_failures:
        print("Preflight FAILED: required items are missing.")
        return 1
    if optional_failures and args.strict:
        print("Preflight FAILED: optional warnings treated as failures (--strict).")
        return 1

    print("Preflight PASSED: setup is train-ready for required checks.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
