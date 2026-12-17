# Linux 6.6 M52xq port audit

Status: compile-only Linux 6.6 bring-up has verified several M52 display, touchscreen, SM5714 charging/battery and fingerprint objects. The candidate still has unresolved Novatek touch and SM5714 MUIC integration; battery calibration and hardware/One UI compatibility remain unproven. No bootable artifact exists.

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

## Revised driver audit (run #11 and follow-up source review)

The stricter CI run at https://github.com/AmgadDean/NTR/actions/runs/50000763152 now verifies the generated configuration and confirms the required object files exist after compilation.

### Confirmed compile coverage

- **Display:** the candidate DRM driver `panel-samsung-s6e3fc3.c` matches the M52 DTS compatible `samsung,s6e3hab-amb667an01`. `CONFIG_DRM_PANEL_SAMSUNG_S6E3FC3=y` was present and `panel-samsung-s6e3fc3.o` compiled. This is compile evidence only; panel initialization, timings, power sequencing and display-stack compatibility remain unvalidated.
- **STM touch:** `CONFIG_TOUCHSCREEN_STM=y` was present; `stm_i2c.o` and `stm_core.o` compiled from the Samsung `sec_input/stm` implementation.
- **Synaptics touch:** `CONFIG_TOUCHSCREEN_SYNAPTICS=y` was present and `synaptics_core.o` compiled from the Samsung `sec_input/synaptics` implementation.
- **Samsung SEC input framework:** `CONFIG_INPUT_SEC_INPUT=y` was present.
- **I2C:** `CONFIG_I2C=y` was present.

### Novatek remains blocked

The M52 DTS declares `compatible = "novatek,NVT-ts"`. The candidate file `drivers/input/touchscreen/novatek-nvt-ts.c` identifies itself as a driver for the Acer Iconia One 7's Novatek NT11205 controller and registers only the I2C ID `"NVT-ts"`; it has no OF match for the M52 compatible. The separate NT36XXX driver is present, but exact M52 controller/protocol/firmware compatibility and binding have not been established. Do not count either generic driver as M52 support without controller identification and a deliberate binding/driver validation.

### Additional M52 hardware paths still requiring audit

The M52 DTS includes Siliconmitus SM5714 charger and fuel-gauge nodes, Samsung SEC battery integration and an ET5xx fingerprint node. The run #11 build log provides positive compile evidence for these paths:

- `CONFIG_MFD_SM5714=y`, `CONFIG_CHARGER_SM5714=y` and `CONFIG_FUELGAUGE_SM5714=y` were merged into the build config. The SM5714 MFD core/IRQ objects, charger/charger-operational objects and fuel-gauge object all compiled.
- `CONFIG_BATTERY_SAMSUNG=y` was merged. Samsung SEC battery core, DT, sysfs, thermal, vote, ADC, CISD and time-to-full objects compiled.
- `CONFIG_SENSORS_FINGERPRINT=y` and `CONFIG_SENSORS_ET5XX=y` were merged. The Qualcomm fingerprint common framework and ET5xx SPI/data-transfer objects compiled. The DTS compatible `etspi,et5xx` matches the ET5xx driver's OF table.

This advances these components to **compile-verified**, not runtime-verified. The SM5714 MFD compatible matches `siliconmitus,sm5714mfd`; the charger, fuel-gauge and SEC battery OF compatibles match the M52 DTS nodes. The M52 sec_battery.h selects sec_battery_a52sxq_m52xq.h unless the unrelated CONFIG_SEC_A73XQ_PROJECT is set; the M52 config selects CONFIG_SEC_M52XQ_PROJECT, not A73XQ. The non-A73XQ Makefile path builds the root M52 SEC battery sources. The M52 DTS advertises a 5000 mAh capacity and includes SM5714 fuel-gauge calibration tables, but those values and tables have not been compared with the exact M52 stock firmware/device calibration. Do not alter or infer safe charging limits from compile results. Battery table values, charging policy, IRQ handling, thermal behavior, fingerprint SPI/regulator/GPIO behavior, Samsung vendor interfaces and real charging/fingerprint operation still require device validation. CI should assert these symbols and objects on every future bring-up run.

### SM5714 MUIC integration is unresolved

The SM5714 MFD source conditionally adds an sm5714-muic child only under CONFIG_MUIC_SM5714. The candidate tree has no SM5714 MUIC driver source or matching Kconfig/Makefile entry, and the M52 vendor config does not enable that symbol. The M52 SEC battery header and battery logic contain MUIC notifier integration, but that notifier API alone does not provide an SM5714 MUIC implementation. Do not add a guessed Kconfig symbol or enable a different vendor MUIC driver without proving its chip/bus/protocol compatibility. Treat wired cable classification, AFC/accessory detection and MUIC-mediated charger coordination as unresolved until the matching M52 implementation or a verified Type-C/PD path is identified.

The M52 DTS currently declares the SM5714 charger and fuel-gauge child nodes and an I2C MFD node with compatible siliconmitus,sm5714mfd. The charger and fuel-gauge drivers are present and compile-verified, but that does not validate interrupt routing, cable classification, charging policy or physical charging behavior.

### Follow-up CI finding

Run #15 (https://github.com/AmgadDean/NTR/actions/runs/50090383686) stopped in the readiness audit before compilation because its Kconfig grep recognized config but not menuconfig. The Qualcomm fingerprint symbol is declared using menuconfig, so this was a checker false negative, not evidence that the driver is absent. The workflow check has now been corrected to recognize both declaration forms; a new run is required to validate the fix and recompile the driver objects.

### Remaining risks

1. The candidate is based on a Qualcomm SM8750/LineageOS tree. Samsung One UI vendor module ABI, required Samsung hooks/interfaces, boot/vendor_boot/dtbo layout, firmware loading and userspace expectations remain unaudited.
2. Device-tree compilation does not establish runtime correctness of regulators, GPIOs, interrupts, clocks, firmware names or peripheral sequencing. SM5714 MUIC/cable-detection support remains missing or unverified, and the M52 battery calibration data has not been validated against stock firmware.
3. Strict SELinux is enforced in the compile-only workflow; preserve this in all future work.
4. The successful compile-only artifact is not a flashable or boot-tested kernel.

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
