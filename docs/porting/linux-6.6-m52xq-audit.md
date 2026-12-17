# Linux 6.6 M52xq port audit

Status: compile-only Linux 6.6 bring-up passes, but the candidate does not yet contain the Samsung M52 touchscreen/display driver stack. Hardware and One UI compatibility remain unproven. No bootable artifact exists.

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

The candidate contains M52-specific DTS and config paths, but compiling the kernel and DTB does not prove that the Samsung vendor drivers required by M52 firmware are present or enabled.

## CI bring-up result

- NTR branch: `upgrade/linux-6.6-android16-m52xq`
- Workflow: `.github/workflows/Build_M52_6.6_Bringup.yml`
- Latest successful run: https://github.com/AmgadDean/NTR/actions/runs/49987166641 (run #6)
- Pinned candidate commit: `b678a42d44e2d575b7fab550ba3d8bd04092c61f`
- Result: kernel Image and M52 DTB compile steps succeeded; compile-only artifact uploaded.
- This is not a flashable package and has not been booted on hardware.

## Confirmed hardware-driver gaps

### 1. Display panel

The M52 DTS declares `samsung,s6e3hab-amb667an01`. The candidate's DRM panel Makefile lists S6E3HA2 and S6E3FC3 drivers, but does not list an S6E3HAB driver. The M52 vendor config requests `CONFIG_DRM_PANEL_SAMSUNG_S6E3HAB=y`, but a config fragment entry does not create a driver or guarantee the symbol exists.

The known M52 vendor kernel has a dedicated Samsung display implementation:
- https://github.com/LineageOS/android_kernel_samsung_sm7325/tree/9f7591664c86d438f729cf3cad888a11745a8fcf/techpack/display/msm/samsung/S6E3HAB_AMB667AN01
- It is wired through Samsung's MSM display techpack, not the candidate's generic DRM panel framework.

Porting this panel is a display-stack integration task. Do not substitute S6E3HA2 or S6E3FC3 without hardware-specific proof.

### 2. STM touchscreen

The M52 DTS node uses `compatible = "stm,stm_ts"`. The M52 config requests `CONFIG_TOUCHSCREEN_STM=y`, but the candidate touchscreen Kconfig/Makefile does not define or build that Samsung driver. The candidate's generic `stmfts.c` is selected by `CONFIG_TOUCHSCREEN_STMFTS` and matches `st,stmfts`, not the M52 compatible string. It is not a drop-in replacement.

The known M52 vendor implementation is under:
- https://github.com/LineageOS/android_kernel_samsung_sm7325/tree/9f7591664c86d438f729cf3cad888a11745a8fcf/drivers/input/sec_input/stm

Port this Samsung driver and its sec_input dependencies deliberately for Linux 6.6.

### 3. Synaptics touchscreen

The M52 DTS node uses `compatible = "synaptics,synaptics_ts"`. The M52 config requests `CONFIG_TOUCHSCREEN_SYNAPTICS=y`, but the candidate touchscreen Kconfig/Makefile does not define or build the Samsung Synaptics driver. A generic touchscreen option is not equivalent.

The known M52 vendor implementation is under:
- https://github.com/LineageOS/android_kernel_samsung_sm7325/tree/9f7591664c86d438f729cf3cad888a11745a8fcf/drivers/input/sec_input/synaptics

It must be ported with the Samsung sec_input framework and dependencies.

### 4. Novatek touchscreen

The M52 DTS declares `compatible = "novatek,NVT-ts"`. The candidate contains generic Novatek/NT36XXX code, but that alone does not prove compatibility with the M52 controller, protocol, firmware, GPIO sequence, or Samsung integration. Validate the exact device ID and driver match before enabling this node.

## Other confirmed risks

1. **Permissive SELinux defaults:** the upstream M52 fragment sets `CONFIG_SECURITY_SELINUX_ALWAYS_PERMISSIVE=y`, and the common DTS has permissive boot arguments. The NTR bring-up workflow strips/disables the Kconfig option and rewrites the common DTS bootargs to enforcing for its compile-only test. Preserve enforcing mode in all future work.
2. **Config fragment symbols may be silently ignored:** the candidate's M52 fragment requests Samsung-specific STM, Synaptics and S6E3HAB options that are not defined/built in the inspected candidate touchscreen/panel Kconfig and Makefiles. The successful compile is not evidence those drivers are enabled. Add generated-`.config` and driver-presence assertions before treating any M52 feature as supported.
3. **Vendor ABI and boot packaging:** the candidate is based on a Qualcomm SM8750/LineageOS tree. Samsung One UI vendor module ABI, required Samsung hooks/interfaces, boot/vendor_boot/dtbo layout, firmware loading and userspace expectations remain unaudited.
4. **Device-tree bindings:** compile success does not establish runtime correctness of regulators, GPIOs, interrupts, clocks, firmware names or peripheral sequencing.

## Recommended porting sequence

1. Keep this work isolated from `mck-oneui` and `upgrade/susfs-v2.4.0-m52-5.4`.
2. Add CI checks that fail when required M52 driver Kconfig symbols are undefined, missing from the final `.config`, or absent from the corresponding Makefile.
3. Port the Samsung sec_input common framework, then STM and Synaptics M52 drivers to Linux 6.6. Build each stage before adding the next driver.
4. Validate Novatek against the exact M52 controller and firmware.
5. Decide whether to port the Samsung MSM display techpack or implement a proper DRM driver for the exact S6E3HAB/AMB667AN01 panel. Do not use a similarly named panel as a shortcut.
6. Audit device-tree bindings, regulator/GPIO assignments, storage, USB, audio, sensors, fingerprint, battery/charging and thermal paths against M52 stock firmware.
7. Establish strict-SELinux build and verify Image, DTBs, modules and boot/vendor_boot packaging.
8. Compare Samsung One UI interfaces and module compatibility against the exact M52 firmware baseline.
9. Only after a clean baseline is validated, consider BakaSU/SuSFS integration as a separate stage.
10. Do not flash an experimental image until image layout and a tested recovery/rollback path are validated.

## Safety rule

This branch is experimental. The known-good Linux 5.4.302 kernel and tested SuSFS v2.4.0 branch remain independent rollback options. No Linux 6.6 build is approved for device flashing by this audit.

CI compile-only validation is wired through the branch-specific workflow.
