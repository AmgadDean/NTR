#!/usr/bin/env bash
set -euo pipefail

source "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is required}/.github/lib/common.sh"

resolve_ksu_version_suffix() {
  KSU_VERSION_SUFFIX=""
  [[ "$BUILD_TYPE" == "KSU" ]] || return 0

  local cmd_file version
  cmd_file="$OUT_DIR/drivers/kernelsu/.ksu.o.cmd"

  # Some kernel build layouts place the command file under a slightly
  # different output subdirectory. Search the output tree before giving up.
  if [[ ! -f "$cmd_file" ]]; then
    cmd_file="$(find "$OUT_DIR" -type f -name '.ksu.o.cmd' -print -quit 2>/dev/null || true)"
  fi

  if [[ -z "$cmd_file" || ! -f "$cmd_file" ]]; then
    log_warn "KernelSU build metadata (.ksu.o.cmd) was not generated; keeping the stable ZIP name without a KSU version suffix"
    return 0
  fi

  # PCRE's \K resets the reported match start; only capture the numeric
  # value following the KSU_VERSION define.
  if version="$(grep -oP -- '-DKSU_VERSION=\K[0-9]+' "$cmd_file" | sed -n '1p')" && [[ -n "$version" ]]; then
    KSU_VERSION_SUFFIX="-$version"
    log_info "Detected KernelSU version suffix: $KSU_VERSION_SUFFIX"
  else
    log_warn "KSU_VERSION define not found in $cmd_file; keeping the stable ZIP name"
  fi
}

make_zip_name() {
  require_vars KERNEL_NAME OS VARIANT PACKAGE_BASE OUT_DIR GITHUB_WORKSPACE
  resolve_ksu_version_suffix

  local kernel_version
  kernel_version="$(make -s -C "$GITHUB_WORKSPACE" O="$OUT_DIR" kernelrelease)"
  [[ -n "$kernel_version" ]] || die "Unable to determine kernel release for package name"
  kernel_version="${kernel_version//[^A-Za-z0-9._+-]/_}"

  local build_date
  build_date="$(date +%Y%m%d)"

  local zip_prefix="$KERNEL_NAME"
  [[ "$VARIANT" != "m52xq" ]] || zip_prefix="M52AGD"

  local bakasu_label=""
  if [[ "${KERNELSU_ENABLED:-false}" == "true" ]]; then
    bakasu_label="${BAKASU_VERSION:-unknown}"
    bakasu_label="${bakasu_label//[^A-Za-z0-9._+-]/_}"
    bakasu_label="_${bakasu_label}"
  fi
  ZIP_NAME="${zip_prefix}_${OS}_BAKASU26${bakasu_label}_${build_date}.zip"
  ZIP_PATH="$PACKAGE_BASE/$ZIP_NAME"
  export ZIP_NAME ZIP_PATH KERNEL_VERSION="$kernel_version" BUILD_DATE="$build_date"
}
