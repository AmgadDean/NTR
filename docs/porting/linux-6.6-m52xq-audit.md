# Linux 6.6 M52xq port audit

Status: source candidate identified; not yet integrated into this repository or build-tested here.

## Target

- Device: Samsung Galaxy M52 5G (SM-M526B/BR, `m52xq`)
- SoC: Qualcomm SM7325 / Snapdragon 778G (Yupik)
- Target OS: Android 16 / Samsung One UI
- Requested kernel line: Linux 6.6

## Candidate 6.6 source

- Repository: https://github.com/Project-Kernel-Panic/android_kernel_samsung_sm7325-6.6
- Branch: `wip-dev`
- Audited HEAD: `b678a42d44e2d575b7fab550ba3d8bd04092c61f`
- Kernel Makefile: Linux 6.6.144
- Repository parent: `LineageOS/android_kernel_qcom_sm8750`

This is a more relevant starting point than attempting to change the existing 5.4.302 kernel version in place. The candidate already contains:
- `arch/arm64/boot/dts/qcom/sm7325.dtsi`
- `arch/arm64/boot/dts/qcom/sm7325-samsung-common.dtsi`
- `arch/arm64/boot/dts/qcom/sm7325-samsung-m52xq.dts`
- `arch/arm64/configs/vendor/m52xq.config`
- Samsung battery, touchscreen, display, fingerprint, vibrator and other device support paths.

## Critical blockers before adoption

1. The M52 config is a vendor fragment, not a standalone `m52xq_defconfig`. Its merge/build integration must be verified and made reproducible.
2. The candidate M52 fragment enables `CONFIG_SECURITY_SELINUX_ALWAYS_PERMISSIVE=y`. The common device tree also supplies permissive SELinux boot arguments. Both must be removed for a production/One UI build.
3. The candidate tree is based on a Qualcomm SM8750/LineageOS kernel tree. The presence of an M52 DTS does not prove that the complete Samsung vendor driver set, module ABI, boot image layout, or One UI userspace interfaces are compatible.
4. The candidate has not yet been built in this repository, booted on an M52, or tested with the existing One UI firmware.
5. Existing NTR workflows and SuSFS/BakaSU integration target the current 5.4 tree. They must not be assumed compatible with 6.6.

## Porting sequence

1. Pin and mirror/audit the candidate source; do not alter `mck-oneui` or `upgrade/susfs-v2.4.0-m52-5.4`.
2. Verify Kconfig symbols, driver Makefiles, DT bindings, and all M52-specific dependencies against the candidate tree.
3. Create a strict SELinux-enforcing M52 config and remove permissive device-tree boot arguments.
4. Establish a reproducible clean 6.6 build and verify Image, DTBs, modules, and boot/vendor_boot packaging.
5. Compare required Samsung One UI interfaces and module compatibility against the M52 stock firmware.
6. Only after a clean baseline build, consider BakaSU/SuSFS integration as a separate stage.
7. Do not flash an experimental image until the image layout and recovery/rollback path are validated.

## Safety rule

This branch is experimental. The known-good 5.4.302 kernel and tested SuSFS v2.4.0 branch remain independent rollback options. No experimental build is approved for device flashing by this audit.


CI: the compile-only workflow is wired to this branch for the first enforcing build.
