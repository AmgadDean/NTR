# Linux 6.6 M52xq port audit

Status: first compile-only Linux 6.6 build passed; hardware/One UI compatibility remains unproven.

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

The candidate contains M52-specific device-tree and configuration paths, plus Samsung battery, touchscreen, display, fingerprint, vibrator and other device support. The presence of these files is not proof of full hardware or One UI compatibility.

## CI bring-up result

- NTR branch: `upgrade/linux-6.6-android16-m52xq`
- Workflow: `.github/workflows/Build_M52_6.6_Bringup.yml`
- Successful run: https://github.com/AmgadDean/NTR/actions/runs/49979626248
- Pinned candidate commit: `b678a42d44e2d575b7fab550ba3d8bd04092c61f`
- Result: kernel Image and M52 DTB compile steps succeeded; compile-only artifact uploaded.
- This is not a flashable package and has not been booted on hardware.

## Confirmed integration blockers

1. **Display panel mismatch:** the M52 DTS declares `samsung,s6e3hab-amb667an01`, but the candidate panel Makefile exposes `DRM_PANEL_SAMSUNG_S6E3FC3` and does not expose a `DRM_PANEL_SAMSUNG_S6E3HAB` build target. The config fragment's `CONFIG_DRM_PANEL_SAMSUNG_S6E3HAB=y` therefore does not establish that a matching panel driver is built. A compatible panel driver and its correct Kconfig wiring must be identified before display support can be considered viable.

2. **Touchscreen config symbols:** the fragment enables `CONFIG_TOUCHSCREEN_STM` and `CONFIG_TOUCHSCREEN_SYNAPTICS`, but those exact symbols are not present in the candidate touchscreen Kconfig. The Novatek symbol `CONFIG_TOUCHSCREEN_NT36XXX` is present and has a Makefile entry. The STM and Synaptics DT nodes therefore need a real matching driver/configuration or must be treated as unsupported; successful compilation does not validate touch.

3. **Permissive SELinux defaults:** the upstream M52 fragment sets `CONFIG_SECURITY_SELINUX_ALWAYS_PERMISSIVE=y`, and the common DTS has permissive boot arguments. The NTR bring-up workflow strips/disables the Kconfig option and rewrites the common DTS bootargs to enforcing for its compile-only test. This must be preserved in any future integration.

4. **Vendor ABI and boot packaging:** the candidate is based on a Qualcomm SM8750/LineageOS tree. Samsung One UI vendor module ABI, required Samsung hooks/interfaces, boot/vendor_boot/dtbo layout, firmware loading and userspace expectations remain unaudited.

5. **Config fragments can silently ignore unknown symbols:** a successful build alone is not evidence that every requested M52 feature was selected. The final configuration must be audited against actual Kconfig definitions and the generated `.config`.

## Porting sequence

1. Keep this work isolated from `mck-oneui` and `upgrade/susfs-v2.4.0-m52-5.4`.
2. Audit all M52 config symbols against candidate Kconfig/Makefiles; remove stale symbols and fail CI on unexpected config omissions.
3. Resolve the M52 display panel and touchscreen driver matches before any boot-image work.
4. Audit device-tree bindings, regulator/GPIO assignments, storage, USB, audio, sensors, fingerprint, battery/charging and thermal paths against the M52 stock firmware.
5. Establish a reproducible strict-SELinux build and verify Image, DTBs, modules and boot/vendor_boot packaging.
6. Compare Samsung One UI interfaces and module compatibility against the exact M52 firmware baseline.
7. Only after the clean baseline is validated, consider BakaSU/SuSFS integration as a separate stage.
8. Do not flash an experimental image until image layout and a tested recovery/rollback path are validated.

## Safety rule

This branch is experimental. The known-good Linux 5.4.302 kernel and tested SuSFS v2.4.0 branch remain independent rollback options. No Linux 6.6 build is approved for device flashing by this audit.

CI compile-only validation is wired through the branch-specific workflow.
