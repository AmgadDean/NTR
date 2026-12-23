#!/usr/bin/env bash
set -euo pipefail

source "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is required}/.github/lib/common.sh"

resolve_ksu_version_suffix() {
  KSU_VERSION_SUFFIX=""
  [[ "$BUILD_TYPE" == "KSU" ]] || return 0

  local cmd_file="$OUT_DIR/drivers/kernelsu/.ksu.o.cmd"
  local version

  if [[ ! -f "$cmd_file" ]]; then
    log_warn "KernelSU build metadata not found ($cmd_file); the package name gets no version suffix"
    return 0
  fi

  if version="$(grep -oP -- '-DKSU_VERSION=\\K[0-9]+' "$cmd_file" | sed -n 1p)" && [[ -n "$version" ]]; then
    KSU_VERSION_SUFFIX="-$version"
  else
    log_warn "KSU_VERSION not found in $cmd_file; the package name gets no version suffix"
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

  ZIP_NAME="${zip_prefix}_${OS}_${VARIANT}_${kernel_version}_${BUILD_TYPE}${KSU_VERSION_SUFFIX}_${build_date}.zip"
  ZIP_PATH="$PACKAGE_BASE/$ZIP_NAME"
  export ZIP_NAME ZIP_PATH KERNEL_VERSION="$kernel_version" BUILD_DATE="$build_date"
}
