#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="${ROOT_DIR}/external/STTran"
UPSTREAM_URL="${1:-https://github.com/yrcong/STTran.git}"

mkdir -p "${ROOT_DIR}/external"

if [ -d "${TARGET_DIR}" ]; then
  echo "STTran already exists at: ${TARGET_DIR}"
  echo "Delete it manually if you want a fresh clone."
  exit 0
fi

git clone "${UPSTREAM_URL}" "${TARGET_DIR}"
echo "Cloned STTran to: ${TARGET_DIR}"
echo "Next step: python scripts/patch_sttran_portability.py --sttran-dir \"${TARGET_DIR}\""
