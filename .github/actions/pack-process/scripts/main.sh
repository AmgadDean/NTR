#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

resolve_build_type
resolve_package_paths
make_zip_name

# Capture source versions for every package mode (AnyKernel3 and GKI).
BAKASU_VERSION="${BAKASU_VERSION:-disabled}"
BAKASU_COMMIT="${BAKASU_COMMIT:-unknown}"
SUSFS_VERSION="disabled"
SUSFS_HEADER="$GITHUB_WORKSPACE/include/linux/susfs.h"
if [[ -f "$SUSFS_HEADER" ]]; then
  detected_susfs="$(sed -nE 's/^[[:space:]]*#define[[:space:]]+SUSFS_VERSION[[:space:]]+"([^"]+)".*/\1/p' "$SUSFS_HEADER" | head -n1)"
  [[ -z "$detected_susfs" ]] || SUSFS_VERSION="$detected_susfs"
fi
export BAKASU_VERSION BAKASU_COMMIT SUSFS_VERSION
log_info "BakaSU version: $BAKASU_VERSION"
log_info "BakaSU commit: $BAKASU_COMMIT"
log_info "SuSFS version: $SUSFS_VERSION"

log_info "Packing $ZIP_NAME ($DEVICE_IMAGE, $BUILD_TYPE)"

shopt -s nullglob
MODULE_FILES=("$MODULES_DIR"/*.ko)
shopt -u nullglob
KO_COUNT="${#MODULE_FILES[@]}"

if (( KO_COUNT > 0 )); then
  PACKAGE_MODE=GKI
  PACKER="$SCRIPT_DIR/gki.sh"
  log_info "📦 Detected $KO_COUNT kernel module(s) → $PACKAGE_MODE"
else
  PACKAGE_MODE=AnyKernel3
  PACKER="$SCRIPT_DIR/anykernel3.sh"
  log_info "📦 No kernel modules detected → $PACKAGE_MODE"
fi
export KO_COUNT PACKAGE_MODE

bash "$PACKER"

[[ -f "$ZIP_PATH" ]] || die "Package was not created: $ZIP_PATH"

ZIP_SHA256="$(sha256sum "$ZIP_PATH" | awk '{print $1}')"
ZIP_SIZE="$(du -sh "$ZIP_PATH" | cut -f1)"
persist_env KO_COUNT PACKAGE_MODE ZIP_PATH ZIP_NAME ZIP_SHA256 ZIP_SIZE BAKASU_VERSION BAKASU_COMMIT SUSFS_VERSION

log_ok "Package ready: $ZIP_NAME ($PACKAGE_MODE, $ZIP_SIZE)"
echo "SHA256: $ZIP_SHA256"
