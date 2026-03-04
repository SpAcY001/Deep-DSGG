#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STTRAN_DIR="${1:-${ROOT_DIR}/external/STTran}"

if [ ! -d "${STTRAN_DIR}" ]; then
  echo "STTran directory not found: ${STTRAN_DIR}"
  echo "Run: bash scripts/clone_upstream_sttran.sh"
  exit 1
fi

echo "Building STTran extension: lib/draw_rectangles"
cd "${STTRAN_DIR}/lib/draw_rectangles"
python setup.py build_ext --inplace

echo "Building STTran extension: lib/fpn/box_intersections_cpu"
cd "${STTRAN_DIR}/lib/fpn/box_intersections_cpu"
python setup.py build_ext --inplace

echo "Building FasterRCNN extensions"
cd "${STTRAN_DIR}/fasterRCNN/lib"
python setup.py build develop

echo "All extensions built successfully."
