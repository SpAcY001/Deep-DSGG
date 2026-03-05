#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STTRAN_DIR="${1:-${ROOT_DIR}/external/STTran}"
DATA_PATH="${2:-${ROOT_DIR}/dataset/ag}"

echo "[1/4] Ensure STTran source is available"
if [ ! -d "${STTRAN_DIR}" ]; then
  bash "${ROOT_DIR}/scripts/clone_upstream_sttran.sh"
fi

echo "[2/4] Apply STTran portability patches"
python "${ROOT_DIR}/scripts/patch_sttran_portability.py" --sttran-dir "${STTRAN_DIR}"

echo "[3/4] Build native extensions"
bash "${ROOT_DIR}/scripts/build_sttran_extensions.sh" "${STTRAN_DIR}"

echo "[4/4] Run preflight checks"
python "${ROOT_DIR}/scripts/preflight_sttran.py" --sttran-dir "${STTRAN_DIR}" --data-path "${DATA_PATH}"

echo "Train-ready setup completed."
