#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

require_vars KERNEL_NAME AK3_REPO DTB_NAME OUT_DIR ZIP_PATH

BOOT_DIR="$OUT_DIR/arch/arm64/boot"
require_files "$BOOT_DIR/Image" "$BOOT_DIR/dts/vendor/qcom/$DTB_NAME" "$BOOT_DIR/dtbo.img"

AK3_DIR="$RUNNER_TEMP/${KERNEL_NAME}-AnyKernel3"
rm -rf "$AK3_DIR"
git clone --depth=1 "$AK3_REPO" "$AK3_DIR"

cp "$BOOT_DIR/Image" "$AK3_DIR/Image"
cp "$BOOT_DIR/dts/vendor/qcom/$DTB_NAME" "$AK3_DIR/dtb"
cp "$BOOT_DIR/dtbo.img" "$AK3_DIR/dtbo.img"

# Read the exact BakaSU revision and SuSFS version used for this build.
KSU_DIR="$GITHUB_WORKSPACE/KernelSU"
BAKASU_VERSION="unknown"
if [[ -d "$KSU_DIR/.git" ]]; then
  BAKASU_VERSION="$(git -C "$KSU_DIR" describe --tags --always 2>/dev/null || git -C "$KSU_DIR" rev-parse --short HEAD)"
fi

SUSFS_VERSION="disabled"
SUSFS_HEADER="$GITHUB_WORKSPACE/include/linux/susfs.h"
if [[ -f "$SUSFS_HEADER" ]]; then
  detected_susfs="$(sed -nE 's/^[[:space:]]*#define[[:space:]]+SUSFS_VERSION[[:space:]]+"([^"]+)".*/\1/p' "$SUSFS_HEADER" | head -n1)"
  [[ -z "$detected_susfs" ]] || SUSFS_VERSION="$detected_susfs"
fi

BANNER_DEVICE="${VARIANT:-m52xq}"
BANNER_VERSION="${KERNEL_VERSION:-unknown}"
BANNER_BUILD_TIME="$(TZ=Africa/Cairo date '+%Y-%m-%d %H:%M:%S %Z')"

cat > "$AK3_DIR/banner" <<BANNER_EOF
==============================================
                  M52AGD
           BAKASU KERNEL INSTALLER
==============================================

        Samsung Galaxy M52 ($BANNER_DEVICE)
           One UI | Linux 5.4

----------------------------------------------
        BakaSU       : $BAKASU_VERSION
        BakaSU SHA   : $BAKASU_COMMIT
        SUSFS        : $SUSFS_VERSION
----------------------------------------------

        Kernel       : $BANNER_VERSION
        Build Date   : ${BANNER_BUILD_TIME% *}
        Build Time   : ${BANNER_BUILD_TIME#* }
==============================================

            Installing kernel...
==============================================
BANNER_EOF

(
  cd "$AK3_DIR"
  zip -r -9 "$ZIP_PATH" . -x '.git' -x '.git/*' -x '*/.git/*'
)

log_ok "AnyKernel3 package created with M52AGD BakaSU/SuSFS installer banner"
