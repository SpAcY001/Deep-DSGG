#!/usr/bin/env python3
"""Strict frame completeness checker for Action Genome.

Checks that every frame path listed in annotations/frame_list.txt exists under
the AG frames directory.
"""

import argparse
from pathlib import Path


def resolve_path(base: Path, raw_path: str) -> Path:
    path = Path(raw_path).expanduser()
    if not path.is_absolute():
        path = (base / path).resolve()
    return path


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate AG frame completeness.")
    parser.add_argument(
        "--ag-root",
        default="dataset/ag",
        help="Action Genome root containing annotations/ and frames/ directories.",
    )
    parser.add_argument(
        "--frame-list",
        default=None,
        help="Optional explicit frame list path (default: <ag-root>/annotations/frame_list.txt).",
    )
    parser.add_argument(
        "--frames-dir",
        default=None,
        help="Optional explicit frames directory (default: <ag-root>/frames).",
    )
    parser.add_argument(
        "--missing-out",
        default=None,
        help="Optional path to write missing frame relative paths (one per line).",
    )
    parser.add_argument(
        "--sample-missing",
        default=20,
        type=int,
        help="How many missing frame examples to print.",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[1]
    ag_root = resolve_path(repo_root, args.ag_root)
    frame_list_path = (
        resolve_path(repo_root, args.frame_list)
        if args.frame_list
        else ag_root / "annotations" / "frame_list.txt"
    )
    frames_dir = (
        resolve_path(repo_root, args.frames_dir) if args.frames_dir else ag_root / "frames"
    )
    missing_out = resolve_path(repo_root, args.missing_out) if args.missing_out else None

    if not frame_list_path.is_file():
        print("FRAME_CHECK_FAILED")
        print("reason=missing_frame_list")
        print("frame_list={}".format(frame_list_path))
        return 2
    if not frames_dir.is_dir():
        print("FRAME_CHECK_FAILED")
        print("reason=missing_frames_dir")
        print("frames_dir={}".format(frames_dir))
        return 2

    required = 0
    present = 0
    missing = []

    with frame_list_path.open("r") as handle:
        for raw_line in handle:
            rel = raw_line.strip()
            if not rel:
                continue
            required += 1
            if (frames_dir / rel).exists():
                present += 1
            else:
                missing.append(rel)

    missing_count = len(missing)
    print("ag_root={}".format(ag_root))
    print("frame_list={}".format(frame_list_path))
    print("frames_dir={}".format(frames_dir))
    print("required={}".format(required))
    print("present={}".format(present))
    print("missing={}".format(missing_count))

    if missing_out:
        missing_out.parent.mkdir(parents=True, exist_ok=True)
        with missing_out.open("w") as out:
            for rel in missing:
                out.write("{}\n".format(rel))
        print("missing_out={}".format(missing_out))

    if missing_count > 0 and args.sample_missing > 0:
        print("missing_samples_start")
        for rel in missing[: args.sample_missing]:
            print(rel)
        print("missing_samples_end")

    if missing_count == 0:
        print("FRAME_CHECK_PASSED")
        return 0

    print("FRAME_CHECK_FAILED")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
