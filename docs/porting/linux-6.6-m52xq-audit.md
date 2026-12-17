# Linux 6.6 M52xq port audit

Status: first compile-only Linux 6.6 build passed; hardware/One UI compatibility remains unproven. No bootable artifact exists.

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

The candidate contains M52-specific DTS and config paths, but the first successful build only proves that the selected kernel and DTS targets compile. It does not prove that the candidate contains the Samsung vendor drivers required by the M52 firmware.

## CI bring-up result

- NTR branch: `upgrade/linux-6.6-android16-m52xq`
- Workflow: `.github/workflows/Build_M52_6.6_Bringup.yml`
- Successful run: https://github.com/AmgadDean/NTR/actions/runs/49979626248
- Pinned candidate commit: `b678a42d44e2d575b7fab550ba3d8bd04092c61f`
- Result: kernel Image and M52 DTB compile steps succeeded; compile-only artifact uploaded.
- This is not a flashable package and has not been booted on hardware.

## Confirmed hardware-driver gaps

### 1. Display panel

The M52 DTS declares `samsung,s6e3hab-amb667an01`. The candidate's DRM panel drivers include Samsung S6E3HA2 and S6E3FC3, but neither advertises the M52 panel's exact compatible string. A similarly named controller is not sufficient evidence that its init sequence, timings, brightness, DSI mode, or Samsung display features match.

The known M52 vendor kernel has a dedicated Samsung display implementation:
- https://github.com/LineageOS/android_kernel_samsung_sm7325/tree/9f7591664c86d438f729cf3cad888a11745a8fcf/techpack/display/msm/samsung/S6E3HAB_AMB667AN01
- Its panel is wired through Samsung's MSM display techpack, not the candidate's generic DRM panel framework.

Porting this panel is therefore a display-stack integration task, not just adding a Kconfig symbol. Do not substitute S6E3HA2 or S6E3FC3 without hardware-specific proof.

### 2. STM touchscreen

The M52 DTS node uses `compatible = "stm,stm_ts"`. The candidate has the generic upstream `stmfts.c` driver, but its OF match is only `st,stmfts`; it is not the Samsung M52 driver and does not bind to the M52 DTS compatible.

The known M52 vendor kernel has a separate Samsung driver under:
- https://github.com/LineageOS/android_kernel_samsung_sm7325/tree/9f7591664c86d438f729cf3cad888a11745a8fcf/drivers/input/sec_input/stm

Its Kconfig symbol is `CONFIG_TOUCHSCREEN_STM`. This Samsung driver and its dependencies need a deliberate Linux 6.6 port.

### 3. Synaptics touchscreen

The M52 DTS node uses `compatible = "synaptics,synaptics_ts"`. The candidate does not contain the Samsung `drivers/input/sec_input/synaptics` implementation required by the M52 vendor stack.

The known M52 vendor implementation is here:
- https://github.com/LineageOS/android_kernel_samsung_sm7325/tree/9f7591664c86d438f729cf3cad888a11745a8fcf/drivers/input/sec_input/synaptics

Its `CONFIG_TOUCHSCREEN_SYNAPTICS` option is not interchangeable with a generic touchscreen driver. It must be ported with the Samsung sec_input framework and its dependencies.

### 4. Novatek touchscreen

The M52 DTS also declares `compatible = "novatek,NVT-ts"`. The candidate contains generic Novatek touchscreen code and an NT36XXX driver, but that alone does not prove compatibility with the M52 controller, its protocol, firmware, GPIO sequence, or Samsung integration. Validate the exact device ID and driver match before enabling this node.

## Other confirmed risks

1. **Permissive SELinux defaults:** the upstream M52 fragment sets `CONFIG_SECURITY_SELINUX_ALWAYS_PERMISSIVE=y`, and the common DTS has permissive boot arguments. The NTR bring-up workflow strips/disables the Kconfig option and rewrites the common DTS bootargs to enforcing for its compile-only test. Preserve enforcing mode in all future work.
2. **Vendor ABI and boot packaging:** the candidate is based on a Qualcomm SM8750/LineageOS tree. Samsung One UI vendor module ABI, required Samsung hooks/interfaces, boot/vendor_boot/dtbo layout, firmware loading and userspace expectations remain unaudited.
3. **Config fragments can silently ignore unknown symbols:** a successful build alone is not evidence that every requested M52 feature was selected. Audit the final generated `.config` and fail CI on required symbols that are absent or unresolved.

## Recommended porting sequence

1. Keep this work isolated from `mck-oneui` and `upgrade/susfs-v2.4.0-m52-5.4`.
2. Audit every M52 config symbol against candidate Kconfig/Makefiles and the generated `.config`.
3. Port the Samsung sec_input framework and exact STM/Synaptics M52 drivers to Linux 6.6, including required common dependencies. Validate the Novatek driver separately.
4. Decide whether to port the Samsung MSM display techpack or implement a proper DRM panel driver for the exact S6E3HAB/AMB667AN01 panel. Do not use a similarly named panel as a shortcut.
5. Audit device-tree bindings, regulator/GPIO assignments, storage, USB, audio, sensors, fingerprint, battery/charging and thermal paths against M52 stock firmware.
6. Establish strict-SELinux build and verify Image, DTBs, modules and boot/vendor_boot packaging.
7. Compare Samsung One UI interfaces and module compatibility against the exact M52 firmware baseline.
8. Only after a clean baseline is validated, consider BakaSU/SuSFS integration as a separate stage.
9. Do not flash an experimental image until image layout and a tested recovery/rollback path are validated.

## Safety rule

This branch is experimental. The known-good Linux 5.4.302 kernel and tested SuSFS v2.4.0 branch remain independent rollback options. No Linux 6.6 build is approved for device flashing by this audit.

CI compile-only validation is wired through the branch-specific workflow.
