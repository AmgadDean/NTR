# Linux 6.6 M52xq port audit

Status: compile-only Linux 6.6 bring-up has verified several M52 display, touchscreen, SM5714 charging/battery and fingerprint objects. The candidate still has unresolved Novatek touch and the SM5714 MUIC has a known M52 source but is not yet ported; battery calibration and hardware/One UI compatibility remain unproven. No bootable artifact exists.

## Target

- Device: Samsung Galaxy M52 5G (SM-M526B/BR, `m52xq`)
- SoC: Qualcomm SM7325 / Snapdragon 778G (Yupik)
- Target OS: Android 16 / Samsung One UI 8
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

The stricter CI run at https://github.com/AmgadDean/NTR/actions/runs/50000763152 and follow-up run #20 at https://github.com/AmgadDean/NTR/actions/runs/50102563074 verify the generated configuration and confirm the required object files exist after compilation. Run #20 completed successfully on commit `589148f2fd7a54bad25d4616740f2ac392c8f37e` and uploaded compile-only artifact `m52xq-linux-6.6-compile-only` (SHA-256 `865d5d59c9cc9f8ba783e3a6ce17ca0413d984be7fdda1ee511d394bfc487961`).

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

### SM5714 MUIC: exact M52 reference found; 6.6 port still pending

The missing implementation has now been located in the user's M52 stock source repository, `AmgadDean/m52-ost`, branch `sep-15/stock`, and independently in `JingMatrix/samsung_sm7325`. The matching M52 implementation is split into:

- `drivers/muic/sm/sm5714/sm5714-muic.c` (stock blob SHA `5ccfc0ca45a9df4daa4792a5aedfb4176d98614e`)
- `drivers/muic/sm/sm5714/sm5714-muic-afc.c` (stock blob SHA `d38a5be7490cc9d0c2d377780608177a6441a928`)
- `drivers/muic/sm/sm5714/sm5714-muic-pdic.c` (stock blob SHA `4e85c304bf876e68c0b4f2858163a778c70503ba`)
- `drivers/muic/sm/sm5714/Kconfig`, `Makefile`, and `include/linux/muic/sm/sm5714/sm5714-muic.h`.

The stock Kconfig defines `MUIC_SM5714` depending on Samsung's `USE_MUIC`; the Makefile links the main MUIC and AFC objects and conditionally links PDIC integration. The 6.6 candidate MFD core already has a conditional `CONFIG_MUIC_SM5714` child-cell entry, but the candidate does not contain the corresponding `drivers/muic/sm/sm5714` driver directory or its Kconfig/Makefile. Candidate M52 MUIC common headers exist and select the M52-specific definitions, but this is not proof that all required common MUIC implementation and notifier services are present.

The reference driver is not a standalone drop-in. Its includes and call paths depend on Samsung MUIC common/notifier APIs, PDIC notifier or Type-C manager notifier, VBUS notifier, Samsung SEC battery/charging helpers, MFD SM5714 register interfaces, and optional factory/USB notification integrations. The PDIC companion also uses Samsung-specific notification structures and cable/role/water handling. These dependencies must be mapped against the 6.6 candidate before importing code. In particular, confirm that the candidate's MUIC common implementation, notifier providers, PDIC notifier ABI, Type-C manager, VBUS notifier, and Samsung battery APIs match the M52 stock interfaces.

The stock M52 tree also confirms that MUIC common is a separate required subsystem, not just a header dependency. Its `drivers/muic/common/Kconfig` defines `USE_MUIC`, `MUIC_NOTIFIER`, `MUIC_HV` and `MUIC_SUPPORT_PDIC`; its Makefile builds `muic-core.o`, `muic_notifier.o` and `muic_param.o`. The stock `drivers/Kconfig` explicitly sources both `drivers/muic/common/Kconfig` and `drivers/muic/sm/sm5714/Kconfig`, while `drivers/Makefile` descends into `muic/common/`. The 6.6 candidate has M52-selected MUIC headers under `include/linux/muic/common/` and the SM5714 MUIC register header under `include/linux/muic/sm/sm5714/`, but the corresponding `drivers/muic/common` and `drivers/muic/sm/sm5714` source/Kconfig/Makefile integration is absent. The candidate also has the PDIC notifier and Type-C manager public headers, but their Samsung notifier provider source files and VBUS notifier implementation are absent at the stock paths. Candidate code search found no implementations of `muic_notifier_register`, `manager_notifier_register`, or `muic_set_hiccup_mode`. This is a broader missing Samsung MUIC subsystem, not merely one missing SM5714 child driver.

The M52 stock reference further shows optional dependencies that must be gated or ported deliberately: `CONFIG_MUIC_SUPPORT_PDIC`, `CONFIG_USB_TYPEC_MANAGER_NOTIFIER`, `CONFIG_IF_CB_MANAGER`, `CONFIG_VBUS_NOTIFIER`, `CONFIG_MUIC_NOTIFIER`, `CONFIG_BATTERY_SAMSUNG`, `CONFIG_SEC_FACTORY`, `CONFIG_USB_EXTERNAL_NOTIFY`, and Samsung-specific `sec_param`/factory interfaces. Porting only the three SM5714 files without their common provider and matching notifier ABI would leave unresolved symbols or, worse, mismatched runtime event semantics.

**Status:** exact chip-specific source found; no driver code has been copied or enabled in the 6.6 branch yet. Do not enable `CONFIG_MUIC_SM5714` until the dependency/API port compiles and the MFD child probe path is validated. Wired cable classification, AFC/QC behavior, accessory detection, PDIC role/water handling, and MUIC-mediated charger coordination remain runtime-unverified.

The M52 DTS declares the SM5714 charger and fuel-gauge child nodes and an I2C MFD node with compatible `siliconmitus,sm5714mfd`. The charger and fuel-gauge drivers are compile-verified, but that does not validate interrupt routing, MUIC operation, charging policy or physical charging behavior.

### Run #20 validation update

Run #20 completed successfully: the enforcing configuration, M52 driver readiness checks, kernel Image, M52 DTB and required display/touch/SM5714 charger-fuel-gauge/SEC battery/fingerprint object assertions all passed. The MUIC diagnostic intentionally remains unresolved because the candidate does not contain the Samsung MUIC provider/driver implementation. Artifact SHA-256: `865d5d59c9cc9f8ba783e3a6ce17ca0413d984be7fdda1ee511d394bfc487961`. This is compile-only evidence; no bootable package or hardware validation resulted.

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


### MUIC provider source inventory (follow-up audit)

A second pass compared the M52 stock provider implementations with the pinned 6.6 candidate:

- Stock drivers/muic/common/Makefile builds a composite common_muic from muic-core.o, muic_notifier.o and muic_param.o; muic_sysfs.o is conditional on CONFIG_MUIC_COMMON_SYSFS. The stock common Kconfig defines USE_MUIC, MUIC_NOTIFIER, MUIC_HV, and MUIC_SUPPORT_PDIC. The candidate has only the M52-selected public headers under include/linux/muic/common/; the provider directory and its Kconfig/Makefile are absent.
- The stock common core is not just a notifier shim: it exports MUIC platform-data callbacks and AFC voltage/hiccup helpers, initializes Samsung switch/sysfs-facing devices, and registers dock/cable-data notifier clients. Importing it requires matching Samsung class, switch, factory-parameter, AFC and platform-data interfaces.
- The stock M52 PDIC provider is drivers/usb/typec/common/pdic_notifier.c; its notifier ABI is Samsung-specific. The 6.6 candidate has the public PDIC notifier header but no provider source at that path.
- The stock Type-C manager provider is drivers/usb/typec/manager/usb_typec_manager_notifier.c. It is a substantially larger combined notification implementation, not a small generic notifier wrapper. The candidate has the manager public header but no provider source at the stock path. Do not substitute upstream generic Type-C notifier code for this Samsung ABI.
- The stock VBUS provider is drivers/usb/common/vbus_notifier/vbus_notifier.c; the candidate has the public VBUS header but no provider source at the stock path.
- The candidate does contain drivers/battery/common/sec_pd.c, but that is the Samsung SEC PD/PDO helper implementation, not a replacement for the PDIC notifier provider or Type-C manager event broker. Presence of this file does not close the notifier gap.
- Stock MUIC sysfs is a separate optional source (muic_sysfs.c) and should remain disabled until the Samsung sec-class/device and attribute ABI is audited. The first bring-up should avoid enabling optional sysfs/factory integrations unless their exact dependencies are present.

**Port decision:** do not copy the stock MUIC framework or SM5714 driver yet. The missing provider set spans three Samsung event brokers (MUIC, PDIC/manager, VBUS), with public headers already present in 6.6 but no matching implementations. The next safe unit of work is to diff each stock provider's public structures, exported symbols, Kconfig dependencies and call sites against candidate 6.6, then port one provider at a time behind disabled-by-default Kconfig options. Start with the smallest self-contained MUIC notifier implementation only if its header ABI and dependencies match exactly; otherwise port the shared provider dependencies first. Keep MUIC_SM5714, MUIC_SUPPORT_PDIC, AFC/QC, and Type-C event integration disabled until the full provider chain links and object/symbol checks pass.

This is source-inventory evidence only. No MUIC code was copied, no Kconfig option was enabled, and no charging/accessory behavior has been tested on hardware.


### MUIC notifier ABI comparison

The M52 stock notifier header and the 6.6 candidate's M52-selected header are byte-for-byte identical: both resolve to Git blob SHA d597021059e1299f08db614247f6024a6ecd9435. This removes one header-layout uncertainty for the MUIC notifier provider, but does not prove its implementation can be dropped in unchanged.

The stock drivers/muic/common/muic_notifier.c is 17,305 bytes and exports the MUIC notifier registration/unregistration and attach/detach/logical-attach APIs, plus PDIC/pogo notifier helpers and the switch_device symbol. Its direct includes are module/kernel/device/notifier headers, optional switch support, the MUIC public headers, and linux/sec_class.h. Before importing it, verify the candidate sec_class API and configuration guards, inspect all external symbol references, and compile it as a standalone disabled-by-default MUIC_NOTIFIER object. Keep the larger MUIC core, PDIC provider, Type-C manager, VBUS provider and SM5714 driver out of that first compile test.

The stock PDIC notifier header is also byte-for-byte identical to the candidate public header (Git blob SHA 3d7a349eeaec625cd9df1a6573685e96516f881b), but the provider source is absent from candidate 6.6 and pulls in PDIC core/sysfs, USB notification and battery notification interfaces. Header identity alone is not enough to enable PDIC event handling.

**Next isolated test candidate:** MUIC notifier provider only, with its Kconfig symbol disabled by default and no MUIC_SM5714 or PDIC integration enabled. No source has been imported yet; no compile or runtime claim is made.


### MUIC notifier isolated-build dependency review

The pinned candidate's M52-selected notifier header is the exact stock M52 header (blob SHA `d597021059e1299f08db614247f6024a6ecd9435`). The candidate's top-level `include/linux/muic/common/muic_notifier.h` is only a selector; its `#else` path includes `muic_notifier_a52sxq_m52xq.h`. This distinction matters when comparing the actual ABI.

The candidate also provides `include/linux/sec_class.h`, which forwards to `include/linux/samsung/sec_class.h`. That header declares `sec_device_create` and `sec_device_destroy` when `CONFIG_DRV_SAMSUNG` is enabled, and the candidate has a matching `drivers/samsung/sec_class.c` provider built through `drivers/samsung/Makefile`. Thus the notifier's optional sec-class device creation has a candidate-side provider; it is not a missing include. The candidate sec-class implementation uses the Linux 6.4+ `class_create("sec")` signature, appropriate for the pinned 6.6 kernel.

For a first compile-only notifier object, the safe feature boundary is:
- Enable only the common MUIC notifier object and its prerequisite `USE_MUIC`/I2C Kconfig plumbing.
- Keep `CONFIG_PDIC_NOTIFIER`, `CONFIG_PDIC_SLSI_NON_MCU`, `CONFIG_MUIC_SM5504_POGO`, `CONFIG_SEC_FACTORY`, and `CONFIG_MUIC_COMMON_SYSFS` disabled. This excludes the optional Samsung PDIC context ABI, secondary notifier chain, pogo path, factory switch path and sysfs subsystem from the first compile.
- Do not add `muic-core.o`, `muic_param.o`, PDIC/Type-C/VBUS providers, or the SM5714 MUIC driver to this test.
- Verify the object compiles and inspect undefined symbols before any link/config enablement. The source's own notifier-chain APIs are local to this provider; compile success alone will not establish the full MUIC event path.

The candidate's sec-class API is therefore a mapped dependency, but no compile test has yet been run. The next implementation change should add the notifier source as an isolated, disabled-by-default build target in the experimental branch's CI overlay, then assert the object and inspect its undefined-symbol list. Do not enable the notifier in a device config and do not enable `MUIC_SM5714`.


### Isolated MUIC notifier compile-test staged

The exact M52 stock `drivers/muic/common/muic_notifier.c` (blob SHA `d190154f1fc91c1ecc21346675c369e5af0b5e89`, 17,305 bytes) has now been copied unchanged into this experimental NTR branch at `porting/linux-6.6/muic/muic_notifier.c`. It is not added to the main kernel source tree or any stable branch.

The branch-specific compile-only workflow now overlays that single source into the pinned candidate, adds a minimal temporary Kconfig/Makefile target for `USE_MUIC` and `MUIC_NOTIFIER`, and requests only the notifier provider. The optional PDIC notifier, non-MCU PDIC chain, pogo, factory switch and MUIC sysfs features are explicitly disabled for this first compile. The workflow also checks the notifier object and exports its undefined-symbol list as an artifact, rejecting unexpected PDIC/Type-C/VBUS notifier references.

This is a compile experiment only: the source is not yet integrated into the candidate repository, no MUIC core or SM5714 driver is included, and no device configuration or runtime event path is enabled. The first CI result must be reviewed for compile errors and symbol dependencies before any further provider is ported. The compile workflow is not a flashable build.


### Optional Android switch header compatibility finding

The pinned 6.6 candidate does not contain `include/linux/switch.h`, while the stock MUIC notifier includes it unconditionally. In this first isolated compile overlay, all Android switch/factory paths are explicitly disabled, so the workflow now removes only that unused include from the temporary staged copy before compilation. The canonical stock source under `porting/linux-6.6/muic/muic_notifier.c` remains unchanged. This is a narrow compile-test adaptation, not an implementation of Android switch support; switch/factory integration remains out of scope and unresolved.



### MUIC notifier compile failure: PDIC destination enum

The first isolated notifier compile reached `muic_notifier.c` and failed because the M52 notifier source references `PDIC_NOTIFY_DEV_PDIC` in the two virtual-Type-C attach/detach helpers, while the candidate M52 notifier header includes the PDIC notifier ABI only when `CONFIG_PDIC_NOTIFIER` is enabled. That option is deliberately disabled in this isolated test, and the destination argument is not consumed by `__set_noti_cxt_dest()` when PDIC notifier support is off.

The CI-only staged copy now substitutes destination value `0` for those references while keeping `CONFIG_PDIC_NOTIFIER` disabled. This is strictly a compile-test adaptation: it does not enable virtual-Type-C/PDIC events, does not modify the canonical stock source in this repository, and must not be carried into a runtime integration without the matching Samsung PDIC notifier ABI and providers. The next run must verify that the notifier object compiles and that its undefined-symbol list has no PDIC/Type-C/VBUS provider dependencies.


### Run #31: notifier compiles; Samsung MUIC/AFC provider symbols block final link

Run #31 (https://github.com/AmgadDean/NTR/actions/runs/50143561365) completed with failure during final vmlinux link. The isolated stock M52 `muic_notifier.o` compiled successfully and was archived into the build. The failure is not a notifier compile error: final link reports three unresolved symbols referenced by the candidate's already-enabled Samsung SEC battery code:

- `muic_set_hiccup_mode`, referenced by `drivers/battery/common/sec_battery_thermal.c`.
- `get_afc_mode`, referenced by `drivers/battery/common/sec_battery.c`.
- `muic_afc_request_voltage`, referenced by `drivers/battery/common/sec_battery.c`.

The M52 stock provider audit locates these in two additional Samsung MUIC providers: `muic_set_hiccup_mode()` and `muic_afc_request_voltage()` are exported by `drivers/muic/common/muic-core.c` (stock blob SHA `226d874760b5fbf0d59e684066f66c4586e89f72`), while `get_afc_mode()` is exported by `drivers/muic/common/muic_param.c` (stock blob SHA `4d3cd357728063e4f81c44b71001d75a94435c2c`). The stock common MUIC Makefile includes both providers alongside the notifier. This confirms that the first isolated notifier object itself builds, but the full Samsung battery configuration also requires real MUIC core/AFC parameter providers to link.

Do not silence these unresolved references with weak stubs, dummy exports, or by changing battery charging behavior. The next safe step is to map every external dependency and Linux 6.6 API used by the exact stock `muic-core.c` and `muic_param.c`, then port the common provider layer behind disabled-by-default Kconfig options and compile/link it incrementally. Keep SM5714 MUIC hardware driver, AFC/QC operation, PDIC, Type-C manager and VBUS notification disabled until their provider chain and ABI are complete. No charging/accessory runtime behavior has been validated.

Run #31 URL: https://github.com/AmgadDean/NTR/actions/runs/50143561365. Its notifier object compile step passed; the full kernel link failed on the three unresolved symbols above, and artifact upload was skipped. No flashable artifact was produced.


### MUIC common header ABI drift found during provider-port preparation

Before copying the stock common providers, the M52 stock `include/linux/muic/common/muic.h` (blob SHA `daa9e0879fc2d5241df5e2510b6d534610b78989`) was compared with the candidate's M52-selected `include/linux/muic/common/muic_a52sxq_m52xq.h` (blob SHA `7dc01d8a3d04eddda8c0aff767e9cb61a6aa9c68`). They are not byte-identical and have substantive differences, not just comments/formatting. The stock header defines additional AFC request cause bits (including MST/MFC), additional probe-state flags, extra M52 accessory enum values (including wireless/low-voltage TA), a `driver_probe_flag` field, and AFC request-cause query declarations/inlines that are absent or different in the candidate header. The candidate has a different POGO enum placement/value form.

This is a hard compatibility gate for `muic-core.c`, `muic_param.c` and the SM5714 driver: their struct layout, enum values and AFC request semantics must be reconciled against the exact M52 stock ABI before source import. Do not overwrite the candidate public header wholesale or assume the matching filename means ABI identity. Next compare all struct/enum members and every call site, then make a minimal documented compatibility patch or adapt the provider sources to the candidate ABI; compile and inspect link symbols after each step. No MUIC core/parameter provider source has been copied into this branch yet.


### Isolated MUIC common-provider integration staged for compile/link test

Following the Run #31 failure and the header ABI comparison, the exact M52 stock common providers have been staged in the experimental NTR branch:

- `porting/linux-6.6/muic/muic-core.c` — stock blob SHA `226d874760b5fbf0d59e684066f66c4586e89f72`.
- `porting/linux-6.6/muic/muic_param.c` — stock blob SHA `4d3cd357728063e4f81c44b71001d75a94435c2c`.
- `porting/linux-6.6/muic/muic_a52sxq_m52xq.h` — exact stock M52 header blob SHA `daa9e0879fc2d5241df5e2510b6d534610b78989`.
- The previously staged stock `muic_notifier.c` remains unchanged in the porting inputs.

The branch-specific CI overlay now stages all three common provider sources into the pinned 6.6 candidate and uses the exact stock M52 header in that temporary build tree. The temporary Makefile links `muic-core.o`, `muic_notifier.o`, and `muic_param.o` as one `common_muic.o` composite under the isolated `MUIC_NOTIFIER` test option. Android switch and PDIC-only notifier paths remain disabled and are adapted only in the temporary staged source where the prior audit documented those absent interfaces. The build asserts all component objects and the composite, and records undefined-symbol reports for the individual providers.

This is the next compatibility experiment, not a claim of successful integration. The candidate's original M52 header differed from the stock header; the temporary overlay intentionally uses the stock M52 definition so all compiled objects in this test share the same M52 MUIC struct/enum ABI. If other candidate sources fail against this exact header, that incompatibility must be resolved explicitly rather than hiding it. The next CI run must be reviewed for compiler diagnostics and final link results. No SM5714 MUIC hardware driver, PDIC provider, Type-C manager, VBUS provider, AFC runtime, or charging behavior is enabled or validated by staging these common providers.


### Run #40: isolated MUIC common providers and M52 6.6 image compile successfully

Run #40 (https://github.com/AmgadDean/NTR/actions/runs/50163313127) completed successfully on the isolated `upgrade/linux-6.6-android16-m52xq` branch. The earlier Run #38 failure was a workflow assertion error: Kbuild emitted the three provider objects directly under `drivers/muic/common/`, but did not emit the expected `common_muic.o` composite at the path asserted by the script. No compiler or final vmlinux link failure occurred in Run #38. The workflow was corrected in commit `db2aacc3b47390693ab6496204152ae6c47e62e4` to build the three isolated providers directly into the candidate kernel and assert the actual component objects.

Run #40 then passed the full compile step, generated the Linux 6.6.144 arm64 kernel Image and M52 device-tree blob, and uploaded artifact `m52xq-linux-6.6-compile-only` (artifact ID `17168629034`, SHA-256 `059038e63acc737398fd1eb54587761ded2a1b7c1f0d5ea5f57c40f0dff55b00`). The final config retains `CONFIG_SEC_M52XQ_PROJECT=y` and `CONFIG_MACH_M52XQ_EUR_OPEN=y`; the workflow rejects always-permissive SELinux. The MUIC core, notifier and parameter objects all compiled. The notifier undefined-symbol report contains notifier-chain/kernel/sec-class references and no PDIC/Type-C/VBUS notifier provider references; the core still has dependencies on the notifier and AFC/parameter helpers, which are included in this isolated built-in test.

The readiness report still marks SM5714 MUIC unresolved: the candidate tree has no `MUIC_SM5714` driver/Kconfig implementation. This test only compiles the common MUIC providers against a temporary stock-M52 header overlay; it does not integrate those providers into the candidate source repository, validate the SM5714 MUIC register/IRQ path, enable PDIC/Type-C/VBUS event providers, or prove cable detection/AFC/charging behavior. The artifact is compile-only and is not a flashable kernel package. Preserve enforcing SELinux and do not flash it.

**Next gate:** finish the exact SM5714 MUIC dependency/ABI audit against the stock M52 implementation and the candidate's 6.6 MUIC, PDIC, Type-C, VBUS, battery and MFD APIs. Only after that review should the hardware driver be staged as another disabled-by-default compile experiment. Keep the known-good 5.4 branches unchanged.


### SM5714 MUIC hardware-driver dependency audit: source found, runtime integration blocked

The stock SM7325/M52 implementation was re-opened from `JingMatrix/samsung_sm7325` and its three source files plus Kconfig/Makefile were inspected. This confirms that the missing hardware layer is not a single self-contained I2C driver:

- `sm5714-muic.c` is the primary MUIC detector/switch driver. It depends on the common MUIC ABI and notifier, SM5714 MFD register/core APIs, the MUIC platform-data/header contract, optional Samsung battery charging helpers, optional PDIC and VBUS notifier APIs, and Samsung parameter/factory interfaces. It also includes the Android `linux/switch.h` interface and legacy Samsung sysfs/platform behavior.
- `sm5714-muic-afc.c` implements AFC/QC voltage negotiation and depends on the primary driver's shared data and register helpers, Samsung charger power-supply properties, common MUIC notifier, and SM5714 register definitions. This is charging-control code, not safe to enable based on compilation alone.
- `sm5714-muic-pdic.c` adds Samsung PDIC or Type-C manager notifier integration, battery notifier / SEC PD interfaces, water detection and role/cable event handling. The candidate currently lacks the complete provider chain previously identified.
- Stock Kconfig only gates `MUIC_SM5714` on `USE_MUIC`; that dependency is too weak for this candidate until the missing interfaces and feature guards are reconciled. Stock Makefile builds the main and AFC objects together and conditionally adds the PDIC companion when `MUIC_SUPPORT_PDIC` is enabled.

The compile-only common-provider success does not close these hardware dependencies. In particular, do not enable `MUIC_SM5714`, `MUIC_SUPPORT_PDIC`, AFC/QC operation, or charger behavior in the M52 config. The candidate's missing Android switch interface, missing provider implementations and unverified differences in the M52 MUIC public ABI remain blockers. Before staging even a disabled-by-default hardware-driver compile target, compare the full stock `sm5714-muic.h` and register headers against the candidate, enumerate all external symbols in the three source files, map each to a real candidate provider, and identify 6.6 API changes. Any first compile test must use an isolated overlay and must not enable the driver in the device configuration.

This is an audit result only; no SM5714 MUIC hardware source has been added to the candidate or NTR kernel tree, and no device behavior is validated.


### SM5714 MUIC header comparison: register/MFD ABI matches, common MUIC ABI remains a blocker

The stock M52 implementation at `JingMatrix/samsung_sm7325` was compared with candidate `Project-Kernel-Panic/android_kernel_samsung_sm7325-6.6` at pinned candidate commit `b678a42d44e2d575b7fab550ba3d8bd04092c61f`. The stock tree was inspected at commit `0538cd9fa9ac90e9fa2582849c2df90640f2e3eb`.

Exact blob comparisons:

- `include/linux/muic/sm/sm5714/sm5714-muic.h`: identical stock and candidate blob SHA `5abbf65b3e4cf463adfeeb52b13a0d105ba37e74`. The chip-specific register definitions, MUIC data structure and function declarations therefore match byte-for-byte at these revisions.
- `include/linux/mfd/sm/sm5714/sm5714.h`: identical blob SHA `0232ed07614f086a5c39034f95ae63cc2f854d88`.
- `include/linux/mfd/sm/sm5714/sm5714-private.h`: identical blob SHA `0a4ea4a77579789054b22d1fae3a0ac4bb12c101`.

This is useful positive evidence: no SM5714 chip-register/MFD header port is required at this stage. It does not prove that the candidate MFD implementation, IRQ wiring, regmap behavior or runtime power/charger behavior matches stock.

The common MUIC ABI is still a material blocker. The stock `include/linux/muic/common/muic.h` (700 lines, blob SHA `daa9e0879fc2d5241df5e2510b6d534610b78989`) is not the file selected directly by the candidate's umbrella header. Candidate `include/linux/muic/common/muic.h` dispatches to model-specific headers; for M52 it selects `muic_a52sxq_m52xq.h` (682 lines, blob SHA `7dc01d8a3d04eddda8c0aff767e9cb61a6aa9c68`). Comparing the stock common header with this selected candidate M52 header reveals substantive ABI differences:

- Stock declares AFC request-cause bits `AFC_REQUEST_MST` and `AFC_REQUEST_MFC`, and related request-cause APIs/inlines absent from the candidate M52 header.
- Stock declares `enum driver_probe_flag` and a `driver_probe_flag` member absent from the candidate M52 header.
- Stock includes M52 accessory enum values for `ATTACHED_DEV_WIRELESS_TA_MUIC` and `ATTACHED_DEV_LO_TA_MUIC`; the candidate has a different POGO enum form/placement and does not match the stock declarations.
- These are public header/struct/enum differences. Do not copy the stock SM5714 driver and assume the identical chip header makes it ABI-safe; its includes pull in the selected M52 common MUIC definitions and the common providers already staged for the isolated compile test.

The stock SM5714 MUIC driver Kconfig/Makefile and chip-specific header are present in the stock tree, but the candidate still has no corresponding `drivers/muic/sm/sm5714/` implementation/Kconfig/Makefile. The candidate's SM5714 MFD public headers are identical, while the candidate source/provider implementation and the common MUIC ABI still need an explicit symbol/API audit.

Decision for this iteration: do not copy or enable `sm5714-muic.c`, `sm5714-muic-afc.c`, or `sm5714-muic-pdic.c` yet. Next, inspect the candidate SM5714 MFD implementation and enumerate the three stock MUIC source files' referenced symbols against actual candidate providers; then reconcile the common M52 MUIC enum/struct/API differences without silently changing the working compile-only overlay. Any driver compile must remain a separate disabled-by-default test, with AFC/QC, PDIC/Type-C/VBUS and charging behavior disabled. No hardware source was added and no runtime behavior was tested.


### Candidate MFD/provider inventory after header comparison

The candidate does contain an SM5714 MFD implementation, not just its headers:

- `drivers/mfd/sm/sm5714/sm5714_core.c` (blob SHA `d8d0b5f321f4e0cb362125d844ac7f3e11459d6d`) and `sm5714-irq.c` (blob SHA `c05faff7650b3de27574bc3bca59a43975b533c8`) are built through the candidate MFD Makefile.
- The MFD core conditionally creates the `sm5714-muic` child only when `CONFIG_MUIC_SM5714` is enabled; charger and fuel-gauge child cells are separately gated by their own config symbols.
- The core exports the expected low-level SM5714 register APIs, including `sm5714_read_reg`, `sm5714_bulk_read`, `sm5714_read_word`, `sm5714_write_reg`, `sm5714_bulk_write`, and `sm5714_write_word`. The matching public and private MFD headers are byte-identical to stock as recorded above.

However, the candidate tree has no `drivers/muic/common/` directory and no `drivers/muic/sm/sm5714/` directory at the pinned commit. The common provider objects used by Run #40 were temporary CI overlay sources, not candidate-tree integration. Several public headers exist without the matching provider implementation: for example, the candidate has `include/linux/usb/typec/common/pdic_notifier.h`, but no Samsung PDIC notifier provider source was found in the candidate tree; the stock MUIC driver also includes `linux/switch.h` and `linux/vbus_notifier.h`, neither of which exists at those paths in the candidate. The stock MUIC main source also references Samsung parameter, USB notification, battery/charging and factory helpers, so those interfaces need individual provider/configuration mapping rather than being treated as satisfied by header presence.

The three stock source files were scanned for their external MUIC/SM5714/PDIC/manager/VBUS/battery helper calls. The main driver reaches into common notifier/parameter APIs, charger and SEC battery helpers, factory parameter access, USB/OTG notification, VBUS notifier registration, and optional PDIC hooks. The AFC companion directly performs AFC/QC negotiation and calls charger power-supply properties and shared MUIC helpers. The PDIC companion requires either Samsung PDIC notifier registration or Type-C manager notifier registration plus Samsung battery notifier/SEC PD interfaces. This confirms that compiling only the primary I2C source would not be a meaningful port validation.

Current decision remains unchanged: keep SM5714 MUIC disabled and do not stage the driver yet. The next safe experiment should first build a dependency matrix from actual candidate source providers and Kconfig symbols, then select the smallest non-charging, non-PDIC source subset for a compile-only check. Do not stub notifier/charging providers merely to force a green build; unresolved runtime providers must remain explicit. No driver source was added, no device configuration was changed, and no hardware operation was tested.


### Samsung battery, notifier, USB-notify and factory-provider mapping

A source-tree inventory was performed against the pinned candidate Linux 6.6 commit. This separates APIs that have a real candidate implementation from headers that merely declare interfaces.

**Available candidate providers / APIs**

- SEC battery implementation exists under `drivers/battery/common/`, including `sec_battery.c` (blob SHA `517338cb8e05276dfd736ab1921a12a5ebfd5ded`) and `sec_battery_thermal.c` (blob SHA `a2d03b792628c79c35eec6c0e88a89df900f4463`). The M52-specific battery header is present and selected by the M52 project configuration.
- The candidate M52 battery common header `include/linux/battery/sec_battery_common_a52sxq_m52xq.h` (blob SHA `246c36a780e200258ac3cc4fe164b365a3637018`) defines `psy_do_property` as a power-supply helper macro. It is not a missing standalone function provider; its behavior still depends on the registered power-supply devices/properties.
- `drivers/samsung/sec_class.c` (blob SHA `8987a4597a75634933906fb8effa9228c65e54c1`) implements and exports `___sec_device_create` and `sec_device_destroy`. This is a real provider for the SEC class API used by the MUIC common sources.
- Candidate SM5714 MFD core/IRQ providers are present, as described in the preceding section, and expose the low-level register access needed by the MUIC layer.

**Headers without a matching provider found in this candidate tree**

- `include/linux/samsung/sec_param.h` declares `sec_set_param`, but no Samsung SEC parameter implementation source was found in the candidate tree inventory. The stock MUIC main driver uses this for factory/parameter persistence. Do not enable that code path until the provider is found or the call is correctly guarded by a verified feature configuration.
- `include/linux/usb_notify.h` declares `get_otg_notify` when its feature is enabled and supplies a NULL inline fallback when disabled. The corresponding Samsung USB notification provider source was not found in the candidate tree. Keep USB notification-dependent paths disabled for an initial compile test.
- `include/linux/battery/battery_notifier.h` declares the battery/PDIC notifier registration API, but no corresponding notifier provider source was found. The stock PDIC companion cannot be enabled based on this header alone.
- `include/linux/usb/typec/common/pdic_notifier.h` and `include/linux/usb/typec/manager/usb_typec_manager_notifier.h` expose declarations/types, but no matching Samsung PDIC or Type-C manager notifier provider implementation was found in the candidate tree. The manager header itself includes the absent `linux/vbus_notifier.h` when VBUS notifier support is selected.
- The stock MUIC driver includes `linux/switch.h`, which is absent from the candidate at that path. This is not an ordinary unused include: stock MUIC sysfs/switch behavior must be understood or safely isolated before integrating the primary driver.
- No `drivers/muic/common/` implementation exists in the pinned candidate source tree. The common MUIC providers used in the earlier successful compile-only run were copied into a temporary CI overlay from stock; they are not candidate-native providers.

**Battery coupling**

The candidate SEC battery implementation includes MUIC-dependent thermal logic under `CONFIG_MUIC_NOTIFIER`, including an external declaration for `muic_set_hiccup_mode()`. This symbol was provided by the stock `muic-core.c` in the prior temporary overlay, which is why the common-provider compile experiment could link. This proves a compile dependency only. It does not establish that the candidate's battery charging policy, SM5714 charger power-supply properties, AFC negotiation, or hiccup behavior is correct on M52 hardware.

**Safe next test boundary**

A minimal primary-MUIC compile experiment may be possible only after the stock common M52 MUIC ABI is reconciled and the absent feature providers are explicitly excluded through verified Kconfig guards. Keep factory parameter persistence, Android switch integration, USB/OTG notification, PDIC/manager/VBUS notifier, AFC/QC negotiation and charging-control paths disabled. Do not add dummy provider stubs that return success or pretend to implement hardware events. If a source cannot compile without one of those providers, record it as a blocker rather than disguising it.

No candidate driver source, Kconfig, Makefile, or M52 device configuration was changed in this iteration. This remains a source audit; no new build or hardware validation was performed.


### SM5714 MUIC compile-boundary review (2026-12-18)

The stock driver build rules were checked directly. Stock Kconfig exposes `MUIC_SM5714` with only `depends on USE_MUIC`; this dependency is insufficient for the candidate because the driver also relies on Samsung-specific switch, parameter, battery, notifier and USB interfaces. Stock Makefile always links the primary I2C detector and AFC companion together into `muic_sm5714.o`; the PDIC companion is conditionally added under `MUIC_SUPPORT_PDIC`. Therefore there is no stock Kconfig switch that cleanly selects a harmless detector-only build while excluding AFC.

The primary source includes `<linux/switch.h>` unconditionally. It also includes `<linux/usb/typec/common/pdic_param.h>` unconditionally, although that header supplies inline fallbacks when `CONFIG_PDIC_NOTIFIER` is disabled. The Samsung SEC parameter header is included when `MUIC_SM5714` is built-in on the QCOM path; the candidate has the declaration header but no matching provider implementation found in the prior inventory. The optional PDIC, VBUS, battery and factory sections are guarded by their respective config symbols, but the unconditional switch include remains a hard integration gap. Removing the include in a temporary CI copy would not implement the Android switch ABI or validate the sysfs behavior.

The AFC companion is not merely a passive helper: its exported functions request or disable AFC/QC voltage changes and interact with the SM5714 registers and charger power-supply properties. A compile-only build of this file must never be interpreted as safe charger support. Stock Makefile's unconditional pairing means an isolated compile experiment would need a clearly labelled temporary test Makefile that builds only the primary object, and only after its remaining compile-time dependencies are resolved. It must not be wired into the M52 device configuration or exposed as a working MUIC driver.

The PDIC companion is a separate and currently blocked path. It includes Samsung PDIC or Type-C manager notifier interfaces and battery notifier/SEC PD interfaces. Candidate header presence is not provider availability; the provider-source gaps recorded above remain. Keep `MUIC_SUPPORT_PDIC`, PDIC notifier, Type-C manager notifier and VBUS notifier paths disabled.

**Decision:** do not add the stock SM5714 MUIC sources or a `MUIC_SM5714` Kconfig entry to the candidate tree yet. The safe next implementation step is to prepare a temporary, disabled-by-default compile harness for the primary detector source only, first auditing every unconditional include and external symbol and proving that no AFC/QC, PDIC, factory persistence or charger-control path is compiled. If the primary source cannot be built without deleting meaningful interfaces or adding fake providers, stop and record the blocker rather than manufacturing a green result. No driver source, device config, charging behavior or runtime integration was changed in this review.


### Stock Android switch class and SEC parameter provider audit (2026-12-18)

Inspected exact M52 stock sources and the pinned Linux 6.6 candidate tree.

**Android switch class**
- Stock M52 has `include/linux/switch.h` and `drivers/switch/switch_class.c`; the legacy API exposes `switch_dev_register()`, `switch_dev_unregister()`, `switch_get_state()` and `switch_set_state()`.
- The candidate has neither the header nor the switch-class provider source at those paths.
- This is a real interface gap, not a missing include that can safely be deleted. The SM5714 MUIC source uses the legacy switch interface for Android-facing accessory state/sysfs behavior. A local stub would allow compilation while silently removing that behavior, so it is not acceptable.
- Porting the old switch class requires a deliberate Linux 6.6 API/lifetime/sysfs review and a decision whether the Android userspace ABI is still required by the target One UI userspace. No switch implementation was copied or enabled.

**Samsung SEC parameter provider**
- Stock M52 has `drivers/samsung/sec_param.c` and the `include/linux/sec_param.h` forwarding header plus `include/linux/samsung/sec_param.h` data/API declarations.
- The candidate contains the SEC parameter headers, but the pinned candidate tree does not contain `drivers/samsung/sec_param.c`; its `drivers/samsung/Makefile` only builds `sec_class.o`. Thus header presence does not establish that the required `sec_set_param()` / related storage operations have a provider.
- The stock provider accesses Samsung's dedicated `param` partition and contains older kernel file/address-limit handling. It must not be copied blindly into 6.6 or exercised without validating the M52 partition layout, write semantics, and modern kernel API conversion. The MUIC's AFC-disable persistence path must remain disabled until this is resolved.
- The stock M52 parameter structure is persistent on-disk ABI. Do not change its field order, conditional layout, offsets, or write behavior as part of this port.

**Decision / next dependency order**
1. Treat Android switch class as a required userspace-ABI decision; either port and test the complete class or leave SM5714 MUIC blocked.
2. Treat SEC parameter storage as a separate high-risk persistence port; audit the exact M52 stock partition layout and all callers before implementation.
3. Keep AFC/QC, factory-mode writes, PDIC, VBUS notifications and MUIC hardware detection disabled until each provider is implemented and validated.
4. No stock provider source was added to the candidate or NTR porting overlay in this step. No kernel configuration or runtime behavior changed.


### Deeper M52 switch and SEC parameter source review (2026-12-18)

This pass inspected the exact stock implementations rather than relying only on their headers.

**SEC parameter storage findings**
- Stock implementation: `AmgadDean/m52-ost`, branch `sep-15/stock`, `drivers/samsung/sec_param.c`; persistent structure/API: `include/linux/samsung/sec_param.h`.
- The stock provider opens the fixed path `/dev/block/bootdevice/by-name/param`. It computes the main structure offset as `SEC_PARAM_FILE_SIZE - 0x100000`, where `SEC_PARAM_FILE_SIZE` is `CONFIG_SEC_PARAM_SIZE`. The header comments that the configured partition size varies by platform; this source inspection does **not** establish the actual M52 partition size, block-device mapping, or that the candidate 6.6 boot environment will expose the same by-name path.
- Stock parses a `sec_param_file_size=` command-line argument into `param_file_size`, but the inspected implementation does not use that variable to select or validate the offset. Do not treat the presence of this argument as proof of a correct partition size.
- The worker uses legacy `set_fs(KERNEL_DS)` and `vfs_read/vfs_write` with a kernel buffer cast to `__user`. Linux 6.6 has no compatible `set_fs` model; the provider needs a deliberate modern kernel read/write design, not a mechanical API rename.
- More seriously, the stock worker does not check the return value of `vfs_read()` or `vfs_write()`; after either call it marks the operation successful. A 6.6 port must check negative errors and short I/O, validate bounds and preserve the existing on-disk format. Blindly preserving this success reporting could make callers believe persistent settings were saved when they were not.
- The provider serializes operations with a mutex and work/completion pair, reloads the whole `struct sec_param_data` before field updates, and writes the structure back at the fixed offset. The structure contains config-conditional fields and reserved padding. Its exact size/layout therefore depends on the matching stock configuration. Keep field order, conditional layout, offsets, and reserved bytes unchanged; compare generated sizes/offsets against the stock M52 build before any write-capable port.
- The source has extra separately addressed SEC QUEST regions. These are also offset-sensitive and must not be enabled unless their partition boundaries and exact structures are independently confirmed.
- No reliable M52 fstab/partition-table evidence was established in this pass, and no runtime read-only probe of the device's actual `param` partition was performed. The exact partition size, by-name symlink creation, access permissions, and vendor_boot/init mount timing remain open questions.
- **Decision:** do not import or enable `CONFIG_SEC_PARAM` in the 6.6 port. Keep AFC-disable persistence, factory writes, and all other SEC parameter consumers disabled until the partition mapping and ABI are proven and a checked, read-only-first Linux 6.6 implementation is reviewed.

**Android switch class source findings**
- Stock `drivers/switch/switch_class.c` creates a `switch` class and per-device `name`/`state` attributes, and emits `KOBJ_CHANGE` uevents with `SWITCH_NAME` and `SWITCH_STATE` when the state changes. This confirms that it is an observable userspace ABI, not merely a C helper library.
- The stock implementation uses the pre-6.6 `class_create(THIS_MODULE, "switch")` form. A Linux 6.6 port must use the current class API and review error handling and device lifetime. The stock unregister path also calls `dev_set_drvdata()` after `device_destroy()`; do not copy that ordering without reviewing the device lifetime and correcting teardown safely.
- A faithful port must preserve expected sysfs names, state formatting, uevent environment variables, and update semantics if the M52 One UI userspace consumes them. Simply deleting the MUIC include or substituting a no-op switch provider would compile away functionality.
- **Decision:** no switch source was copied. Before porting, inventory stock MUIC and other drivers' registered switch names/states and find matching userspace consumers in the target M52 firmware. Then port the complete class with Linux 6.6 lifetime/API fixes and test sysfs plus uevents.

**Next safe work unit**
1. Identify the M52 stock `param` partition size and exact partition map from the matching firmware/device configuration (not a generic SM7325 layout).
2. Compare the stock M52 `CONFIG_SEC_PARAM_SIZE`, config-dependent structure size/offsets, and all `sec_get_param()` / `sec_set_param()` call sites against the target configuration.
3. Inventory switch device names/states and firmware userspace consumers before deciding the Android switch ABI is mandatory.
4. Keep the SEC parameter provider, switch class, SM5714 MUIC, AFC/QC and factory persistence out of the candidate build until those checks pass.

No source code, Kconfig, Makefile, or device configuration was changed. This is documentation-only progress; no new build was run and no flashable or bootable artifact was produced.


### M52 stock configuration cross-check (2026-12-18)

The stock M52 EUR-open and SWA-INS defconfigs were located under `arch/arm64/configs/vendor/` and checked against the SEC parameter Kconfig:

- Both stock M52 defconfigs set `CONFIG_SEC_PARAM=y` and `CONFIG_SEC_PARAM_SIZE=0xA00000` (10 MiB).
- Both set `CONFIG_SWITCH=y`. This is strong evidence that the legacy Android switch class is part of the stock M52 kernel configuration, although matching userspace consumption still needs confirmation.
- With the stock header's formula, the main SEC parameter structure begins at `0xA00000 - 0x100000 = 0x900000` (9 MiB) into the named parameter block. This is a derived stock-config offset, **not** proof that a candidate 6.6 device exposes the same block or path.
- The candidate 6.6 `arch/arm64/configs/vendor/m52xq.config` contains no `CONFIG_SEC_PARAM`, `CONFIG_SEC_PARAM_SIZE`, or `CONFIG_SWITCH` setting. Its earlier successful compile therefore did not include either provider.
- The stock `SEC_PARAM_SIZE` Kconfig default is also 10 MiB, but retain the explicit M52 defconfig value as the reference. Do not infer partition geometry from the Kconfig value alone; still verify the exact M52 firmware partition map and `/dev/block/bootdevice/by-name/param` symlink before any I/O.

**Updated port decision:** SEC parameter storage is a real stock M52 feature with a known configured 10 MiB parameter block and a 9 MiB structure offset, but remains unported and unsafe to enable until the actual partition mapping and ABI checks are complete. The Android switch class is explicitly enabled in stock M52 defconfigs and should be treated as a required compatibility feature unless target One UI userspace testing proves otherwise. No config was enabled in the Linux 6.6 branch.


### Partition-map and AFC persistence caller check (2026-12-18)

The stock M52 device-tree and direct MUIC caller were checked for evidence that would justify enabling SEC parameter writes:

- The M52 EUR-open revision 5 DTS contains a `sec_debug_partition` node, but no declaration of the Samsung `param` block and no evidence establishing the block's physical start/size or the runtime `/dev/block/bootdevice/by-name/param` symlink. The debug partition is a separate facility and must not be mistaken for the SEC parameter partition.
- The stock M52 defconfig explicitly sets the SEC parameter size to 10 MiB, and the provider calculates the main structure offset as 9 MiB. This confirms the software's expected layout, not the actual partition geometry or block mapping.
- The stock SM5714 MUIC caller `sm5714_muic_set_afc_disable()` writes `param_index_afc_disable` through `sec_set_param()` only when `CONFIG_SEC_PARAM` is enabled. It also sends the value to the Samsung battery power-supply property `POWER_SUPPLY_EXT_PROP_HV_DISABLE`. A missing or fake SEC parameter provider is therefore not a safe substitute: the in-memory AFC flag and battery HV-disable state could change while persistence silently fails.
- The stock provider's command-line `sec_param_file_size=` parser stores a value but the inspected implementation still computes its offset from the compile-time `CONFIG_SEC_PARAM_SIZE`. The parsed runtime value is not used to validate the file, offset, or I/O range.
- The kernel source repository does not include the matching Android fstab/init configuration or a complete M52 UFS GPT/partition map. Without those matching firmware/device artifacts, the path and geometry cannot be independently verified from this source tree.

**Decision:** keep `CONFIG_SEC_PARAM` disabled and do not port or call the provider. Before a write-capable implementation, obtain the matching M52 firmware's partition map and fstab/ueventd configuration, confirm the actual `param` partition size and symlink, and compare the persistent structure size/field offsets under the exact M52 build configuration. A read-only diagnostic should precede any write test; no AFC-disable or factory parameter writes should be used as the first validation.

No driver, Kconfig, Makefile, device-tree, or kernel config was changed. This pass is source-level only; no partition was read or written and no build was run.

### Android switch class caller audit (2026-12-18)

The stock Android switch provider and first-stage MUIC consumers were rechecked before any Linux 6.6 port:

- Stock `drivers/switch/switch_class.c` implements a global `switch` class, registers one device per `switch_dev`, exposes read-only `name` and `state` attributes, and sends `KOBJ_CHANGE` uevents carrying `SWITCH_NAME=<name>` and `SWITCH_STATE=<state>`. The stock `switch_dev` structure includes optional name/state formatting callbacks; preserve these semantics rather than implementing only a minimal state integer.
- Stock M52 `drivers/switch/Makefile` builds `switch_class.o` under `CONFIG_SWITCH`; stock M52 defconfigs set `CONFIG_SWITCH=y` (recorded above). This is strong evidence that the ABI belongs in the target compatibility set.
- The stock class has lifecycle defects that must not be copied: registration can leave a device behind on attribute setup failure; unregister destroys the device and then calls `dev_set_drvdata()` through the destroyed device pointer; teardown and concurrent state updates are not explicitly serialized. A 6.6 port needs correct unwind paths, device reference/lifetime handling, and synchronization around state and uevent generation.
- The legacy `class_create(THIS_MODULE, "switch")` call must be converted to the Linux 6.6 `class_create("switch")` API. Keep externally visible class/device/attribute names and uevent variable spelling stable.
- The stock SM5714 MUIC main source includes `linux/switch.h`, but targeted inspection found no direct `switch_dev_register()`, `switch_set_state()`, or `switch_get_state()` calls in that file; it invokes a platform `init_switch_dev_cb` callback during setup. The callback provider and all `struct switch_dev` registration sites still need a complete source-level inventory before wiring the class into 6.6.
- GitHub indexed code search did not return usable caller results for the stock repository, so the absence of additional callers is not established. Do not infer that the class can be omitted based on the single MUIC file inspection.
- Candidate Linux 6.6 still lacks both `include/linux/switch.h` and the Android switch class provider. Do not strip the include as a permanent fix, create a no-op shim, or enable `CONFIG_SWITCH` until implementation and callback ownership are resolved.

**Decision:** retain Android switch class as a required compatibility target based on stock M52 defconfigs, but defer source integration until the complete set of registration/callback owners and target userspace expectations for switch device names/states are identified. No switch source or config was changed in this pass. No build was run and no flashable or bootable artifact was produced.
### Stock M52 switch registration and callback ownership (2026-12-18)

A direct source scan of the stock M52 common MUIC files resolved the previously unknown `init_switch_dev_cb` owner and identified the actual Android switch devices:

- `drivers/muic/common/muic-core.c` owns `muic_init_switch_dev_cb()` and `muic_cleanup_switch_dev_cb()`. The callback registers two Android switch-class devices when `CONFIG_ANDROID_SWITCH` or `CONFIG_SWITCH` is enabled: `dock` (used by DockObserver) and `uart3` (used for UART/JIG state).
- `muic_send_dock_intent()` updates `dock`; the UART/JIG notifier path updates `uart3`. The callback unregisters both during cleanup, checking each device pointer before unregistering.
- `drivers/muic/common/muic_notifier.c` has a third switch-class device, `attached_muic_cable`, but both its declaration/update path and registration are guarded by `CONFIG_SEC_FACTORY` plus switch support. Treat this as a factory-only ABI; do not enable it in a normal user build without matching factory requirements.
- The same notifier file separately creates `switch_device` using `sec_device_create(NULL, "switch")`. This is a Samsung SEC-class device, not a `switch_dev` registered in the Android switch class. `drivers/muic/common/muic_sysfs.c` attaches the MUIC attribute group to that device. These two interfaces must not be conflated.
- `sm5714-muic.c` calls the platform `init_switch_dev_cb` during its setup, confirming that the `dock` and `uart3` registrations are provided by the common MUIC core rather than the chip-specific SM5714 driver.
- The source inventory therefore establishes the common MUIC core as the active owner for `dock` and `uart3`, with the factory-only notifier path as a conditional owner for `attached_muic_cable`. The stock switch class remains required for normal M52 dock/UART compatibility.

**Linux 6.6 port boundary:** port the Android switch class provider/header and common MUIC core callback together, retaining the `dock` and `uart3` names, state values, sysfs formatting and uevent variables. Keep `attached_muic_cable` behind the existing factory condition. Keep the separate SEC `switch` device and its MUIC sysfs group on the SEC-class provider; do not replace it with the Android switch class.

**Still unresolved:** matching One UI framework consumers and the full mapping of MUIC dock/UART state values to userspace behavior have not been runtime-verified. The stock class implementation also needs the lifecycle/error-path fixes described above. No source or config was changed in this pass; no build or device test was run.

### Candidate Linux 6.6 SEC-class and MUIC-core boundary (2026-12-18)

A direct inspection of candidate commit `b678a42d44e2d575b7fab550ba3d8bd04092c61f` clarifies which pieces can be reused and which are absent:

- Candidate `drivers/samsung/sec_class.c` already provides the Samsung SEC class. It uses the Linux 6.6-compatible `class_create("sec")` API (guarded for kernels >= 6.4), and exports `___sec_device_create()`, `sec_dev_get_by_name()`, and `sec_device_destroy()`. Candidate `include/linux/sec_class.h` forwards to `include/linux/samsung/sec_class.h`; the latter provides the expected `sec_device_create(drvdata, fmt)` macro when `CONFIG_DRV_SAMSUNG` is enabled.
- This SEC-class provider is distinct from the Android switch class. It can continue to own the stock MUIC `muic` and `switch` SEC-class devices and their sysfs groups; do not duplicate or replace it with Android switch-class code.
- Candidate tree inventory confirms that `include/linux/muic/common/` headers and `include/linux/muic/sm/sm5714/sm5714-muic.h` exist, including the M52-selected `muic_a52sxq_m52xq.h`, but there is no `drivers/muic/common/muic-core.c`, no `drivers/muic/common/Makefile` or Kconfig, and no Android `include/linux/switch.h`, `drivers/switch/switch_class.c`, or `drivers/switch/` provider directory in the candidate tree.
- Candidate M52 MUIC headers still declare the common platform-data callbacks, including `init_switch_dev_cb` and `cleanup_switch_dev_cb`, and the chip header carries the SM5714 device interface. Those declarations do not supply the callback implementation or the common MUIC provider. A successful compile of the earlier notifier/core/param overlay therefore must not be read as proof that the candidate tree has a complete MUIC stack.
- The stock common MUIC core owns the callback that registers Android switch devices `dock` and `uart3`; the SM5714 driver calls through the callback. The port therefore needs the Android switch provider/header and a Linux 6.6-compatible common MUIC core together, not a header-only shim or a no-op callback.
- The stock switch class exposes the `switch` class, per-device `name` and `state` attributes, and `SWITCH_NAME` / `SWITCH_STATE` change uevents. Any port must retain those externally visible names and values while fixing error unwinding, device lifetime, and state-update synchronization. Convert `class_create(THIS_MODULE, "switch")` to the Linux 6.6 API.
- The stock MUIC core references Samsung SEC class for its separate `muic` device and Android switch class for `dock` / `uart3`. Preserve this split. Factory-only `attached_muic_cable` remains gated by its existing factory condition.

**Decision:** the candidate SEC-class provider is suitable as the basis for the MUIC SEC-device path; no replacement SEC-class port is needed. The missing Android switch provider and common MUIC core remain explicit integration blockers. Next implementation boundary is a controlled port of the switch provider/header and stock M52 common MUIC core, with compatibility fixes and dependency review before enabling SM5714 MUIC. Do not enable AFC, PDIC, Type-C, VBUS, or SEC-param write paths as part of this step.

No source, Kconfig, Makefile, device-tree, or kernel config was changed in this pass. This is source-tree inspection only; no build or device test was run.


### Android switch-class first-stage Linux 6.6 port (2026-12-18)

A tracked first-stage port has now been added under `porting/linux-6.6/switch/`:

- `switch.h` defines the Android switch device interface and retains the legacy device fields and optional name/state formatting callbacks. It adds a per-device mutex for state synchronization.
- `switch_class.c` creates the `switch` class with the Linux 6.6 `class_create("switch")` API; provides `name` and `state` read-only attributes; emits `KOBJ_CHANGE` with `SWITCH_NAME` and `SWITCH_STATE`; and exports register, unregister, get-state and set-state functions.
- Registration failure paths remove any successfully-created sysfs attribute and destroy the device. Unregister removes attributes and destroys the device before clearing the stored pointer; it no longer dereferences the destroyed device.
- Kconfig and Makefile fragments add a dedicated `CONFIG_SWITCH` built-in provider.
- The isolated CI overlay now stages this provider/header into the pinned Linux 6.6 candidate, enables `CONFIG_SWITCH=y`, and no longer strips the stock M52 common MUIC core's `linux/switch.h` include. The compile step asserts `drivers/switch/switch_class.o` in addition to the existing MUIC objects.

**Validation status:** workflow run #54 was queued after commit `7a2e5c8b496bd9efea8c883bfe6970933770aeeb` (run ID `50217957009`). Until that run completes, this is an unvalidated source port. Even if it compiles, it proves only the class provider and common MUIC core compile against the staged Linux 6.6 candidate; it does not validate Android userspace uevents/sysfs, dock/UART accessory behavior, or SM5714 MUIC hardware. The candidate repository itself has not been modified; these files are tracked in NTR and overlaid in CI.

**Known follow-up review before runtime use:** verify all external switch-class callers and exact userspace state expectations; review callback/unregister concurrency and the case where registering `uart3` fails after `dock` registration; then integrate the common MUIC core only after its wider dependency set is mapped. Do not enable factory-only switch devices, AFC, PDIC, Type-C, VBUS, or SEC-param write paths in this step.

### Android switch and common MUIC provider compile validation (2026-12-18)

The corrected provider and the current isolated MUIC overlay have now passed the Linux 6.6 compile-only workflow.

- Validation workflow run: [50223471328](https://github.com/AmgadDean/NTR/actions/runs/50223471328), conclusion: success.
- Candidate source remains pinned to `Project-Kernel-Panic/android_kernel_samsung_sm7325-6.6` commit `b678a42d44e2d575b7fab550ba3d8bd04092c61f`.
- The workflow generated `arch/arm64/boot/Image` and `qcom/sm7325-samsung-m52xq.dtb`.
- Explicitly compiled and checked the Android switch provider, common MUIC core, MUIC notifier and parameter provider, and the previously enumerated M52 panel, STM/Synaptics touch, SM5714 MFD/charger/fuel-gauge, SEC battery and fingerprint objects.
- The switch provider's prior Clang failure was caused by over-escaped newline/NUL character literals. These were corrected in commit `7e09137b7c521c7557b9273b4743b6d12ef8eaf8`; the successful workflow includes that correction.
- This remains an overlay-based compile check. It does not mean the candidate upstream repository or the NTR kernel source branch contains a fully integrated Linux 6.6 source tree, and it does not validate runtime behavior or a boot image.

**MUIC lifecycle review:** the common-core overlay now unwinds partial registration: if the second switch device fails, the first is unregistered; if cable-data notifier registration fails, the dock notifier is unregistered; error paths destroy the SEC MUIC device when created and unregister any switch devices that were successfully registered. Normal cleanup unregisters both notifier blocks before destroying the SEC device and switch devices. The compile job validates syntax/object generation only; failure injection and runtime notifier teardown ordering remain untested.

**Next blockers:** obtain and audit the exact M52 Novatek touchscreen controller source rather than enabling the unrelated candidate Novatek driver; then complete the SM5714 MUIC driver dependency/ABI audit. Do not enable AFC/PDIC/Type-C/VBUS notifier paths, SEC-param writes, or generate a flashable artifact until those integrations and boot-layout requirements are verified.


### Exact M52 Novatek NT36xxx comparison (2026-12-18)

Compared the stock M52 driver from `AmgadDean/m52-ost` branch `sep-15/stock` with the pinned Linux 6.6 candidate at `Project-Kernel-Panic/android_kernel_samsung_sm7325-6.6` commit `b678a42d44e2d575b7fab550ba3d8bd04092c61f`.

**Controller identity matches:** both trees use the NT36xxx driver directory, I2C name `NVT-ts`, hardware address `0x62`, M52 reset/interrupt GPIO definitions, and the same Novatek source revision marker. This is the correct driver family to investigate for M52; do not substitute the unrelated `novatek-nvt-ts.c` driver.

**Exact file comparison:**

- Byte-identical: `nt36xxx_fw_update.c`, `nt36xxx_mp_ctrlram.h`, `nt36xxx_mem_map.h`, `Kconfig`, and `Makefile`.
- Different: `nt36xxx.c`, `nt36xxx.h`, `nt36xxx_ext_proc.c`, and `nt36xxx_mp_ctrlram.c`.
- Candidate changes include Linux 5.6+ `proc_ops` compatibility paths, a DRM panel-notifier build guard, conditional inclusion of the Qualcomm Haven trusted-touch header, and trusted-touch memory-lending logic that differs from the stock M52 version. The MP source also contains a small `snprintf` size-argument correction and an OF parsing implementation difference.
- The stock header includes the Haven IRQ-lend header unconditionally; the candidate correctly makes it conditional on `CONFIG_NOVATEK_TRUSTED_TOUCH`. Trusted touch must remain disabled unless the matching Haven interfaces and runtime ownership protocol are integrated and tested.

**Port decision:** use the candidate's Linux 6.6 compatibility adaptations as the starting point, while preserving the exact M52 controller configuration, firmware-update code, memory map, and M52-specific behavior. Do not overwrite the candidate with the older stock files wholesale. Before enabling the driver, audit the full main-driver diff for probe/remove, IRQ, regulator/GPIO, suspend/resume, panel notifier, firmware update, and device-tree resource assumptions; separately verify that the M52 DTS actually instantiates this NT36xxx device and supplies its required resources. Keep diagnostic procfs and manufacturing-test features disabled unless their dependencies and permissions are validated.

**Validation status:** source comparison only. No NVT source was added to the NTR porting overlay, no NVT Kconfig symbol was enabled, and no NVT object was compiled or device-tested in this pass. Next step is a focused compatibility/resource audit and then an isolated compile-only overlay with trusted touch, MP tests, and optional diagnostics disabled initially.


**M52 device-tree binding cross-check:** the pinned candidate's `arch/arm64/boot/dts/qcom/sm7325-samsung-m52xq.dts` contains an enabled `touchscreen@62` node with `compatible = "novatek,NVT-ts"`, `reg = <0x62>`, IRQ GPIO 81, and reset GPIO 105. The candidate NT36xxx driver has the exact OF match string and parses `novatek,irq-gpio` and `novatek,reset-gpio`. This is a strong binding/resource match. It is still necessary to verify polarity, pinctrl states, GPIO acquisition/error handling, and whether the driver's fixed edge-trigger setting is compatible with the DTS interrupt declaration before enabling it.


### Novatek NT36xxx resource and lifecycle audit (2026-12-18)

A focused read of the pinned candidate's `nt36xxx.c`, `nt36xxx.h`, and M52 DTS found several issues that must be corrected or resolved before this driver can be staged in the 6.6 overlay:

- **IRQ trigger mismatch:** the M52 DTS node declares `interrupts = <81 IRQ_TYPE_LEVEL_LOW>`, while the candidate NT36xxx header hard-codes `INT_TRIGGER_TYPE IRQ_TYPE_EDGE_RISING`. The driver requests its threaded IRQ using that hard-coded trigger. Do not enable this combination as-is. Confirm the stock M52 interrupt electrical behavior and use one consistent DTS/driver trigger configuration.
- **GPIO handling is legacy and weakly validated:** `nvt_parse_dt()` calls `of_get_named_gpio()` for `novatek,reset-gpio` and `novatek,irq-gpio` but returns no status and does not reject deferred/invalid GPIO results. `nvt_gpio_config()` silently skips invalid GPIOs, while later code calls `gpio_to_irq()`. Convert to checked descriptor/IRQ handling or, at minimum, propagate errors and validate both resources before touching hardware. The DTS also declares pinctrl active/suspend states; the driver currently does not select those states itself.
- **IRQ setup needs hardening:** `gpio_to_irq()` is assigned to `client->irq` and tested only as a truthy value, rather than explicitly rejecting negative errors. The requested trigger is independent of the DTS `interrupts` declaration, so this is the concrete level-low/edge-rising conflict above.
- **Remove-path allocation mismatch:** probe allocates `ts` with `devm_kzalloc()`, but remove later calls `kfree(ts)`. Device-managed memory must not be manually freed; this is a double-free risk during unbind/remove and must be fixed before use.
- **Global singleton:** the driver stores its instance in a global `struct nvt_ts_data *ts` and many helpers use that global. This is not safe for multiple instances and complicates probe failure/remove ordering. Convert helpers to per-device state where practical before treating it as a robust upstreamable driver.
- **Touchscreen alternatives in candidate DTS:** the M52 DTS currently marks STM at I2C 0x49, Synaptics at 0x4b, and Novatek at 0x62 all `status = "okay"`, with shared interrupt GPIO 81 and related pinctrl resources. These may be alternative controller descriptions, not three devices to activate together. Confirm the actual M52 hardware/stock DT selection and enable only the correct controller node for the target firmware configuration.

**Decision:** do not yet add the NT36xxx driver to the CI overlay or enable its Kconfig. First reconcile the IRQ trigger with the stock M52 DTS/driver behavior, correct resource/error handling and the devm/free mismatch, and identify the actual active touchscreen controller. Keep trusted touch, MP/manufacturing tests, procfs diagnostics, and boot-time firmware-update behavior disabled in the first isolated build unless each dependency and firmware path is separately justified.

**Validation status:** source audit only. No NVT source, Kconfig, Makefile, or DTS change was made; no NVT object was compiled and no touchscreen was tested on hardware.


### Stock M52 EUR-open touchscreen selection cross-check (2026-12-18)

The exact stock M52 EUR-open W00 R05 DTBO was located at `arch/arm64/boot/dts/samsung/m52/m52xq/m52xq_eur_open_w00_r05.dts` in `AmgadDean/m52-ost` branch `sep-15/stock`.

- Stock fragment 46 sets `qcom,i2c-touch-active = "novatek,NVT-ts"` and creates the `novatek@62` node with the same `novatek,NVT-ts` compatible, I2C address `0x62`, GPIO 81 interrupt and GPIO 105 reset. This is direct evidence that the Novatek NT36xxx path is the selected controller for this specific EUR-open W00 R05 stock DTBO.
- The same stock DTBO also contains a Synaptics node in a separate fragment. The active-controller selector is significant: do not infer that all controller alternatives should be active simultaneously. The candidate simplified M52 DTS currently exposes STM, Synaptics and Novatek nodes as enabled but does not reproduce the stock `qcom,i2c-touch-active` selector. The port must preserve the target variant's selected controller semantics.
- The stock M52 `nt36xxx.h` also defines `INT_TRIGGER_TYPE IRQ_TYPE_EDGE_RISING`. The stock EUR-open R05 DTBO's encoded interrupt specifier is `<0x51 0x2008>`, while the candidate simplified DTS expresses `IRQ_TYPE_LEVEL_LOW`. The legacy driver obtains an IRQ from the GPIO and passes its header-defined trigger flags to `request_threaded_irq()`; it does not simply inherit the DT interrupt trigger. Therefore this is a pre-existing stock driver/DT encoding inconsistency, not evidence that the 6.6 candidate alone changed the trigger. Preserve the stock driver's behavior for the compile port, but flag it for hardware verification rather than silently changing to level-low.
- The stock NT36xxx header confirms the same 1080x2408 geometry, 10 touch slots, reset support, firmware filename `novatek_ts_fw.bin`, and the same edge-rising trigger macro. The stock DTBO additionally includes trusted-touch VM properties. Those properties must not be activated in the first 6.6 port; trusted touch remains disabled until the matching Haven implementation and secure-world protocol are proven.

**Updated decision:** Novatek is the correct controller to port for the stock EUR-open W00 R05 DTBO. Proceed with an isolated NT36xxx compile-only port, preserving the selected-controller property and stock controller configuration, while disabling trusted touch, MP/manufacturing tests and optional diagnostics initially. Before enabling the DT node on a device, fix the devm allocation/free mismatch and harden GPIO/IRQ resource validation; retain the stock edge-rising setting pending real hardware confirmation.

**Scope note:** this establishes the stock EUR-open W00 R05 DTBO selection only. Confirm the exact board ID/hardware revision and active DTBO on the user's phone before claiming that every M52 regional/revision variant uses Novatek.


### Novatek isolated-core compile result and CI correction (2026-12-18)

The first CI attempt that enabled the M52 NT36xxx Kconfig symbol completed the full kernel link and generated both the Linux 6.6 Image and M52 DTB. It also compiled `drivers/input/touchscreen/nt36xxx/nt36xxx.o`. The workflow then failed only because its final assertion expected the composite wrapper `nvt_36xxx.o`, which was not produced by this deliberately reduced one-source build.

- Run #66: https://github.com/AmgadDean/NTR/actions/runs/50237259516
- Commit tested: `3feccaf04a6641d25611ed3e8217197fe5b775b2`
- Failure point: post-build object assertion for `nvt_36xxx.o`; the Image, DTB, and `nt36xxx.o` checks had passed.
- Correction committed: `c06916a7a3582bc7678a40be98b1c6c5f9cdaafe`. CI now changes the staged candidate Makefile to build `nt36xxx.o` directly as the isolated target and asserts only that core object. The NTR tracked porting branch remains an overlay/CI harness; the external candidate source is not modified.

This is still compile-only. It does not resolve the previously documented devm/free mismatch, GPIO/IRQ error handling, singleton state, pinctrl handling, trusted-touch integration, firmware-update behavior, or stock DTBO selection. The Novatek driver must not be considered ready for runtime enablement or flashing based on this compile result. A new CI run is required to validate the corrected target selection.


### Target compatibility update (2026-12-18)

The requested target is **Samsung One UI 8 / Android 16**. This supersedes the earlier One UI 9 / Android 17 target. The experimental branch name `upgrade/linux-6.6-android16-m52xq` already reflects Android 16. Linux 6.6 remains the kernel bring-up target; One UI 8 compatibility must be assessed against the M52 Android 16 vendor blobs, boot/vendor_boot layout, DTBO and Samsung-specific interfaces. A successful upstream/candidate compile alone is not proof of One UI 8 compatibility. Keep the known-good Linux 5.4 branches unchanged.


## One UI 8 / Android 16 ROM integration contract (2026-12-18)

The intended ROM integration target is the user's UN1CA **`sixteen`** branch, not the earlier Android 17 branch. The public UN1CA tree contains a dedicated `target/m52xq` configuration and the shared `platform/sm7325` integration.

Verified from that tree:
- `target/m52xq/config.sh` identifies Galaxy M52 5G / `m52xq`, SM7325, and currently declares a minimum Android 13 firmware bootloader requirement.
- `platform/sm7325/patches/kernel/customize.sh` replaces the kernel in `boot.img`, replaces DTBO, replaces the DTB in `vendor_boot.img`, and replaces modules in the vendor ramdisk. It downloads four per-device release assets named `Image-m52xq`, `dtb-m52xq`, `dtbo-m52xq.img`, and `modules-m52xq.tar.gz` from `UN1CA/kernel_samsung_sm7325`.
- The current Linux 6.6 NTR workflow produces only a compile-only Image and DTB artifact. It does **not** yet produce the exact four release assets or validate Samsung boot/vendor_boot repacking. Therefore it cannot yet be consumed by the UN1CA One UI 8 build as-is.
- The Android 16 UN1CA M52 target still uses stock M52 vendor/firmware integration; kernel replacement alone does not port One UI 8 or update vendor blobs. Keep the stock Android 13 firmware requirement until a later compatible firmware base is independently proven.

### Required next engineering gate

Before publishing a kernel release for UN1CA:
1. Reproduce the expected four artifact outputs from the pinned 6.6 source, including the actual M52 DTBO (not a guessed or empty overlay).
2. Build and package all configured loadable modules; verify their vermagic, dependency metadata and module paths match the image/config.
3. Validate the resulting Image, DTB, DTBO and module archive against the exact M52 boot/vendor_boot image format and UN1CA repack script.
4. Compare exported kernel symbols and vendor module ABI requirements against the M52 stock vendor modules. Compile success does not establish kABI compatibility.
5. Only after those gates, publish assets under the exact release names expected by UN1CA. Do not replace the existing known-good kernel release until a recovery-tested M52 build exists.

This is an integration checklist, not a claim that One UI 8 is already boot-tested with Linux 6.6.


### DTBO and module packaging findings

- The pinned Linux 6.6 candidate's Qualcomm DTS Makefile lists `sm7325-samsung-m52xq.dtb` but contains no M52 DTBO target. The UN1CA integration script expects a separate `dtbo-m52xq.img` and writes it to the DTBO partition. Do not fabricate an empty DTBO or substitute the DTB; the correct M52 overlay set must be recovered from the matching stock/ROM device-tree source and validated against the M52 board revision.
- The NTR bring-up workflow now additionally builds `modules`, runs `modules_install`, and stages UN1CA-compatible `Image-m52xq`, `dtb-m52xq`, and `modules-m52xq.tar.gz` assets. This is still a validation artifact; it is not a publishable release until the DTBO and boot/vendor_boot repack gates are met.


### M52 stock DTBO source recovery and artifact inspection (2026-12-18)

The stock M52 device-tree source repository contains the missing **regional/revision DTBO source set**. This advances the DTBO investigation, but does not yet produce a compatible Linux 6.6 DTBO binary.

- Source: `AmgadDean/m52-ost`, branch `sep-15/stock`, directory `arch/arm64/boot/dts/samsung/m52/m52xq/`.
- Its M52 Makefile declares 15 DTBO variants: EUR-open, CIS-Serbia, and SWA-INS, each for hardware revisions r00, r01, r02, r03 and r05.
- The Makefile explicitly builds these as Qualcomm overlays against `../../../vendor/qcom/yupik.dtb` when `CONFIG_BUILD_ARM64_DT_OVERLAY=y`. This base-DTB relationship is essential: compiling an overlay against the unrelated candidate M52 Linux 6.6 DTB, or replacing the stock base DTB with the candidate's simplified DTB, is not validated and may break overlay fixups/targets.
- Inspected r05 sources for all three regional families. They identify board ID `<0x22 0x5>`, hardware revision range 5 through 0x20, and select `qcom,i2c-touch-active = "novatek,NVT-ts"` with the Novatek node. The EUR-open r05 source therefore is not the only stock region variant with the Novatek selector; CIS-Serbia and SWA-INS r05 sources also show it.
- The stock source directory provides DTS source, not a ready-to-use `dtbo-m52xq.img` release artifact. Its full Qualcomm overlay build environment, base Yupik DTB, Samsung-specific dtc/fixup conventions, and correct board/region selection still need to be reproduced and validated.

**Packaging artifact inspection — run #71 (ID 50244529916):**
- Downloaded artifact `m52xq-linux-6.6-compile-only` (artifact ID `17204742317`, 62,871,748 bytes). ZIP integrity and file listing succeeded.
- It contains Image (37,943,808 bytes), M52 DTB (159,737 bytes), and `modules-m52xq.tar.gz` (31,002,096 bytes), plus final config and readiness/undefined-symbol reports.
- The module archive contains 97 `.ko` files and generated `modules.dep`, `modules.alias`, `modules.order`, `modules.softdep`, and binary metadata. The archive is structured for UN1CA's extraction into `/lib/modules` (the customize script creates that directory and extracts the archive there).
- This inspection confirms the archive is present and structurally populated; it does not prove module ABI compatibility with stock M52 vendor blobs, correct runtime loading order, or device operation. Several candidate modules are generic GKI/test modules, so the eventual release config should be reviewed to avoid shipping unnecessary test modules.
- The UN1CA `customize.sh` explicitly replaces boot Image, vendor_boot DTB, DTBO partition image, and vendor ramdisk `/lib/modules`; therefore the missing DTBO and boot/vendor_boot repack validation remain hard blockers.

**Next gate:** select the matching M52 region/board revision and obtain the matching Yupik base DTB and Samsung overlay build toolchain. Build the corresponding DTBO set in isolation, inspect the resulting DTBO table/metadata and compare it with a stock image from the same firmware family before integrating it into the Linux 6.6 artifact. Do not substitute an empty DTBO or the candidate kernel DTB, and do not publish the current compile-only artifact as a flashable release.


### EGY firmware identity cross-check (2026-12-18)

The user's *#1234# screenshot and Software information screenshot were compared with the published M52 EGY firmware package listing.

User-reported installed values:
- AP: `S901EXXSEGZH4`
- CP: `M526BRXXU4CXB1`
- CSC: `M526BROJM4CXB1`
- Service provider string: `SAOMC_SM-M526BR_OJM_EGY_13_0003`
- CSC sales code: `EGY/EGY,EGY/MID/EGY`
- Android build display: `BP2A.250605.031.A3.S901EXXSEGZH4`
- Reported model string in *#1234#: `SM-S901E/DS`

The M52 firmware listing identifies the exact CP/CSC pair `M526BRXXU4CXB1` + `M526BROJM4CXB1` as the EGY/OJM package family whose AP is `M526BRXXU4CXD1` (Android 13, bootloader binary 4). The listing names the package components BL/AP/CP/CSC and lists EGY among the supported CSCs. This independently corroborates the M52 U4 EGY firmware lineage for the CP/CSC values.

Important distinction: the installed AP is `S901EXXSEGZH4`, not `M526BRXXU4CXD1`. Its S901E identifier and the *#1234# model string indicate an S22-family AP identity in this One UI port. Do not describe `M526BRXXU4CXD1` as the currently installed AP, and do not infer that the phone is running an unmodified stock M52 AP. The CP/CSC pair identifies a matching M52 EGY firmware package family, but does not prove that the port's active DTBO partition is byte-identical to the stock M52 U4 DTBO.

Reference firmware listing: https://samfw.com/firmware/SM-M526BR/EGY/M526BRXXU4CXD1
Cross-check: https://samfirm.shop/build/M526BRXXU4CXD1

**DTBO decision:** use the M52 EGY/OJM U4 package as the stock reference candidate for extracting and comparing the original M52 DTBO, but do not select EUR-open merely because the source tree contains it. The public source inventory currently lists EUR-open, CIS-Serbia and SWA-INS variants; it does not explicitly name EGY. The actual EGY DTBO binary (or its exact source mapping) must still be extracted/verified against the M52 firmware package and board revision before it can be used. No DTBO was built or changed by this audit.


### User-supplied EGY firmware DTBO binary inspection (2026-12-19)

Inspected the user-uploaded `dtbo.img` directly.

**Container validation**
- File size: 25,165,824 bytes (24 MiB).
- SHA-256: `a32e5e7bd88be862d007f2d443a3d1a158454f9567314f171b3dd52ad04b7c91`.
- Android DT table magic is valid (`0xd7b7ab1e`); header size 32 bytes, entry size 32 bytes, five entries, 4096-byte page size.
- All five payloads have valid flattened-device-tree magic (`0xd00dfeed`) and parse as device-tree overlay blobs.

**Embedded M52 board/revision metadata**
The five DT table payloads identify the M52XQ project and these embedded board IDs:
- Entry 0: board ID `<0x22 0x5>` (R05).
- Entry 1: board ID `<0x22 0x2>` (R02).
- Entry 2: board ID `<0x22 0x1>` (R01).
- Entry 3: board ID `<0x22 0x3>` (R03).
- Entry 4: board ID `<0x22 0x0>` (R00; board-id property is the all-zero/default form).

Each overlay reports Qualcomm MSM ID `0x1db 0x10000 0x203 0x10000` and model `Samsung M52XQ PROJECT`. The table therefore contains M52XQ overlays for five board revisions, not a single generic S22 overlay.

**Touchscreen selector and hardware resources**
- All five overlays set `qcom,i2c-touch-active = "novatek,NVT-ts"`.
- Each creates `novatek@62` with compatible `novatek,NVT-ts`, I²C address `0x62`, interrupt GPIO specifier `<0xffffffff 0x51 0x2008>`, and reset GPIO specifier `<0xffffffff 0x69 0x0>` (GPIOs 81 and 105 respectively).
- Entries R05/R02/R01/R03 also contain a Synaptics node at I²C `0x4b`; R00 contains an STM node at I²C `0x49`. The active selector nevertheless points to Novatek in all five entries. Do not treat the alternative nodes as simultaneously active controllers.
- The image contains the printable string `SM-M526BR_EUR_XX_QKEY0`, but no `EGY` marker. This string is evidence of an EUR-labelled build identifier inside the blob; it is not sufficient by itself to prove the image is the EGY-specific stock DTBO or to map EGY to EUR-open source.
- The binary does not identify which board revision is present in the user's handset; the bootloader/board-ID selection determines which matching entry is used.

**Decision**
This is a structurally valid M52XQ DTBO table with M52 board/revision metadata and the expected Novatek selector. It materially advances the M52 overlay audit and confirms that the Novatek NT36xxx driver is the active touchscreen path in every embedded revision entry. However, the region cannot yet be certified as EGY from this binary alone. Compare its per-entry overlay content and metadata against the EUR-open, CIS-Serbia and SWA-INS stock source variants and obtain the phone's actual board revision/active DTBO provenance before declaring the EGY-to-source mapping. Do not rebuild or flash this image as the Linux 6.6 DTBO until the matching Yupik base DTB and overlay fixup/toolchain compatibility are verified.


### DTBO Samsung trailer metadata clarification (2026-12-19)

A byte-level follow-up located the printable build strings **outside** the Android DT table's declared `total_size` (the table payload ends at byte offset 1,649,264). They are in the Samsung trailer appended to the image, not inside any of the five FDT overlay payloads.

Trailer fields include:
- `SignerVer02`
- `79338380R`
- `M526BRXXU4CXD1`
- build timestamp `20240412115633`
- `SM-M526BR_EUR_XX_QKEY0`
- `SRPUF17B004` (appears twice)
- partition label `dtbo.img`

This strengthens the firmware-build association: the uploaded image carries the M52 U4 build identifier `M526BRXXU4CXD1`, which is the AP build listed for the M52 EGY/OJM firmware package discussed above. However, the trailer's product/build target string is explicitly `SM-M526BR_EUR_XX_QKEY0`, not EGY/OJM. That may reflect a shared/common software build target used inside a multi-CSC package, but the binary alone does not establish that interpretation. Do not call this an EGY-labelled DTBO or use the EUR-open DTS source as an exact match until its overlay contents are compared with the source variants and the package provenance is verified.

The previous section's wording “the image contains the printable string” refers to this Samsung trailer; the string is not embedded in any DT table entry/FDT blob. The five FDT overlays remain identified as M52XQ board IDs R05, R02, R01, R03 and R00, with the Novatek selector in all five.


### User handset hardware revision confirmed (2026-12-19)

The user supplied root-shell property output from the target handset:
- `[ril.modem.board]: [SM7325]`
- `[ro.board.platform]: [lahaina]`
- `[ro.boot.revision]: [5]`
- `[ro.revision]: [5]`

This confirms hardware revision **R05** for the uploaded M52XQ DTBO table. The corresponding table entry is board ID `<0x22 0x5>` (R05), entry index 0 in the inspected image. The table's R05 overlay selects `novatek,NVT-ts` at I²C address `0x62`, with IRQ GPIO 81 and reset GPIO 105. This identifies the matching board-revision entry in the supplied image; it does not independently prove the image is the active DTBO currently flashed on the handset or establish EGY-to-EUR source mapping.

### Stock Yupik DT build-chain inspection (2026-12-19)

Inspected the M52 stock source branch `AmgadDean/m52-ost:sep-15/stock`, file `arch/arm64/boot/dts/vendor/qcom/Makefile` (blob `d04599bb040ed1c2b9c5389df72aa9e121cd5d9a`). The Qualcomm vendor Makefile enables the Yupik DT overlay family under `CONFIG_BUILD_ARM64_DT_OVERLAY=y` and explicitly assigns the standard Yupik overlays to `yupik.dtb` as their base (for example, `yupik-idp-overlay.dtbo-base := yupik.dtb`). The same file lists the related `yupikp` and `yupik-iot` families with their own base DTBs.

This confirms that the stock source contains a real Yupik base-DTB build path and that the Samsung overlay process is layered on top of Qualcomm's base DT build. It does **not** by itself identify the M52 R05 overlay's source variant or prove that the candidate Linux 6.6 base DTB is binary/ABI-compatible with the stock Yupik DTB. The M52-specific board overlay definitions are not present in this Qualcomm Makefile; they must be located in the Samsung/vendor device DTS build files before a reproducible R05 DTBO build can be specified. Do not build an M52 DTBO from the generic Yupik overlay targets alone.

**Current result:** base-DTB family identified; M52 R05 source mapping and complete Samsung overlay invocation remain unresolved. No DTBO was generated or modified, and the compile-only kernel artifact remains non-flashable.

### M52 R05 regional overlay source comparison (2026-12-19)

Located the Samsung device DTS directory and its actual build file in `AmgadDean/m52-ost:sep-15/stock`:

- `arch/arm64/boot/dts/samsung/Makefile` selects `m52/m52xq` when `CONFIG_SEC_M52XQ_PROJECT=y`.
- `arch/arm64/boot/dts/samsung/m52/m52xq/Makefile` declares three independent regional DTBO lists (EUR, SWA, CIS), each using `../../../vendor/qcom/yupik.dtb` as its base and gated by its regional machine config (`CONFIG_MACH_M52XQ_EUR_OPEN`, `CONFIG_MACH_M52XQ_SWA_INS`, `CONFIG_MACH_M52XQ_CIS_SER`).
- R05 EUR source `m52xq_eur_open_w00_r05.dts` and R05 CIS source `m52xq_cis_ser_w00_r05.dts` are **byte-identical**, both Git blob `36c75013ddefbd3a8ee2c026bdc3a23d558509ef` (504,014 bytes).
- R05 SWA source `m52xq_swa_ins_w00_r05.dts` is distinct, blob `24222e56d59f9fbd180a728e4696b112a0edcc64` (504,014 bytes). Its differences include the PA/WF/AP thermistor node identities, ADC channels/tables and related symbol paths/phandles; this is not a safe interchangeable regional variant.

The uploaded DTBO's Samsung trailer identifies build `M526BRXXU4CXD1` and target string `SM-M526BR_EUR_XX_QKEY0`. Combined with the source comparison, the strongest defensible conclusion is that its metadata points to the EUR build family, while the R05 overlay source itself cannot distinguish EUR from CIS because those two regional R05 DTS files are identical. The trailer does not establish an EGY-specific source variant, and the user's EGY CSC string does not override the binary's EUR target metadata. The uploaded file's active-on-device status remains unproven.

**Build consequence:** the stock M52 R05 DTS source and regional build gates are now located, but producing a valid Linux 6.6 DTBO still requires a compatible Yupik base DTB and validation of Samsung's DTBO packing/signing/trailer process. Do not use the SWA variant, and do not claim EGY mapping from this evidence. No DTBO was built or flashed.


### Linux 6.6 Yupik base-DTB compatibility gate (2026-12-19)

A direct source comparison was made between the pinned Linux 6.6 candidate and the M52 stock kernel tree.

**Candidate Linux 6.6 chain**
- The candidate M52 board file `arch/arm64/boot/dts/qcom/sm7325-samsung-m52xq.dts` includes `sm7325-samsung-common.dtsi`.
- That common file includes `sm7325.dtsi`, which in turn includes `sc7280.dtsi`, plus PMIC DTSI files. The candidate Makefile builds `sm7325-samsung-m52xq.dtb` as a normal board DTB.
- The candidate board file sets its own M52 board peripherals and does not provide the stock Samsung `yupik.dtb` base target or the M52 regional DTBO targets.

**Stock Samsung DTBO chain**
- Stock `arch/arm64/boot/dts/vendor/qcom/yupik.dts` includes `yupik.dtsi`; that source defines the Qualcomm Yupik root, MSM IDs, memory and SoC topology.
- Stock `arch/arm64/boot/dts/samsung/m52/m52xq/Makefile` explicitly sets `SEC_YUPIK_BASE_DTB := ../../../vendor/qcom/yupik.dtb` and assigns all M52 EUR/SWA/CIS overlays to that base.
- The stock M52 R05 overlays therefore target the Samsung stock Yupik base-DTB structure, not merely any DTB whose compatible string mentions SM7325.

**Compatibility decision**
The candidate's `sm7325-samsung-m52xq.dtb` is built from a different DTSI hierarchy (`sm7325.dtsi` / `sc7280.dtsi`) than stock `yupik.dtb` (`yupik.dtsi`). No source-equivalence, label/phandle equivalence, or binary compatibility has been demonstrated. The stock R05 overlay cannot safely be compiled against the candidate M52 DTB by changing only the base filename. The prior CI DTB success is not a DTBO compatibility result.

**Next valid route**
1. Compare the complete stock Yupik DTSI include graph and required labels/phandles with the pinned 6.6 tree.
2. Determine whether the full stock Yupik base source can be ported to Linux 6.6 without conflicting with the candidate SoC DTS hierarchy.
3. Only after a real `yupik.dtb`-equivalent base and Samsung overlay fixup conventions are reproducible should the R05 overlay be built and checked against the uploaded stock table.
4. If that base cannot be reproduced, stop the stock-DTBO reuse path and design a validated single-DTB boot integration instead; do not fabricate a DTBO or substitute the candidate DTB.

No source DTS, build rule, or workflow was changed in this audit. No DTBO was generated, and the Linux 6.6 artifact remains compile-only and not approved for flashing.


### R05 overlay phandle/fixup dependency audit (2026-12-19)

Inspected the full stock EUR-open R05 source blob `m52xq_eur_open_w00_r05.dts` (504,014 bytes; blob `36c75013ddefbd3a8ee2c026bdc3a23d558509ef`). This is the same source blob as the CIS-Serbia R05 file established above.

**Overlay structure**
- The generated overlay contains 873 `fragment@` nodes and 272 locally assigned phandles (values 1–272).
- Its fragments use root `target-path = "/"` and numeric `target = <0xffffffff>` placeholders; the source has both `__fixups__` and `__local_fixups__` sections.
- The external `__fixups__` section contains symbol dependencies on the base tree, including `tlmm`, plus numerous fragment target and GPIO/interrupt references. The local-fixup section records offsets of phandle-bearing properties inside the overlay so the overlay apply step can relocate its own phandles.
- The overlay is therefore not a self-contained M52 peripheral tree that can simply be appended to any SM7325 DTB. It relies on a compatible base-tree symbol namespace and overlay fixup behavior. Its numeric phandle values are overlay-local values to be relocated; they must not be mistaken for a stable base-DTB ABI.

**Compatibility implication**
A Linux 6.6 DTB that merely has the same SoC compatible string or some similarly named nodes is not sufficient. The target base must export every required symbol referenced by `__fixups__`, and its node paths/properties and semantics must match the overlay's assumptions. The candidate source does include Samsung-specific SM7325 nodes and the `mem-offline` reservation, but that alone does not establish the full Yupik base symbol/fixup contract. No actual overlay-apply test or complete symbol-set comparison has been run yet.

**Next gate**
Before attempting to compile or package this stock R05 overlay for Linux 6.6, extract the complete external-fixup symbol list, compare it with symbols exported by a built candidate DTB and a stock Yupik DTB, then run a real overlay-apply validation against the intended base. A compile-only DTBO is not sufficient. If required symbols or node semantics are absent, the stock overlay must not be reused unchanged.

No kernel source, DTS, build rule, workflow, or DTBO was changed in this audit. No DTBO was generated or flashed; the Linux 6.6 artifact remains compile-only and not approved for flashing.


### Candidate DT symbol-set spot check (2026-12-19)

Extracted the external-fixup keys from the stock R05 overlay's `__fixups__` node: **147 distinct base-tree symbols** are referenced. Examples include `tlmm`, `intc`, `apps_rsc`, `lpi_tlmm`, `yupik_snd`, `pm7325_s1`, `mdss_dsi0`, `ufshc_mem`, `ts_active`, `pm8350c_l12`, and `qupv3_0`. These are base-tree symbol dependencies; the overlay's own phandles are separately handled by `__local_fixups__`.

A source-level spot check covered the candidate's M52 board DTS, Samsung common DTSI, SM7325 DTSI, SC7280 DTSI, and PMK8350/PM7325/PM8350/PM8350B/PM8350C DTSIs. In that inspected source set, common symbols such as `tlmm`, `intc`, `apps_rsc`, `camcc`, `dispcc`, `gcc`, and `pdc` are present, but several stock overlay dependencies—including `lpi_tlmm`, `yupik_snd`, `pm7325_s1`, `mdss_dsi0`, `ufshc_mem`, `ts_active`, `pm8350c_l12`, and `qupv3_0`—were not found in those inspected files.

This is a **source-level spot check, not a complete built-DTB symbol-table comparison**: other included files or generated symbols may affect the final export set. It is nevertheless enough to reject any assumption that the candidate automatically satisfies the stock overlay's full 147-symbol contract. The definitive check must use `__symbols__` from an actually built candidate DTB and compare it with the overlay's complete fixup keys, then run `fdtoverlay` against that exact DTB. No binary DTB comparison or overlay-apply test has been performed.

No source DTS, build rule, workflow, or DTBO was changed. No DTBO was generated or flashed; the Linux 6.6 artifact remains compile-only and not approved for flashing.


### Built Linux 6.6 DTB vs stock R05 overlay symbol comparison (2026-12-19)

Downloaded the existing compile-only Actions artifact `m52xq-linux-6.6-compile-only` (artifact ID `17204742317`) and parsed the actual built `release-assets/dtb-m52xq` FDT structure and its exported `/__symbols__` node.

**Measured result**
- Candidate DTB size: 159,737 bytes.
- Candidate DTB SHA-256: `89922ed9db1767310ed61eca49fee2719ea7540a39e4bacad07c55bf36d25764`.
- Candidate DTB exports 627 symbols.
- Stock M52 R05 overlay external `__fixups__` contains 147 unique required symbol keys.
- Only **16 of 147** required names are present in the candidate DTB symbol table.
- **131 of 147 are missing**, including `yupik_snd`, `lpi_tlmm`, `mdss_dsi0`, `mdss_dsi_phy0`, `ufshc_mem`, `ufsphy_mem`, `pm7325_s1`, `qupv3_0`, `pm8350c_l12`, `sdc1_on`, and the required audio/NFC/thermistor/pinctrl symbols.

The 16 names found are `apps_rsc`, `camcc`, `dispcc`, `gcc`, `intc`, `mdss_mdp`, `pcie1`, `pdc`, `sdhc_1`, `sdhc_2`, `soc`, `spmi_bus`, `thermal_zones`, `tlmm`, `ts_int_suspend`, and `ts_reset_suspend`.

**Decision: stock R05 overlay is incompatible with the current candidate DTB.** The external fixup symbols cannot all be resolved against this built DTB; a normal overlay-apply operation would fail before any hardware validation. Do not attempt to package this stock R05 overlay against the current candidate DTB, and do not flash it.

This is now a binary-level symbol-table comparison, not just a source-level guess. It does not rule out a future port: the next engineering choice is either to port/recreate the missing Samsung Yupik base symbol and node contract in the Linux 6.6 tree, or to build a separate native M52 DTB/boot integration that does not reuse the stock overlay. A valid native-DTB path still requires boot/vendor_boot/DTBO packaging and device validation.

No kernel source, DTS, build rule, workflow, or DTBO was changed. No overlay was compiled/applied and no DTBO was generated or flashed. The current Linux 6.6 artifact remains compile-only and not approved for flashing.


### Stock Yupik DTSI vs Linux 6.6 candidate source comparison (2026-12-19)

Inspected the actual stock base source and the pinned candidate's M52 DTS include chain.

**Stock source**
- Stock `arch/arm64/boot/dts/vendor/qcom/yupik.dts` includes `yupik.dtsi`.
- Stock `yupik.dtsi` defines a large Qualcomm Yupik base tree, including the root compatible/MSM IDs, memory and reserved-memory layout, aliases, CPU topology, firmware nodes and the SoC device hierarchy.
- The stock M52 regional overlays are built against this base, as recorded above.

**Linux 6.6 candidate**
- `arch/arm64/boot/dts/qcom/sm7325-samsung-m52xq.dts` includes `sm7325-samsung-common.dtsi`.
- The common DTSI includes `sm7325.dtsi` and PMK8350/PM7325/PM8350-family PMIC DTSIs.
- `sm7325.dtsi` includes `sc7280.dtsi`; the candidate therefore obtains much of its SoC topology from the SC7280 DTS hierarchy and adds SM7325-specific nodes.
- The candidate builds a normal `sm7325-samsung-m52xq.dtb`; the inspected QCOM Makefile does not define the stock Samsung `yupik.dtb` or the M52 regional overlay build targets.
- The candidate's `sm7325.dtsi` contains an explicit Samsung ABL constraint: its `mem-offline` node and mailbox must not be deleted or moved because ABL parses them and uses the mailbox to negotiate RAM partitions. Preserve this invariant in any future DT restructuring.

**Port decision**
The candidate is Yupik/SM7325-targeted and has M52-specific peripherals, but its base-DTS construction is not the stock `yupik.dtsi` hierarchy. The measured 131 missing R05 overlay symbols confirm that this is not merely a naming difference. Replacing `sm7325.dtsi` with stock `yupik.dtsi`, or grafting the whole stock base into the current tree, is not a safe mechanical port: both define substantial SoC/root topology and may duplicate/conflict with the existing SC7280-derived tree. No complete conflict-resolution or bootloader contract audit has been done.

**Current engineering direction**
Do not try to satisfy the stock overlay by inventing placeholder labels. The next step is a targeted source-contract inventory: map the missing overlay symbols to their stock node definitions, then determine which definitions are genuine SoC hardware nodes, which are Samsung board/firmware integration, and which are overlay-only labels. In parallel, preserve the candidate's ABL-sensitive `mem-offline` node and evaluate a native, single-DTB M52 integration as the fallback. The native path must still be checked against bootloader selection, reserved memory, DTBO partition behavior and the One UI vendor stack.

No DTS, kernel source, build rule, workflow or DTBO was changed in this audit. No DTBO was generated/applied/flashed. The Linux 6.6 artifact remains compile-only and is not approved for flashing.

### Stock Yupik overlay dependency mapping (R05)

A source-level follow-up traced representative missing R05 overlay fixups to their real Samsung Qualcomm base-DT definitions. These are functional SoC/peripheral nodes and pinctrl/regulator providers, not spare labels that can safely be declared as empty placeholders:

| Required overlay label | Stock definition source | Meaning |
|---|---|---|
| `yupik_snd`, `lpi_tlmm` | `yupik-audio.dtsi` | Yupik sound card and low-power audio pin controller |
| `sdc1_on`, `ts_int_suspend`, `ts_reset_suspend` | `yupik-pinctrl.dtsi` | Storage and touchscreen pinctrl states |
| `mdss_dsi0`, `mdss_dsi_phy0` | `display/yupik-sde.dtsi` | DSI host and DSI PHY configuration |
| `pm7325_s1`, `pm8350c_l12` | `yupik-regulators.dtsi` | PMIC regulator providers |
| `qupv3_0` | `yupik-qupv3.dtsi` | GENI/QUP serial-engine controller |

The stock `yupik.dtsi` itself is 5,528 lines / 144,062 bytes and pulls in additional Yupik-specific pinctrl, PMIC, display, PCIe, USB, QUPv3, audio, camera, GPU, thermal, SMMU and related platform files. Its top-level DTS is only a wrapper around this platform description. This is a broad Samsung Qualcomm SoC base, not a small M52 board overlay include.

The measured candidate DTB exports only 16 of the stock R05 overlay's 147 required symbols (131 absent). The mapping above demonstrates why adding dummy labels would be dangerous: overlay fragments modify or reference actual controller, regulator and pinctrl objects with hardware-specific properties and phandle relationships. A label-only shim could make fixup resolution appear to succeed while leaving invalid hardware configuration.

**Engineering decision:** do not attempt to make the existing Linux 6.6 candidate DTB accept the stock Samsung R05 overlay by adding aliases or empty nodes. Treat the stock overlay as incompatible with the current base. The next viable path is a native M52 device tree for the Linux 6.6 SoC hierarchy, carrying across only the verified M52 board-level device configuration and translating each required resource to the actual candidate providers. Any imported Yupik node must be reconciled against the candidate binding, address map, clocks, interrupts, regulators and pinctrl implementation before use. A full Yupik-base port remains a separate, high-risk alternative and is not justified by the current evidence.

No DTS, DTBO, kernel source, build workflow or flash package was changed in this audit. No new DTBO was generated.


### Candidate Linux 6.6 M52 DTS review (pinned source)

Reviewed the actual candidate board DTS and common include at Project-Kernel-Panic commit `b678a42d44e2d575b7fab550ba3d8bd04092c61f` (branch `wip-dev`):
- `arch/arm64/boot/dts/qcom/sm7325-samsung-m52xq.dts` (blob `5246311a1531e687dd2d74aa644cb031ab5e0222`)
- `arch/arm64/boot/dts/qcom/sm7325-samsung-common.dtsi` (blob `876e0c1b5fcfc0fcd58bf61fda9db6025e8081c1`)

This confirms the candidate is a native M52 board DTS on the SM7325/SC7280 hierarchy and already carries several M52-specific devices, but it is not yet ready for Samsung One UI 8 integration:

1. **SELinux boot arguments are explicitly permissive.** The common DTS `/chosen/bootargs` sets `androidboot.selinux=permissive enforcing=0`. This must not ship in a One UI target. A later integration must remove these overrides and validate enforcing SELinux with the actual vendor policy/boot chain. Do not treat a successful kernel compile as evidence of One UI compatibility.
2. **All three touchscreen controllers are enabled simultaneously.** The board DTS marks STM at I2C address 0x49, Synaptics at 0x4b, and Novatek at 0x62 as `okay`, all sharing touchscreen IRQ GPIO 81. The uploaded stock R05 DTBO selects `novatek,NVT-ts`; for this R05 hardware configuration, the native DT must select Novatek and disable the unused STM and Synaptics nodes unless runtime board evidence proves otherwise.
3. **Touch interrupt trigger differs from stock R05.** Candidate DTS declares `IRQ_TYPE_LEVEL_LOW`, while the inspected stock R05 overlay uses edge-rising for the Novatek interrupt. This discrepancy must be resolved against the exact M52 driver and hardware behavior before runtime testing; blindly copying either value is not acceptable.
4. **The display and PMIC nodes are present in the candidate native hierarchy**, and its common include defines the regulator providers used by the M52 panel and touchscreen. This is a better basis for translating M52 board data than importing the entire stock Yupik base, but each regulator, GPIO, clock and panel connection still needs validation against stock M52 data and Linux 6.6 bindings.

**Immediate next porting corrections to prepare (not applied in this audit):** remove permissive SELinux bootargs; make the R05 native touchscreen selection Novatek-only; resolve the Novatek IRQ trigger mismatch; then run DT schema checks and compare the resulting compiled DTB against stock M52 device configuration. These must be validated in CI before any boot-image packaging.

No upstream candidate source or NTR DTS was modified by this review. No DTBO was generated, and the current compile-only artifact remains unsuitable for flashing.


### R05 native-DTS correction build validation (2026-12-20)

The R05 correction script and workflow integration were exercised by Actions run #87:
https://github.com/AmgadDean/NTR/actions/runs/50576387719

- Commit: `e438d5bd5ff1492c298264dd7e2b56ad2f4a4a82`
- Result: workflow and all steps succeeded, including application of the R05 corrections, enforcing-config preparation, required-driver object checks, kernel Image/DTB compilation and artifact upload.
- Artifact: `m52xq-linux-6.6-compile-only`, ID `17346981880`, SHA-256 `44c000e1a7c2caaee827998e7851f8f62d2a5cdccdba54db9d677b3712d7acd0`.
- Built DTB: 159,745 bytes. Its parsed `/chosen/bootargs` contains `androidboot.selinux=enforcing enforcing=1`.
- Parsed built touch nodes: `touchscreen@49` (STM) is `disabled`; `touchscreen@4b` (Synaptics) is `disabled`; `touchscreen@62` (Novatek) is `okay` and its interrupt specifier uses the rising-edge flag.
- CI reports the required M52 driver objects compiled.

This validates that the scripted native-DTS edits were applied and survived DTB compilation. It does **not** validate touch operation, SELinux policy compatibility, or successful Android boot. The existing stock R05 overlay remains incompatible with this candidate base: the prior binary audit found 131 of its 147 required external symbols missing. This run did not generate a DTBO or boot/vendor_boot package.

**Next gate:** continue the native-DTB path rather than reusing the stock R05 overlay. Audit the exact bootloader DT selection and M52 Android 16 boot/vendor_boot partition layout, then determine whether the native board DTB can be supplied through the device's actual boot chain without the incompatible stock overlay. Keep all packaging and runtime work experimental until that contract is proven.

No kernel Image, DTB or module artifact from this run is approved for flashing.


### Linux 6.6 compile validation and stock DTBO build-contract audit (2026-12-20)

The latest isolated bring-up workflow completed successfully:

- Actions run #90: https://github.com/AmgadDean/NTR/actions/runs/50579723938
- Branch: `upgrade/linux-6.6-android16-m52xq`
- Head commit: `5cfbc8d5cecf0b6667d693e8cfd29f57269db7ab`
- Result: all workflow steps passed, including R05 DTS correction application, the Novatek devm cleanup assertion, enforcing configuration preparation, required driver-object checks, Image/DTB compilation and artifact upload.
- Artifact: `m52xq-linux-6.6-compile-only`, ID `17347683844`, SHA-256 `2f5669f732687ff71487fdfbe418edc773b12eb22f0c2e50b24739a677ef5b5f`.
- The artifact contains Image, native M52 DTB, modules archive, final config and readiness/undefined-symbol reports. It contains no DTBO and no boot/vendor_boot image.

A follow-up read of the stock M52 kernel's exact DTS Makefiles at stock commit `e76fd1fdabdca7554e5d7df0dbd10dcbabdfb3fd` establishes the original DTBO build contract:

- `arch/arm64/boot/dts/samsung/m52/m52xq/Makefile` only defines the regional overlays when `CONFIG_BUILD_ARM64_DT_OVERLAY=y`.
- All EUR, SWA and CIS overlay lists are explicitly based on `../../../vendor/qcom/yupik.dtb` (`SEC_YUPIK_BASE_DTB`).
- The EUR/SWA/CIS lists are gated separately by `CONFIG_MACH_M52XQ_EUR_OPEN`, `CONFIG_MACH_M52XQ_SWA_INS` and `CONFIG_MACH_M52XQ_CIS_SER`.
- The Samsung DTS directory selector adds `m52/m52xq` only when `CONFIG_SEC_M52XQ_PROJECT=y`.

This confirms the stock DTBO is not a self-contained board blob: its build requires the Samsung Yupik base DTB plus a regional project selection and the overlay build option. The candidate Linux 6.6 tree currently produces a native `sm7325-samsung-m52xq.dtb` on its SC7280-derived hierarchy, not the stock Yupik base. Therefore the stock overlay cannot be made into a valid Linux 6.6 DTBO merely by invoking the overlay compiler or changing the filename. The previously measured 131 unresolved overlay symbols remain a hard incompatibility.

**Boot-chain decision remains open.** The next required evidence is the actual M52 Android 16 boot chain/partition contract for the intended One UI 8 build: boot header version, whether the kernel DTB is appended to boot or supplied through a separate DTB/DTBO partition, vendor_boot fragment/header expectations, bootloader DT selection behavior, and AVB/vbmeta constraints. The stock kernel DTS Makefiles do not establish these partition facts. Do not create a guessed boot.img/vendor_boot.img or a guessed DTBO. Obtain the exact target firmware's partition metadata and matching boot/vendor_boot images, then inspect their headers and embedded DT structures before choosing a packaging route.

No boot image, vendor_boot image or DTBO was generated in this audit. No flashable package is available. The Linux 6.6 artifact remains compile-only and is not approved for flashing.


### One UI packaging and native-DTB handoff audit (2026-12-20)

Reviewed the existing UN1CA M52 target and its boot repacking scripts against the experimental Linux 6.6 outputs.

**Observed packaging contract**
- UN1CA `target/m52xq/config.sh` identifies the device as `m52xq` / `sm7325`, with shipping API 30 and platform SDK 33. These are the existing ROM target assumptions; they do not prove compatibility with the experimental Android 16 kernel.
- The existing `repack-boot.sh` starts from a stock `boot.img`, removes its AVB footer, unpacks it, replaces only the kernel payload, and repacks it.
- The existing `repack-vendor-boot.sh` starts from stock `vendor_boot.img`, unpacks it, replaces the DTB payload, expands the fstab entries, adds selected firmware and modules, then repacks it.
- For `DEVICE_IMAGE=M52`, that script currently stages ABOV haptics firmware and Synaptics touchscreen firmware (`s3908_m52xq*.bin`). The experimental native DTB currently enables Novatek NT36xxx and disables Synaptics/STM. This is a concrete firmware/driver integration mismatch to resolve: do not assume the existing M52 vendor_boot repack script is correct for the Novatek-only R05 configuration.
- The Linux 6.6 compile workflow currently emits Image, standalone DTB and modules archive only. It does not unpack/repack stock boot or vendor_boot, inspect the target boot header/DTB placement, generate a DTBO, or validate AVB/boot-chain compatibility.

**Implications**
1. A plausible integration path is to preserve the target's stock boot image structure and replace its kernel payload, then integrate the native M52 DTB into vendor_boot only if the actual M52 boot header and bootloader handoff confirm that this is where the active DTB is loaded. This remains a hypothesis until checked against the exact installed firmware images and partition metadata.
2. Do not package the current DTB into vendor_boot yet. First inspect the exact EGY/OJM firmware's boot and vendor_boot headers, ramdisk layout, DTB contents/placement, AVB descriptors, and active DTBO partition selection. Compare the installed firmware identity with the user's actual boot-chain version; do not infer it from the CSC alone.
3. Resolve the Novatek firmware requirement from the exact M52 stock driver and firmware blobs. The current UN1CA repacker's Synaptics firmware staging must not be carried over blindly while Synaptics is disabled in the experimental native DTB.
4. The existing stock R05 DTBO remains incompatible with the candidate native base (131 required external symbols are absent); this packaging audit does not change that result.

**Next gate:** obtain and inspect the exact matching M52 EGY/OJM stock `boot.img`, `vendor_boot.img`, and `dtbo.img` (or a complete firmware package from which they can be extracted). Then build a read-only boot-chain report before changing any repackaging script. No boot/vendor_boot image was created or flashed in this audit.


### Novatek firmware dependency check

The exact stock M52 NT36xxx header defines `BOOT_UPDATE_FIRMWARE_NAME` as `novatek_ts_fw.bin`. Its firmware-update implementation calls `request_firmware()` for that filename and may program the controller during the delayed boot update path. The stock M52 firmware directory currently contains ABOV, STM and Synaptics blobs, but no `novatek_ts_fw.bin` was found in the repository tree.

The experimental CI deliberately disables `BOOT_UPDATE_FIRMWARE` and does not stage a Novatek firmware blob. This avoids an unverified firmware flash attempt, but means the build has not established that the touchscreen controller's currently installed firmware is suitable for this Linux 6.6 driver. Do not enable boot-time firmware update until the exact R05 Novatek blob, version compatibility, checksum and recovery behavior are verified. The driver should first be validated in a no-flash/read-only firmware-identification mode on hardware.


### Run #93: MUIC common and Android switch provider compile follow-up

Run #93 completed successfully on 2026-12-20:
https://github.com/AmgadDean/NTR/actions/runs/50635381897

The workflow now stages the stock-derived M52 MUIC common core, notifier and parameter sources, plus the isolated Android switch-class provider, into the pinned Linux 6.6 candidate. It also uses the exact M52-selected MUIC notifier header. The build compiles these objects and completes the kernel Image and M52 DTB build.

Artifact: `m52xq-linux-6.6-compile-only` (artifact ID `17369848649`, SHA-256 `74208356069a7a22b0e3c38e6424688a8faae57e57604f326a416096ace4d768`). It contains Image, standalone M52 DTB, modules archive, final config, readiness report and per-object undefined-symbol reports. It is still compile-only and is not a boot/vendor_boot/DTBO package.

The artifact confirms:
- `switch_class.o`, `muic-core.o`, `muic_notifier.o` and `muic_param.o` were built.
- The kernel Image and M52 DTB build completed successfully.
- The readiness report still explicitly marks the SM5714 MUIC child driver unresolved: there is no `MUIC_SM5714` Kconfig/driver implementation in the candidate.
- Object-level `nm -u` reports show references from MUIC core to `alt_cb_patch_nops`, `get_afc_mode`, `get_switch_sel`, `get_uart_sel`, MUIC notifier APIs and switch-class APIs. These are per-object references, not proof of unresolved final-image symbols; the Image link completed. Their provider mapping and runtime behavior still need explicit review.
- The notifier object has only the expected sec-class, printk, rwsem and blocking-notifier references in its reported undefined-symbol list; no PDIC/Type-C/VBUS notifier reference was reported.

**Port boundary:** this is progress on the shared MUIC infrastructure only. Do not enable or claim SM5714 MUIC support, AFC/QC, PDIC/Type-C role handling, water/accessory detection or full charging coordination. The SM5714 MUIC driver and Samsung event-provider chain remain incomplete. No hardware cable-detection or charging test has been performed.

### Run #93 artifact and regional-config review (2026-12-20)

Downloaded and inspected the actual Actions #93 artifact, rather than relying only on the green workflow status.

- The archive contains a Linux 6.6.144 Image (37,943,808 bytes), native M52 DTB (159,745 bytes), modules archive (31,000,139 bytes), final kernel config and driver/symbol reports.
- It contains no boot.img, vendor_boot.img, or dtbo.img; it remains compile-only.
- The final config selects CONFIG_SEC_M52XQ_PROJECT=y, CONFIG_ARCH_YUPIK=y, and CONFIG_MACH_M52XQ_EUR_OPEN=y.
- The intended device firmware context supplied by the user is EGY/OJM. The selected EUR_OPEN project flag is therefore not yet demonstrated to represent the user's EGY configuration. The previously compared stock R05 EUR and CIS overlay source files are identical, but that does not establish EGY/OJM equivalence. Do not label this build EGY-validated or package a regional DT overlay on this assumption.
- Before packaging, identify the exact EGY/OJM boot-chain and regional DT selection contract, then either select a source-supported, verified regional target or keep the native-DTB build explicitly unassigned to a regional overlay. Do not invent a MACH_M52XQ_EGY symbol.

The successful #93 build still provides useful compile evidence for the candidate kernel, native M52 DTB, modules and isolated MUIC common/switch objects. It does not establish bootability, regional correctness, One UI 8 compatibility, or hardware operation.


### Run #94 validation result (2026-12-20)

Actions run #94 completed successfully:
https://github.com/AmgadDean/NTR/actions/runs/50638591175

- Branch: `upgrade/linux-6.6-android16-m52xq`
- Head commit: `67dafefdda53a976c0cf0587af6cb0bb495f1162`
- Job: `build` (ID `156253356580`), conclusion: success.
- All workflow steps completed, including checkout of the pinned SM7325 Linux 6.6 source, application and validation of the M52 R05 DTS corrections, isolated MUIC provider staging, enforcing configuration, driver readiness audit, kernel Image and M52 DTB compilation, and artifact upload.
- Artifact: `m52xq-linux-6.6-compile-only`, ID `17372650894`, size 62,869,212 bytes, SHA-256 `24ca6fd0afe9f67d6673961e74b399c0fd6c61c9512e34bc594989291e52edf5`.

This repeats the compile-only validation boundary: it does not establish bootability, EGY/OJM regional correctness, One UI 8 compatibility, peripheral runtime operation, or a safe flash package. The artifact is not a boot.img, vendor_boot.img or DTBO package. No hardware test was performed.

### Stock M52 boot/vendor_boot image inspection (2026-12-21)

The user supplied the LZ4-compressed stock reference images `boot.img.lz4` and `vendor_boot.img.lz4` from the `M526BRXXU4CXD1` firmware family. Both decompress to 96 MiB padded Android images. Their Samsung trailers agree on build `M526BRXXU4CXD1` and target string `SM-M526BR_EUR_XX_QKEY0`; the vendor_boot trailer timestamp is 2024-04-12 11:56:48 and the boot trailer timestamp is 2024-04-12 11:56:00. These trailers do not explicitly identify EGY/OJM, so the images are a matching M52 reference pair but not proof of the user's active EGY regional boot chain.

**vendor_boot structure verified**
- Android vendor boot header version 3; page size 4096; header size 2112 bytes.
- Monolithic vendor ramdisk size 708,679 bytes, beginning at image offset 4096. No v4 vendor ramdisk table is present.
- DTB size field 466,624 bytes; FDT totalsize 466,451 bytes; DTB begins at image offset 716,800 (page-aligned after the vendor ramdisk).
- DTB is a Qualcomm Yupik base tree (`Qualcomm Technologies, Inc. Yupik SoC`, compatible `qcom,yupik`), not the standalone M52 R05 overlay.
- Vendor ramdisk is gzip-compressed and expands to 3,627,008 bytes; its CPIO inventory contains 61 entries, including `first_stage_ramdisk/fstab.qcom` and `lib/modules/5.4-gki/` modules. The embedded module family and ramdisk are stock Linux 5.4-era components, not compatible evidence for the experimental 6.6 modules.
- Decompressed vendor_boot SHA-256: `93476cfae2b94c63fbbf6336f8afaf9b3b4d73794fd3bfdd97e209a4f177601f`.
- Decompressed boot SHA-256: `b1966119a97168132efa62ad48d220821507cedf286d50e2bc8b7177320450ec`.

**Boot-chain consequence**
The inspected reference pair establishes that this firmware family places a Yupik base DTB inside vendor_boot v3. The previously inspected `dtbo.img` contains the separate M52 board overlays. This supports the stock layout hypothesis for this reference firmware, but does not establish the active partition selection or exact EGY/OJM regional mapping on the user's installed One UI 8 port. The stock R05 overlay still cannot be applied to the current Linux 6.6 candidate base because 131 of its 147 required external symbols are absent.

Do not replace the vendor_boot DTB with the current native Linux 6.6 DTB, do not package the compile-only Image into boot.img, and do not reuse the stock 5.4-gki modules/ramdisk with Linux 6.6. The next packaging gate is to verify the intended installed firmware's partition metadata/active DTBO selection and regional identity, then reconcile the native-DTB bootloader handoff and vendor ramdisk/module/firmware contents. The Novatek firmware dependency and the existing Synaptics firmware staging mismatch also remain unresolved.

No image was repacked, no DTBO was generated, and nothing was flashed. Linux 6.6 remains compile-only and not approved for flashing.

### Live device boot-chain identity supplied by user (2026-12-21)

The user supplied live `getprop`, `/proc/cmdline`, and `/dev/block/by-name` output from the running M52:
- System fingerprint: `samsung/r0qxxx/r0q:16/BP2A.250605.031.A3/S901EXXSEGZH4:user/release-keys` (S22-family system identity).
- Vendor and bootimage fingerprints: `samsung/m52xqxx/m52xq:11/RP1A.200720.012/M526BRXXS7CYE1:user/release-keys` (M52 vendor identity).
- Bootloader cmdline identity: `androidboot.bootloader=M526BRXXU4CXD1`; `androidboot.em.model=SM-M526BR`; `androidboot.revision=5`; `androidboot.sales_code=EGY`; `androidboot.carrierid=MID`.
- Live cmdline reports `androidboot.dtbo_idx=2` and `androidboot.dtb_idx=0`.
- By-name links exist for `boot` (`/dev/block/sda19`), `vendor_boot` (`/dev/block/sda21`), `dtbo` (`/dev/block/sda22`), `vbmeta` (`/dev/block/sde19`), `vbmeta_system` (`/dev/block/sda24`), and `super` (`/dev/block/sda26`).

This confirms a hybrid runtime identity: Android 16 S22-family system fingerprint with M52 vendor fingerprint, M52 model/bootloader identity and EGY sales code. It does not prove that the uploaded stock reference boot/vendor_boot/dtbo images are the exact images currently installed.

**DTBO selection discrepancy requiring verification:** the previously inspected reference `dtbo.img` table has entry 0 = R05, entry 1 = R02, entry 2 = R01, entry 3 = R03, entry 4 = R00/default. The live cmdline says `androidboot.dtbo_idx=2`, while also reporting hardware revision 5. Do not assume this index directly selects the corresponding table entry without checking the actual installed DTBO and the running flattened device tree; if it is a direct table index, it would point to the R01 entry rather than R05. This discrepancy blocks regional/overlay claims and DTB packaging.

Next evidence required: read-only dumps of the currently installed `boot`, `vendor_boot`, and `dtbo` partitions (or equivalent exact images), plus the live device-tree model/compatible. Compare those against the uploaded stock reference images before any packaging decision. No partition writes or flashing are authorized by this audit.


### Live installed boot-chain dump audit (2026-12-22)

The user supplied fresh read-only dumps named `boot.img`, `vendor_boot.img`, and `dtbo.img`. These are treated as the installed partition dumps, distinct from the earlier stock-reference images. SHA-256 values:

- `boot.img`: `c2ffe023fecd7f6e5851191179382ea45967e764d48064370deaffd176c918da`
- `vendor_boot.img`: `be0af355520d75f6939ce61d4b5019bc61d9aa05c0c20e9d5f931169acac2d3b`
- `dtbo.img`: `bbae892fd52edef9707185ad2e10826dab3d358b0390e1238177c88496238932`

**Installed boot image**

- Android boot header version 3; kernel size 50,006,528 bytes; ramdisk size 722,591 bytes.
- Embedded kernel identifies as `5.4.302-NovaKernel-android11-2-d5202b7a7-m52xq`.
- Samsung trailer identifies build `M526BXXS4CWL2`, target `SM-M526B_SWA_INS_QKEY1`, timestamp `20231227191026`.
- The trailer does not say EGY or SM-M526BR. It may be inherited from the base image used to package the custom kernel; it is not, by itself, proof of the active CSC. However, this differs from the user's reported M52BR EGY/OJM identity and must remain a provenance warning until compared with the original installed image or a known exact EGY package.

**Installed vendor_boot**

- Header version 3; page size 4096; header size 2112; vendor ramdisk size 8,387,049 bytes; DTB size 469,954 bytes.
- The embedded base FDT identifies as `qcom,yupik` and has 3,172 nodes and 1,453 symbols.
- The ramdisk is gzip-compressed. Its module vermagic is reported as the matching Linux 5.4.302 NovaKernel family; this is consistent with the kernel in the supplied boot image, not with the Linux 6.6 candidate.

**Installed DTBO and active selection**

- Qualcomm DT table is valid; table contains five overlays.
- The model strings, in table order, identify board IDs: index 0 = 01, index 1 = 03, index 2 = 05, index 3 = 02, index 4 = 00/default.
- The user's live cmdline reported `androidboot.dtbo_idx=2` and `androidboot.revision=5`. For this newly supplied DTBO, index 2 is explicitly the R05 overlay. This resolves the earlier apparent index/revision mismatch seen in the different reference DTBO; do not carry forward the old table-order assumption.
- R05 overlay has 147 external fixup symbols. All 147 exist in the supplied live vendor_boot Yupik base DTB: **zero unresolved symbols**. The live Yupik base is structurally compatible with this R05 overlay at the symbol/fixup level.
- The R05 overlay includes the M52 Novatek node (`novatek,NVT-ts`) and Synaptics node (`synaptics,synaptics_ts`). This is overlay content, not proof both drivers are active simultaneously; the overlay's selector and status fragments must be interpreted together with the final merged live FDT before changing the Linux 6.6 touch configuration.
- The uploaded DTBO has no Samsung trailer in its inspected table/tail region, so this binary alone does not certify EGY/OJM provenance.

**Critical comparison against the Linux 6.6 artifact #94**

The actual #94 artifact (Actions run `50638591175`, artifact ID `17372650894`) was downloaded and inspected. Its native M52 DTB is 159,745 bytes, has 942 nodes and 627 symbols, and identifies as `samsung,m52xq`, `qcom,sm7325`, `qcom,sc7280`. Its M52 Novatek node and S6E3HAB panel node are present.

The R05 overlay requires 147 external symbols:
- Against the **live Yupik base DTB**, all 147 resolve.
- Against the **Linux 6.6 candidate native DTB**, 131 are missing.

This distinction is essential. The previous statement that the stock R05 overlay is incompatible remains true for the candidate's current native SC7280-derived DTB, but it is not true for the actual installed Yupik base DTB. The supplied live boot chain proves the stock R05 overlay was designed to apply to the Yupik base structure. Do not try to force those missing labels into the candidate native DTB with dummy aliases.

**Engineering decision**

The next device-tree work must compare the live Yupik base plus selected R05 overlay with the Linux 6.6 candidate's required nodes, driver bindings, clocks, regulators, GPIOs, interrupts and memory reservations. Two technically distinct routes remain:

1. Preserve the Yupik base + R05 overlay DT contract and determine whether the Linux 6.6 kernel can support that full Yupik device tree and its Samsung board data. This has the closest match to the observed installed boot chain but requires a substantial SoC/DTS and driver compatibility audit.
2. Continue with the candidate native SM7325/SC7280-derived DTB only if the bootloader/Android handoff can be deliberately changed to use it and all required M52 hardware data is migrated. This is not a drop-in replacement for the current Yupik DTBO chain.

Do not generate a replacement DTBO or repack boot/vendor_boot until the chosen route is proven. The #94 artifact remains compile-only. No image was modified, repacked, or flashed.

**Regional provenance remains unresolved:** the installed boot image trailer says `M526BXXS4CWL2 / SM-M526B_SWA_INS_QKEY1`, whereas the user's reported runtime bootloader and CSC identity is M526BR / EGY / OJM. The vendor_boot and DTBO dumps do not provide an EGY-specific signed provenance marker. Do not label this exact boot chain EGY-validated yet.


### Linux 6.6 candidate versus live Yupik SoC contract (2026-12-22)

A source-level check was made after the live boot-chain dump showed that the active vendor_boot base DTB is `qcom,yupik`.

Candidate source observations (pinned repository `Project-Kernel-Panic/android_kernel_samsung_sm7325-6.6`, branch `wip-dev`):
- `arch/arm64/boot/dts/qcom/sm7325.dtsi` includes `sc7280.dtsi` and declares the root compatible as `qcom,sm7325`, `qcom,sc7280`.
- The candidate QCOM DTS Makefile does not list a Yupik base DTB target.
- `arch/arm64/boot/dts/qcom/yupik.dtsi` is absent at the pinned branch path.
- The compiled M52 native DTB root is `samsung,m52xq`, `qcom,sm7325`, `qcom,sc7280`, while the installed vendor_boot base root is `qcom,yupik`.

The live Yupik base has 3,172 nodes and 1,453 symbols, and it resolves all 147 R05 overlay external fixups. The candidate native M52 DTB has 942 nodes and 627 symbols and cannot accept that overlay. This is not only a missing-label issue: the two trees expose different SoC-level compatible namespaces and hardware topology.

**Required before selecting route 1 (reuse Yupik base + R05 overlay):** audit every live Yupik compatible against the pinned 6.6 driver's OF match tables, clock/reset providers, pinctrl, interconnect, regulators, PMIC, UFS, display, GPU, audio, USB, thermal, camera, and reserved-memory consumers. A compatible name or a successful DTB parse is not proof that the 6.6 kernel has a matching provider. In particular, do not assume that including `sc7280.dtsi` supplies Samsung Yupik-specific providers.

**Required before selecting route 2 (native SM7325/SC7280-derived M52 DTB):** prove the bootloader handoff can consume that native tree, and migrate/validate all required M52 board-specific nodes and memory reservations without relying on the stock Yupik overlay.

No source code or workflow was changed by this source-level check. No boot package or DTBO was generated. The candidate remains compile-only and not approved for flashing.


### Exported merged running device tree inspection (2026-12-22)

The user supplied `running-live.dtb`, exported from the running device's merged device tree. The file is a valid FDT v17 blob, 737,783 bytes, SHA-256 `766cb62b8da031daa390599c17ef2c4500aa7057b331fdc99d5b6e660fc37cde`. It parses into 3,882 nodes.

**Live root and board selection**
- Root model: `Samsung M52XQ PROJECT (board-id,05)`.
- Root compatible: `qcom,yupik-idp`, `qcom,yupik`, `qcom,idp`.
- `qcom,board-id = <0x22 0x5>`.
- `/chosen` bootargs include `androidboot.dtbo_idx=2`, `androidboot.revision=5`, `androidboot.sales_code=EGY`, `androidboot.carrierid=MID`, `androidboot.em.model=SM-M526BR`, and `androidboot.bootloader=M526BRXXU4CXD1`.
- This confirms the exported merged tree is for M52XQ board revision R05 and carries the user's EGY/M526BR boot identity. It does not independently prove the boot image trailer's regional provenance.

**Critical active touchscreen correction**
- `/soc/i2c@a94000/touchscreen@4b` is `compatible = "synaptics,synaptics_ts"`, `reg = <0x4b>`, `status = "ok"`.
- The active node includes Samsung SEC touch properties and firmware names `tsp_synaptics/s3908_m52xq_sdc.bin` and `tsp_synaptics/s3908_m52xq_boe.bin`.
- `/soc/i2c@a94000/novatek@62` is `compatible = "novatek,NVT-ts"`, `reg = <0x62>`, but `status = "disabled"`.
- The STM node at 0x49 is not active in the exported tree.
- Therefore the prior Linux 6.6 script's "disable Synaptics / enable Novatek" assumption is contradicted by the actual merged live FDT. Do not bind or enable the Novatek driver as the active touchscreen on the basis of the R05 overlay fragment alone. The build DTS correction has been changed to keep Synaptics enabled and STM/Novatek disabled, matching the observed merged tree. The NT36xxx object may remain an isolated compile test, but it is not active touch support.

**Critical active display correction**
- `/soc/qcom,dsi-display-primary` points to `ss_dsi_panel_SW83109_BF067XMM_FHD` as `qcom,dsi-default-panel`.
- The selected panel label is `ss_dsi_panel_SW83109_BF067XMM_FHD`, panel type `dsi_cmd_mode`.
- The candidate's previously compile-checked `panel-samsung-s6e3fc3.c` / S6E3HAB AMB667AN01 path is not the selected panel identified by the live tree. Compile success for that different panel is not M52 live-display support.
- A candidate source search for `SW83109 BF067XMM` returned no exact driver match. Treat the active display path as blocked until the exact panel driver and its power/DSI/TE/reset integration are identified and audited.

**Other live board evidence**
- SM5714 MFD node `siliconmitus,sm5714mfd` at I2C address 0x49 is enabled.
- SM5714 USB-PD node is enabled.
- Samsung SEC battery node is enabled and references the SM5714 charger/fuel-gauge names.
- The live tree contains the Yupik UFS host/PHY and extensive thermal zones. These observations identify live nodes only; they do not prove Linux 6.6 provider/API compatibility or safe charging/thermal operation.

**Build-gate consequence**
- The DTS script and workflow now mirror the observed active Synaptics node and keep STM/Novatek disabled.
- The readiness report no longer treats NT36xxx compile coverage as active touch support.
- The workflow labels S6E3FC3 as alternate-panel compile coverage and explicitly reports the active SW83109 display path as unverified.
- This is an evidence-driven correction. No image was packaged or flashed. Linux 6.6 remains compile-only and not approved for device flashing.


### SW83109 active display driver source discovery (2026-12-22)

The exact stock panel source has now been located in `AmgadDean/m52-ost`, branch `sep-15/stock`:

- Driver: `techpack/display/msm/samsung/SW83109_BF067XMM/ss_dsi_panel_SW83109_BF067XMM.c`
  - blob SHA: `455bdd4f52ea7522caa35d9145735365d07764c3`
  - 30,845 bytes
- Panel header: `ss_dsi_panel_SW83109_BF067XMM.h`
  - blob SHA: `05bdf794811fffda017743305be6855a924fe8e1`
  - 88,850 bytes
- MDNIE header: `ss_dsi_mdnie_SW83109_BF067XMM.h`
  - blob SHA: `9218bcb722b48542491c150a77b1511d8ee9c960`
  - 313,827 bytes
- Kconfig:
  `config PANEL_SW83109_BF067XMM_FHD`, depends on `DISPLAY_SAMSUNG`, described as SiliconWorks 83109 LDI, 1080x2400, M52XQ revision 02.

**Porting compatibility finding**
- This is not a standalone upstream DRM panel driver. It is written against Samsung's vendor display framework and types, including `struct samsung_display_driver_data`, `ss_get_cmds()`, `ss_panel_data_read()`, Samsung panel function callbacks, Samsung MDNIE, VRR, HBM/ACL/LPM and panel attachment helpers.
- Its Kconfig depends on `DISPLAY_SAMSUNG`.
- The pinned Linux 6.6 candidate has no `techpack/display/msm/samsung` directory and no Samsung `DISPLAY_SAMSUNG` framework. It contains the upstream-style `drivers/gpu/drm/msm` stack instead.
- Therefore copying only this panel C file and headers into the candidate would not be a valid port; it would leave a large unresolved framework/API dependency and cannot be made bootable by a simple Kconfig toggle.
- The already compiled `panel-samsung-s6e3fc3.c` is a separate upstream-style driver and does not match the live SW83109 panel.

**Next decision gate**
1. Audit the stock Samsung display framework's dependency closure and determine whether a minimal SW83109 port can be implemented against the candidate's DRM/MIPI-DSI APIs.
2. Compare the live display-controller, DSI host/PHY, clocks, regulators, reset/TE GPIOs, mode timings, and panel command sequences before implementation.
3. Keep the active display path blocked until the port compiles, DT binding is correct, and display initialization can be tested on hardware.

No panel driver has been copied or adapted, no display config has been enabled, and no bootable artifact has been produced.


### SW83109 panel command and timing audit (R05 stock reference)

The exact R05 stock device-tree source was inspected at:
`AmgadDean/m52-ost/arch/arm64/boot/dts/samsung/m52/m52xq/m52xq_swa_ins_w00_r05.dts`
(blob SHA `24222e56d59f9fbd180a728e4696b112a0edcc64`). It contains the `ss_dsi_panel_SW83109_BF067XMM_FHD` profile. This is a stronger board/revision-specific reference than borrowing the similarly named S6E3HAB profile.

**R05 profile facts extracted from that source**
- Panel type: DSI command mode; 4 active data lanes; 24 bpp (RGB888); lane map 0123.
- Active resolution: 1080 x 2400 (`0x438 x 0x960`).
- The profile defines 120 Hz and 60 Hz timing modes. The 120 Hz mode uses H front/back/pulse values 60/60/4 and V front/back/pulse values 40/20/4; the 60 Hz mode uses 80/88/84 and 16/2/2. The panel clock property is 0x420abd00 in both profiles.
- DSC is enabled: DSC 1.1, 8 bits/component, 8 bits/pixel, block prediction, 540-pixel slices, 60-line slice height and two slices per packet. The panel node also has `qcom,mdss-dsc-encoders = <2>`, but each timing's `qcom,display-topology = <1 1 1>` requests one DPU DSC block; these properties must not be conflated.
- TE synchronization is enabled and uses the TE pin. Stock overlay maps panel reset to TLMM GPIO 44 and TE to GPIO 80. Panel brightness is DCS-controlled, range 1..486, default 255.
- The R05 profile contains long panel-specific on/off and timing-switch command payloads in the DT overlay; it is not a generic DCS sleep-out/display-on sequence. It also contains panel read commands for manufacture IDs, module information, DDI ID and cell ID, plus vendor brightness/ACL/VRR/LPM commands.
- The profile marks the panel vendor BOE and display model SW83109. The source defines panel supply entries and a `vddio` supply reference in the display-controller overlay; regulator mapping still needs to be reconciled against the merged live tree and candidate regulator providers before porting.

**Driver behavior extracted from the stock C file**
- `SW83109_BF067XMM_FHD_init()` registers Samsung-specific callbacks for panel attach, revision/module/DDI reads, brightness packet construction, gamma mode 2, ACL, VRR/HBM, LPM brightness, FFC and self-display/MDNIE.
- The VRR callback mutates panel command payloads for 60 Hz versus 120 Hz. Brightness callbacks alter gamma values based on brightness and temperature, and ACL callbacks alter command payloads.
- The on-post callback reads module/manufacture/DDI/MDNIE/cell/OCTA information and invokes self-display operations. These are not prerequisites for a minimal first-light DRM panel driver, but the base initialization, reset/TE behavior, DSC configuration and display-on sequence are.
- The stock C file does not itself contain the full panel initialization sequence; the vendor DT profile supplies the command arrays. Both pieces must be interpreted together.

**Linux 6.6 port implications**
1. A first-light port must reproduce the R05 command-mode link, exact reset timing, TE behavior, DSC PPS/encoder parameters, 120 Hz/60 Hz mode timings, and the matching panel command sequence using the candidate DSI host/DSC interfaces. A plain `mipi_dsi_dcs_exit_sleep_mode()` plus `display_on()` is not a substitute for the stock vendor sequence.
2. Do not transplant Samsung's 313 KB MDNIE tuning header or self-display feature into the initial driver. Keep MDNIE, HBM fingerprint coordination, VRR switching, LPM and self-display out of scope until a stable base mode is working.
3. The stock R05 reset/TE GPIO numbers are SoC TLMM identifiers in the vendor overlay, not automatically portable Linux GPIO numbers. Resolve them through the native candidate DTS and GPIO controller before using them.
4. The candidate's compiled S6E3FC3/S6E3HAB panel driver remains unrelated to this active panel and must not be used as a fallback binding.

**Status:** the R05 mode/command profile and stock feature hooks are now inventoried, but no Linux 6.6 DRM adaptation has been written or compiled. The active panel remains a hard bring-up blocker. Next implementation work should inspect the candidate DSI host's DSC and command-mode capabilities and compare the R05 panel supply/host topology to the live merged FDT. No panel code or DTS binding has been changed.


### Candidate Qualcomm DSI/DSC capability check

The pinned Linux 6.6 candidate is not missing all relevant DSI infrastructure. Its `drivers/gpu/drm/msm/dsi/dsi_host.c` includes DRM DSC helpers, stores a `drm_dsc_config`, has command-mode and video-mode paths, and adjusts command-mode stream word count for DSC. The DSI manager checks DSC configuration, and the host exposes DSC configuration to the MSM display stack. Therefore a proper DRM panel adaptation is technically plausible without importing the Samsung display techpack wholesale.

However, a concrete incompatibility was found in the candidate's command-mode DSC implementation: its own code comment states that the command-mode write word count assumes `slice_per_pkt = 1` and explicitly leaves support for other values as a TODO. The M52 R05 SW83109 stock profile specifies `qcom,mdss-dsc-slice-per-pkt = <2>`, two DSC encoders, and 540-pixel slice width. Do not silently translate this to one slice per packet or assume the host's DSC support is already compatible. The panel/host path needs an intentional implementation for the stock two-slice packet arrangement, plus verification of the DSC PPS and encoder topology.

The current candidate M52 DTS still binds `panel@0` to `samsung,s6e3hab-amb667an01`; it has reset GPIO 44, vddio L18B 1.8 V, four data lanes and the DSI endpoint. Those board resources are useful starting references, but the compatible is wrong for the active SW83109 panel and must not be treated as a completed panel binding. The R05 stock profile separately maps TE to GPIO 80; the candidate DTS panel node currently does not declare a TE GPIO. A port must reconcile the TE interrupt/pinctrl and reset polarity/timing with the live merged FDT and candidate GPIO bindings.

**Updated blocker:** candidate DSI command mode and DSC plumbing exist, but the stock SW83109's two-slice-per-packet DSC requirement is not supported by the candidate's current command-mode word-count calculation. Panel port remains blocked pending a deliberate host/DSC adaptation and mode/PPS validation. No candidate DSI host code or panel DTS has been modified.


### SW83109 BF067XMM active-panel source and mode audit (R05)

The exact M52 stock R05 DTS has now been inspected at `arch/arm64/boot/dts/samsung/m52/m52xq/m52xq_swa_ins_w00_r05.dts` (blob `24222e56d59f9fbd180a728e4696b112a0edcc64`). It defines `ss_dsi_panel_SW83109_BF067XMM_FHD` and a matching display label. This agrees with the uploaded live merged FDT, which selected the SW83109 panel; the unrelated S6E3HAB panel must not be used as the M52 active-panel substitute.

**Panel interface and physical resources in the stock R05 overlay**

- DSI command mode, 24-bit RGB888, four data lanes (lane map 0-1-2-3), virtual channel 0.
- TE is enabled and sourced from the TE pin; DCS TE command is enabled. Update commands use DCS memory-write start `0x2c` and continue `0x3c`.
- Reset sequence is low for 10 ms, then high for 10 ms (stock property `<0 10 1 10>`); the display node references the panel reset GPIO and TE GPIO through Samsung pinctrl states.
- DCS backlight control, minimum level 1, maximum 486 (`0x1e6`), default 255.
- ULPS and ESD checking are enabled in stock. ESD uses IRQ checking with separate falling/rising edge trigger definitions; this requires matching interrupt wiring and cannot be copied as a generic DRM property.
- Stock panel metadata identifies BOE as panel vendor and SW83109 as display model. The stock source also uses Samsung-specific gamma-mode-2, LPM, VRR-based brightness, panel revision, factory-swap and Samsung self-display hooks.

**Stock display modes**

- 1080 x 2400 at 120 Hz: horizontal sync/back/front = 4/60/60; vertical sync/back/front = 4/20/40; DSI pixel clock property = 0x420abd00; DSC enabled, 8 bpp, 8 bpc, 540-pixel slices, 60-line slice height, two DSC encoders, DSC 1.1.
- 1080 x 2400 at 60 Hz: horizontal sync/back/front = 84/88/80; vertical sync/back/front = 2/2/16; same stock clock and PHY timing property; DSC remains enabled with the same 8 bpp / 8 bpc and slice geometry.
- These are stock Qualcomm MSM timing declarations. They are not yet translated into Linux 6.6 DRM display modes, and the DSI host's DSC support, lane rate, clocking and porch semantics still need validation against the candidate host driver.

**Porting implication**

The stock SW83109 panel implementation is not just a generic DSI command list. It expects Samsung display-driver callbacks for revision and DDI reads, brightness packet assembly, ACL, HBM, VRR/FFC, LPM and Samsung MDNIE/self-display. The initial Linux 6.6 port should be scoped to a minimal, correctly powered DRM/MIPI-DSI panel driver with exact panel identification, reset/TE resources, mode timings, DSC parameters, on/off sequences and brightness handling. Advanced Samsung-only features must remain disabled until their semantics are ported and tested. The existing stock C/header files cannot be compiled directly against the candidate because its Samsung MSM display framework is absent.

**Evidence and remaining gates**

- Stock R05 DTS source: `AmgadDean/m52-ost`, branch `sep-15/stock`, file above; blob SHA recorded above.
- Panel C source SHA: `455bdd4f52ea7522caa35d9145735365d07764c3`; panel header SHA: `05bdf794811fffda017743305be6855a924fe8e1`.
- Stock panel Kconfig selects `PANEL_SW83109_BF067XMM_FHD` only under `DISPLAY_SAMSUNG`, confirming the original dependency on Samsung's display framework.
- No SW83109 Linux 6.6 DRM driver has been written, copied, enabled or compiled. The earlier S6E3FC3 compile is unrelated and does not count as M52 active-panel support.
- Display readiness remains **blocked**. Do not enable the panel, generate a flashable image, or flash this branch until a minimal SW83109 driver is implemented, built, reviewed against the live FDT and tested on hardware with a verified recovery path.


### Candidate Linux 6.6 DSI host: command-mode DSC capability check

A source-level review of the pinned candidate's `drivers/gpu/drm/msm/dsi/dsi_host.c` found a real command-mode DSC path, not merely video-mode compression:

- The host's timing setup calls `dsi_update_dsc_timing(..., true)` for command mode and configures the command stream using the DSC slice chunk size.
- The command-mode compression registers are programmed as DCS long-write packets.
- The host checks that picture width and height are exact multiples of configured DSC slice width and height.
- For the stock M52 SW83109 geometry, 1080 / 540 = 2 slices and 2400 / 60 = 40 slice rows, so the basic geometry passes the host's divisibility constraints.
- The host currently supports `slice_per_pkt = 1`; the stock M52 panel declares `slice_per_pkt = 2` and has two 540-pixel slices across the 1080-pixel line. Its `qcom,display-topology = <1 1 1>` requests one DPU DSC block, despite a separate `qcom,mdss-dsc-encoders = <2>` property. The packetization mismatch remains unresolved, and PPS generation, slice chunk size, panel-side DSC enable commands and DPU configuration still require an end-to-end match.

**Decision:** Linux 6.6's MSM DSI host has promising command-mode DSC machinery, so replacing the whole host is not immediately necessary. This is not yet proof that the SM7325 DPU/DSI combination can drive this panel with the stock DSC 1.1 profile. Before writing the panel driver, audit the candidate DPU DSC encoder path, the exact stock DSC parameters/PPS, and the candidate's panel-to-host DSC configuration API. Keep display readiness blocked until that chain is compiled and tested.

### Candidate SM7325 DPU DSC resource mismatch (2026-12-22)

The DPU side of the active SW83109 DSC path has now been audited at the pinned Linux 6.6 source commit `b678a42d44e2d575b7fab550ba3d8bd04092c61f`.

**Confirmed candidate hardware catalog and code path**

- `dpu_kms.c` maps both `qcom,sc7280-dpu` and `qcom,sm7325-dpu` to `dpu_sc7280_cfg`.
- `catalog/dpu_7_2_sc7280.h` explicitly comments that SC7280 has only one DSC hard slice encoder and declares only `DSC_0` in `sc7280_dsc[]` (DCE 0_0, DSC hardware revision 1.2).
- The generic DPU encoder topology code in `dpu_encoder_get_topology()` unconditionally requests `topology.num_dsc = 2` whenever a DRM DSC config is present; it also reserves two layer mixers and one interface.
- `dpu_rm.c::_dpu_rm_reserve_dsc()` iterates over the requested DSC resources and returns `-EIO` when a requested catalog block is absent. With the SC7280/SM7325 catalog, the second requested block (`DSC_1`) is absent.
- `dpu_encoder_prep_dsc()` is explicitly written for the two-mixer/two-encoder topology and requires both DSC and ping-pong handles before programming either pipe.
- The DSI host accepts only 8 bpc and configures rate-control parameters using `DRM_DSC_1_1_PRE_SCR`; this is broadly aligned with the stock panel's 8 bpc / DSC 1.1 profile, but does not resolve the DPU resource mismatch.

**Impact for M52 SW83109**

The stock R05 timing nodes use `qcom,display-topology = <1 1 1>` (one layer mixer, one DPU DSC block, one interface), while also carrying a separate `qcom,mdss-dsc-encoders = <2>` panel property. The stock `dsi_panel_get_max_res_count()` parser derives the DPU DSC reservation count from the second `display-topology` cell; it does not read `mdss-dsc-encoders`. The candidate SM7325 catalog's single DSC block therefore matches the stock topology, but the candidate Linux 6.6 DPU encoder code unconditionally requests two DSC blocks for any DSC mode. Resource reservation consequently fails on missing `DSC_1`. This is a concrete DPU software-topology blocker, not evidence that the silicon lacks the single DSC block the stock topology uses.

Do not work around this by changing the stock panel's encoder count, disabling DSC, binding the unrelated S6E3FC3 panel, or silently altering slice geometry. Those would change the hardware contract and could produce a blank display or unstable DPU programming.

**Required next investigation**

1. Verify the actual M52 SM7325 DPU hardware's DSC engine topology from authoritative Qualcomm/Samsung hardware descriptions or the matching stock display driver and register programming. Distinguish panel-side DSC encoder count from SoC DPU hard-slice encoder count.
2. Determine whether the hardware can drive the stock two-slice stream with one DPU DSC engine, and whether the Linux 6.6 DPU encoder/CTL/PP topology can safely support a one-DSC path. The current code cannot be assumed to do so.
3. Only after proving the hardware topology, implement an isolated DPU topology change and add a compile/configuration test that verifies DSC resource reservation and programming for the M52 mode.
4. Keep SW83109 display readiness blocked until the DPU and DSI paths are reconciled and the panel is tested on hardware.

No DPU code, panel driver, or active display DTS binding was changed in this audit. Build #110 remains compile-only; its successful compile does not exercise DPU DSC resource allocation at runtime.

### Correction: SW83109 DSC topology cross-check against stock SDE parser (2026-12-22)

A deeper cross-check of the exact SW83109 R05 timing nodes against the stock Samsung/Qualcomm SDE parser resolves an ambiguity in the panel metadata:

- Both SW83109 timing nodes use `qcom,display-topology = <1 1 1>`. In the stock SDE topology parser (`techpack/display/msm/dsi/dsi_panel.c:dsi_panel_get_max_res_count()`), the second cell is used as the DSC resource count when compression mode is DSC. Thus the stock DPU topology requests **one** DSC block, one layer mixer and one interface.
- The same panel node also carries `qcom,mdss-dsc-encoders = <2>`, but the inspected stock `dsi_panel.c` parser does not read that property when determining DPU resource counts. Do not interpret that field alone as proof that the DPU reserves two hardware DSC blocks.
- The SW83109 timing itself specifies DSC 1.1, 8 bpc, 8 bpp, slice width 540, slice height 60, and `qcom,mdss-dsc-slice-per-pkt = <2>`. The 1080-pixel line therefore contains two slices, sent two per packet.
- The candidate SC7280/SM7325 DPU catalog's single DSC block is consistent with the stock topology's one-block request. The mismatch is in the candidate Linux 6.6 DPU software: its generic DSC topology path hardcodes two DSC blocks and its preparation routine expects two DSC/ping-pong handles. It must be adapted and validated for the stock one-block topology before panel enablement.
- Independently, the candidate DSI host currently documents `slice_per_pkt = 1` only, whereas the SW83109 stock timing requires 2. This remains a separate host packetization blocker and must be fixed or otherwise proven compatible; do not change the panel value to 1 as a shortcut.

This correction supersedes any earlier wording in this audit that treated the stock SW83109 `mdss-dsc-encoders = <2>` property as the DPU's reserved DSC block count. The source-level DPU/DSI mismatch remains real, but the required stock DPU resource count is one, not two. No driver or DTS code was changed by this audit correction.


### Build #110 compile milestone and readiness-report correction (2026-12-22)

Workflow run #110 completed successfully on commit `1073973335a20f395b4943feca3eac6d15eed14a`:
https://github.com/AmgadDean/NTR/actions/runs/51160420135

- M52 R05 DTS correction step passed, including the live Synaptics node selection.
- Enforcing configuration preparation passed.
- The kernel `Image`, M52 DTB and modules installation completed.
- The asserted Synaptics, battery/charging, fingerprint, MUIC-common and alternate S6E3FC3 objects were present.
- Compile-only artifact ID: `17591639193`; SHA-256: `5e4d82197d01fa934f1068f7243d447bf728d47e4343b3c60f93527025b2fa40`.

**Scope correction:** the run's previous summary wording could be read as saying a required display driver was ready. The S6E3FC3 object is only an alternate-panel compile check; it is not the active SW83109 panel. The workflow was corrected in commit `fbdc85a28740aea1cee34ae8b5c7eb74e2f73def` to report peripheral compile coverage separately and explicitly retain the SW83109 display and SM5714 MUIC blockers. This is a reporting correction, not a new display implementation.

### Additional SC7280/SM7325 DPU DSC routing constraints

A follow-up inspection of the pinned candidate's DPU ping-pong catalog and hardware operations adds two constraints to the previously identified one-DSC topology mismatch:

- The SC7280 ping-pong sub-block definition contains only the dither sub-block. Its ping-pong instances advertise `BIT(DPU_PINGPONG_DITHER)`, not `DPU_PINGPONG_DSC`.
- The SC7280 DPU DSC catalog entry advertises DSC revision 1.2 and native 4:2:x support, but not `DPU_DSC_OUTPUT_CTRL`. Consequently, the generic DSC block does not expose the optional ping-pong bind operation for this catalog, and the ping-pong driver does not install its optional DSC setup/enable callbacks.
- The stock Samsung SDE encoder resource-population code also treats ping-pong DSC association as optional: it only records a ping-pong block for a DSC engine when that ping-pong block advertises the DSC feature. This supports treating the absence of a PP DSC callback as a catalog routing distinction, not by itself proof that the hardware's DSC engine is unusable.
- The candidate Linux 6.6 DPU encoder still hard-requires two ping-pong handles and two DSC handles in `dpu_encoder_prep_dsc()`, uses the two-encoder split-panel mode, and computes the per-encoder input width as half the full compressed width. That generic path does not model the stock M52 one-DPU-DSC topology.

**Decision:** do not implement a blind one-line change from two DSC blocks to one. A correct M52 path must establish the fixed DSC-to-pipeline route, the required common-mode bits, the single-engine input width/initial-line calculation, and the correct one-mixer/one-interface reservation. The stock SDE code confirms that one DSC block can be populated without a PP DSC binding, but the exact register mode and programming sequence for the M52 route still need to be derived from the matching SM7325/Samsung implementation or authoritative hardware documentation.

Source references:
- Candidate `dpu_hw_catalog.c`, blob `77d09f961d8669640e1a16506d752f4a8e7f93a4`.
- Candidate `catalog/dpu_7_2_sc7280.h`, blob `cbaca4bf2864ac0c27dd9cc04f26b6966549be4b`.
- Candidate `dpu_hw_pingpong.c`, blob `437d9e62a841b2421dfb0bdb78a49be8b506a798`.
- Candidate `dpu_encoder.c`, blob `99cccde5d2216a1cf4237cb582a4fc841c6be148`.
- Stock M52 SDE `sde_encoder.c`, blob `5e146b0a83e0001be10cc44af8f1c85b5f90b469`.

No DPU DSC, DSI host, panel driver or active display DTS code was changed. The SW83109 display remains blocked; build #110 is compile-only and is not approved for flashing.


### MIPI-DSI panel-to-host DSC API check (2026-12-23)

The candidate DRM MIPI-DSI API does expose a panel/bridge DSC configuration handoff: `struct mipi_dsi_device` contains `struct drm_dsc_config *dsc`, and the MSM DSI host copies that pointer into its host state when the DSI device attaches. A minimal DRM panel driver can therefore supply a standard DRM DSC configuration without adding a Samsung-only property to the generic MIPI-DSI API.

The candidate host then populates its DSC rate-control fields using `drm_dsc_setup_rc_params(..., DRM_DSC_1_1_PRE_SCR)`, matching the stock SW83109's DSC 1.1 / 8 bpc / 8 bpp profile class. The host still has two unresolved constraints for this panel: its command-mode packet-count/word-count calculation explicitly assumes one slice per packet, while the active stock R05 fhd120/fhd60 modes specify two; and the generic SC7280 DPU encoder path still assumes two DSC engines/ping-pong pipelines even though the catalog exposes one DSC hard block and the stock topology asks for one.

This means the generic MIPI-DSI API is not the blocker. The blockers are the concrete MSM host packetization math and the DPU's unsupported one-engine topology. The panel driver must not be written around an assumed successful attach: it should only provide the exact DSC 1.1 config after an isolated host/DPU path can pass resource reservation and packetization checks. The stock Samsung SDE code dynamically generates and transmits the PPS; the candidate Linux 6.6 path must explicitly implement/verify equivalent PPS delivery as part of the panel enable sequence rather than relying on the stock vendor command payload alone.

Evidence at pinned candidate commit `b678a42d44e2d575b7fab550ba3d8bd04092c61f`:
- `include/drm/drm_mipi_dsi.h`, blob `8bbf050fbd8e3c5f7cc68475339b04912e40fe4a`: `mipi_dsi_device.dsc` field.
- `drivers/gpu/drm/msm/dsi/dsi_host.c`, blob `f5ac0e20665f77be43dfca82b4549af84d68b27f`: host DSC handoff, command-mode packet-count logic and DSC 1.1 RC setup.
- `drivers/gpu/drm/msm/disp/dpu1/dpu_encoder.c`, blob `99cccde5d2216a1cf4237cb582a4fc841c6be148`: two-resource DSC preparation path.
- Stock M52 R05 SW83109 profile, `m52xq_swa_ins_w00_r05.dts`, blob `24222e56d59f9fbd180a728e4696b112a0edcc64`: active fhd120/fhd60 modes specify DSC 1.1, 8 bpc, 8 bpp, 540x60 slices and two slices per packet.

No code or active DTS binding was changed by this API audit. Display readiness remains BLOCKED; build #110 is compile-only and must not be flashed.


### Stock Samsung SDE single-DSC execution path audit (2026-12-23)

The matching M52 stock SDE source now provides stronger evidence for the intended one-engine topology than the catalog/parser cross-check alone.

**Stock resource population (techpack/display/msm/sde/sde_encoder.c)**
- The stock virtual encoder enumerates all DSC blocks actually reserved for the display and stores them in sde_enc->hw_dsc[]. It does not require a fixed count of two.
- For each DSC block, it separately looks up a ping-pong block associated with that DSC ID. The association is optional: hw_dsc_pp[i] is set only if the ping-pong block advertises the DSC feature; otherwise it remains NULL.
- The ordinary display ping-pong resource (hw_pp[]) is still collected independently and is required by the DSC setup routine.

**Stock DSC setup (techpack/display/msm/sde/sde_encoder_dce.c)**
- _dce_dsc_setup_helper() obtains num_dsc, num_intf and num_lm from the selected display topology.
- With the M52 stock topology <1 1 1>, the setup is the one-DSC / one-interface case: num_dsc = 1, num_intf = 1, num_lm = 1.
- The stock code therefore keeps the full ROI width for the DSC picture (dsc_pic_width = roi->w), does not set split-panel or multiplex mode, and calls sde_dsc_populate_dsc_private_params() for the full interface input width.
- It calculates initial lines using the full configured slice count. The active 1080-pixel M52 mode has two 540-pixel slices, so this path is not a one-slice-only configuration.
- _dce_dsc_setup_single() configures hw_dsc[0] against the ordinary hw_pp[0]. The extra DSC-specific ping-pong hook (hw_dsc_pp[0]) is optional and invoked only when present. The DPU control interface is updated with the single DSC block ID.

**What this establishes / does not establish**
- The M52 stock software contract is concretely one DPU DSC engine processing the full-width picture with two soft slices; it does not use a two-DSC split-panel or DSC-merge topology for this mode.
- This supports implementing a one-engine candidate DPU path with full 1080-pixel input, two 540-pixel slices, no split-panel/multiplex mode, one normal ping-pong and one interface.
- It does not prove that candidate Linux 6.6's generic DPU implementation can be changed safely by merely reducing resource counts. The exact candidate dpu_encoder_prep_dsc() and dpu_rm path still need a guarded single-engine implementation and compile/configuration checks against the catalog.
- The optional stock DSC-to-ping-pong association is not a license to invent a candidate hardware route. Preserve the candidate catalog's actual feature flags and use the ordinary PP route unless candidate register/CTL code proves otherwise.

**DSI host packetization cross-check**
- The stock dsi_panel_parse_dsc_params() explicitly accepts slice_per_pkt values 1 or 2, stores the value, computes the full picture's slice_count, then populates DSC config/private parameters. This confirms the M52 value of 2 is a supported stock mode.
- Candidate Linux 6.6 dsi_update_dsc_timing() currently sets bytes_per_pkt = slice_chunk_size and pkt_per_line = slice_count, with a source comment explicitly limiting support to one slice per packet. The stock panel's two-slices-per-packet requirement is therefore still unsupported in the candidate host.
- Do not apply a guessed arithmetic-only patch: verify the command-mode register field encodings, packet word count, end-of-line byte count and transfer-time calculations together against the stock DSI implementation and candidate register definitions.

Source references:
- Stock sde_encoder.c, blob 5e146b0a83e0001be10cc44af8f1c85b5f90b469.
- Stock sde_encoder_dce.c, blob a094c62019c016e8afcdd158436c346e279da1ed.
- Stock dsi_panel.c, parser dsi_panel_parse_dsc_params() and dsi_panel_get_max_res_count().
- Candidate dsi_host.c, blob f5ac0e20665f77be43dfca82b4549af84d68b27f.
- Candidate catalog/dpu_7_2_sc7280.h, blob cbaca4bf2864ac0c27dd9cc04f26b6966549be4b.

No driver, DTS or panel code was changed in this audit. Display readiness remains BLOCKED; successful compile-only workflow #115 does not exercise DSC runtime programming and is not approved for flashing.


### M52 two-slices-per-packet DSI register arithmetic review (2026-12-23)

A focused review of the pinned candidate's DSI register definitions and timing setup narrows the packetization change, but does not yet establish enough hardware semantics to patch it safely.

**Confirmed candidate behavior**
- `dsi_update_dsc_timing()` sets `slice_per_intf = dsc->slice_count`, `total_bytes_per_intf = slice_chunk_size * slice_count`, `bytes_per_pkt = slice_chunk_size`, and `pkt_per_line = slice_count`. Its source comment explicitly scopes the implementation to one slice per packet.
- In command mode, the function writes the packet-count and end-of-line fields in `REG_DSI_COMMAND_COMPRESSION_MODE_CTRL`; the register definitions expose separate two-bit stream packet-count fields and EOL-byte fields.
- The command-mode MDP stream word count is currently `slice_chunk_size + 1`, where the extra byte is the DCS `write_memory_start` command. The source comment explicitly identifies the missing `slice_per_pkt` multiplier.
- The panel/host API does not carry a slice-per-packet field today. The stock Samsung panel parser stores `slice_per_pkt` in its private DSC structure after accepting values 1 or 2; the candidate generic DRM DSC config only carries the total slice count and slice dimensions.

**M52 arithmetic inputs**
- Active R05 SW83109 mode: picture width 1080, two slices, each 540 pixels wide; DSC 1.1, 8 bpc, 8 bpp; command mode; `slice_per_pkt = 2`.
- At 8 bpp, each 540-pixel slice chunk is 540 bytes. A packet containing both slices therefore carries 1080 compressed payload bytes, before the one-byte DCS command in the command-mode MDP stream word count.
- The full line contains 1080 compressed payload bytes. Its EOL remainder modulo 3 is zero. There is one packet per line when both slices are grouped into one packet.

**Why no arithmetic-only patch was applied**
- The candidate register macro exposes a two-bit packet-count field, but the source currently writes `pkt_per_line >> 1`. The precise hardware encoding for the M52 one-packet/two-slice case must be confirmed rather than inferred from the field width.
- The command-mode MDP word count and compression-mode packet count must describe the same packet grouping. The stream-control register, command-mode compression register and DSI controller's transfer scheduling must be checked together.
- Video-mode `WC` programming is a separate path and must not be changed based only on this command-mode panel.
- The standard `drm_dsc_config` currently lacks the stock private `slice_per_pkt` field. A narrowly scoped M52 host property or a justified generic API extension is needed; defaulting all DSC panels to two slices would regress other panels.

**Next safe implementation gate**
1. Trace the command-mode compression register semantics and MDP stream word-count semantics in matching Qualcomm/Samsung DSI controller documentation or an authoritative implementation for the same DSI hardware generation.
2. Decide how to carry `slice_per_pkt` through the DRM panel-to-host interface without changing behavior for existing DSC panels.
3. Add unit-style arithmetic/configuration assertions for the M52 mode: two slices per packet, 1080-byte compressed payload, one packet per line, 1081-byte command stream word count, and EOL remainder zero. These are expected arithmetic values, not proof of register encoding.
4. Only then implement and compile the command-mode-specific change; retain existing video-mode behavior.

No DSI host code, DRM API, panel driver, DPU code or active DTS binding was changed by this review. SW83109 remains blocked and no Linux 6.6 artifact is approved for flashing.


### DPU single-DSC resource reservation audit (2026-12-23)

The candidate's SC7280/SM7325 catalog explicitly declares one DSC hard block:
- `drivers/gpu/drm/msm/disp/dpu1/catalog/dpu_7_2_sc7280.h`, blob `cbaca4bf2864ac0c27dd9cc04f26b6966549be4b`: `sc7280_dsc[]` contains only `DSC_0`, with the source comment "sc7280 only has one DSC hard slice encoder".

The generic DPU encoder path is not compatible with that catalog for a DSC-enabled display without adaptation:
- `dpu_encoder_get_topology()` unconditionally reserves `num_dsc = 2` and `num_lm = 2` whenever a DSC config is present.
- `dpu_encoder_use_dsc_merge()` assumes two DSC encoders and enables merge/multiplex based on that assumption.
- `dpu_encoder_prep_dsc()` is explicitly documented as "coding only for 2LM, 2enc, 1 dsc config"; it requires both `hw_pp[0..1]` and `hw_dsc[0..1]`, sets `DSC_MODE_SPLIT_PANEL`, optionally `DSC_MODE_MULTIPLEX`, divides the input width by two, then configures both DSC entries.
- The SC7280 catalog has one DSC block, so current resource reservation cannot satisfy this setup. This is a concrete incompatibility, not merely a runtime uncertainty.

Stock Samsung SDE resource population is more flexible at the collection layer: it iterates up to `MAX_CHANNELS_PER_ENC`, stores each DSC block that was actually reserved, and independently associates a DSC ping-pong block when the ping-pong advertises `SDE_PINGPONG_DSC`. That alone does not prove the stock M52 uses one DSC engine for its two slices; it only shows the stock resource population does not hardcode exactly two entries in this function.

**Implementation decision:** do not patch only `dpu_encoder_prep_dsc()`. The reservation topology, merge predicate, DSC pipe configuration, disable/cleanup path, and ping-pong association all need a consistent single-engine path. The safe M52 target is one LM / one interface / one DSC engine with full 1080-pixel picture width and two 540-pixel slices, but the exact hardware programming mode still needs corroboration from stock DSC setup code before implementation. No DPU source code or catalog was modified in this audit.


### Stock Samsung SDE DSC setup: single-engine path clarified (2026-12-23)

A deeper read of the stock Samsung SDE implementation now confirms that its DSC setup is topology-driven and has a genuine single-DSC path. This narrows the Linux 6.6 port substantially.

**Stock implementation evidence**
- `techpack/display/msm/sde/sde_encoder_dce.c`, blob `a094c62019c016e8afcdd158436c346e279da1ed`, function `_dce_dsc_setup_helper()`:
  - Reads `num_lm`, `num_comp_enc` (DSC count), and `num_intf` from the selected resource-manager topology.
  - Sets `dsc_merge` only when `num_dsc > num_intf` and half-panel partial update is not active.
  - Uses the full ROI width as the DSC picture width when `num_dsc <= 2`; only configurations with more than two DSC engines halve the picture width for paired operation.
  - Enables `DSC_MODE_SPLIT_PANEL` only when `num_dsc > 1` and not in half-panel partial update.
  - Enables `DSC_MODE_MULTIPLEX` only when the topology actually requires DSC merge.
  - Iterates exactly `num_dsc` times through `_dce_dsc_setup_single()`. With one DSC engine, this is one configuration pass using the full picture width; no two-engine split or multiplex is forced.
- `_dce_dsc_setup_single()` selects `hw_dsc[index]`, the associated ping-pong and ping-pong DSC block, configures the DSC, binds it to the selected ping-pong, and updates the CTL interface DSC configuration/flush bit.
- `_dce_dsc_pipe_cfg()` performs both enable and disable/cleanup operations for the selected DSC and its ping-pong association.
- `_dce_dsc_update_pic_dim()` validates that picture dimensions are multiples of slice dimensions before storing the picture width/height.
- Stock `sde_encoder.c`, blob `5e146b0a83e0001be10cc44af8f1c85b5f90b469`, dynamically collects the DSC blocks actually reserved and associates a DSC-capable ping-pong block for each one.

**Implication for M52**
- The earlier single-engine target hypothesis is now consistent with a real stock Samsung SDE algorithm: one LM / one interface / one DSC engine can process a full-width 1080-pixel picture containing two 540-pixel slices, without setting split-panel or multiplex mode, provided the M52 resource-manager topology and hardware capabilities confirm those counts.
- This does not yet prove the stock M52 runtime topology values or the exact SC7280/SM7325 ping-pong-to-DSC resource association. Those must be read from the M52 stock catalog/resource topology before porting.
- It also does not resolve DSI command-mode two-slices-per-packet programming; that remains a separate host-controller blocker.

**Candidate Linux 6.6 implementation requirements**
1. Replace the hardcoded two-DSC topology assumptions with topology/resource-count-aware logic, preserving the existing two-engine split/merge path for platforms that need it.
2. Add a one-engine path equivalent to stock: full picture width, no split-panel/multiplex flags, one DSC config, one ping-pong association, and matching CTL flush/disable handling.
3. Validate the actual SC7280/SM7325 catalog topology and DSC-to-ping-pong association before enabling this path for M52.
4. Keep partial-update behavior disabled initially unless its single-engine ROI and ICH-reset semantics are separately validated.

**Source references**
- Stock `sde_encoder_dce.c`, blob `a094c62019c016e8afcdd158436c346e279da1ed`, functions `_dce_dsc_setup_helper()`, `_dce_dsc_setup_single()`, `_dce_dsc_pipe_cfg()`, and `_dce_dsc_update_pic_dim()`.
- Stock `sde_encoder.c`, blob `5e146b0a83e0001be10cc44af8f1c85b5f90b469`, function `_sde_encoder_virt_populate_hw_res()`.

No production driver code was changed in this audit. This resolves the architectural question of whether one DSC engine can be configured by stock SDE without split/merge, but does not yet make the candidate display pipeline boot-ready.


### Stock Samsung resource-manager DSC-to-ping-pong constraint (2026-12-23)

The stock resource manager adds an important routing constraint to the single-engine setup identified above.

**Verified stock behavior**
- `techpack/display/msm/sde/sde_rm.c`, blob `180d23027283bf01ccf600ef2d79fdfa96f9d42b`, defines a `SDE_RM_TOPOLOGY_SINGLEPIPE_DSC` topology with one layer mixer, one DSC encoder, and one interface.
- `_sde_rm_reserve_dsc()` requests exactly `topology->num_comp_enc` DSC blocks. For a one-encoder topology, it reserves one DSC and returns without searching for a paired DSC.
- `_sde_rm_check_dsc()` requires the selected ping-pong and DSC IDs to have matching parity: even DSC IDs route to even ping-pongs; odd IDs route to odd ping-pongs. The source comment explicitly documents this hardware routing rule.
- The resource manager obtains the ping-pong reservation before reserving the DSC, then checks the DSC against that reserved ping-pong. Therefore a one-DSC configuration still requires a compatible PP/DSC pair; merely having one DSC block in the catalog is insufficient.
- `sde_hw_catalog.c`, blob `1f66db5eb433c7eaf553043f49ccada44577ec83`, constructs ping-pong DSC capability from each ping-pong's per-index `DSC_OFF` catalog property for older catalog revisions. It does not establish the M52 runtime offset values by itself.

**M52 porting consequence**
- The Linux 6.6 M52 topology must reserve one LM, one interface, one DSC, and one ping-pong whose catalog ID parity is compatible with that DSC.
- The candidate SC7280 catalog's single `DSC_0` means the selected ping-pong must be even-numbered. The exact M52-compatible ping-pong ID and whether it has the required DSC-side block/capability must be checked against the target hardware catalog and stock device-tree resource description before coding a fixed association.
- Do not assume `PP_0` just because `DSC_0` is the only encoder; confirm the catalog's actual ping-pong DSC capability and resource topology.
- The existence of the stock `SINGLEPIPE_DSC` topology proves the resource manager supports the one-encoder use case in principle. It does not prove which topology the M52 stock panel selects at runtime.

**Next verification gate**
1. Extract the M52 stock display catalog/device-tree node and record the actual DSC count, DSC base/length/features, ping-pong IDs and offsets, and DSC-capable ping-pong association.
2. Compare those values with the candidate Linux 6.6 SC7280 catalog.
3. Only then implement the one-engine DPU topology and reservation path, retaining generic multi-engine behavior for other platforms.

No production driver code changed in this resource-manager audit.


### Stock Yupik SDE base-catalog extraction (2026-12-23)

The Samsung source checkout is available at `AmgadDean/m52-ost`, branch `sep-15/stock`. I inspected the Yupik display catalog DTS and the matching Samsung SDE catalog parser. This is the first concrete extraction of the stock Yupik *base* resource map, but it must not be mislabeled as the effective M52 R05 overlay.

**Base DTS resource values**
- `arch/arm64/boot/dts/vendor/qcom/display/yupik-sde-common.dtsi`, blob `e44b556dac4a562dd19c296df0ec4c3cf4f360b7`, defines four ping-pong blocks in catalog order:
  - `PP_0`: offset `0x6a000`
  - `PP_1`: offset `0x6b000`
  - `PP_2`: offset `0x6c000`
  - `PP_3`: offset `0x6d000`
  - All four have `qcom,sde-pp-slave = 0`; block size is `0xd4`.
- The same base node defines one DSC resource:
  - DSC offset `0x81000`, block size `0x10`, hardware revision `dsc_1_2`.
  - Encoder sub-block offset `0x100`, length `0x100`.
  - DSC control sub-block offset `0xf00`, length `0x10`.
  - Native 4:2:2 support is set; maximum DSC line width is `2048`.
- `arch/arm64/boot/dts/vendor/qcom/yupik-idp.dtsi` includes `display/yupik-sde-display-idp.dtsi`, which in turn includes the common Yupik display node. The generic IDP DTS/overlay advertises board ID `<34 0>`; it is not the live M52 R05 board ID `<34 5>`.

**What the stock parser actually does**
- `techpack/display/msm/sde/sde_hw_catalog.c`, blob `1f66db5eb433c7eaf553043f49ccada44577ec83`, parses `qcom,sde-pp-off` into `pingpong_count` entries and assigns IDs sequentially from `PINGPONG_0`; it parses `qcom,sde-dsc-off` into `dsc_count` entries and assigns IDs sequentially from `DSC_0`.
- The PP property table contains PP offsets, size, TE/TE2, slave, dither, and merge-3D data; the DSC property table separately contains DSC base/size/revision/encoder/control/capability data. The generic Yupik base DTS does not provide a per-PP DSC offset array.
- The DSC parser therefore establishes one catalog DSC block in this base configuration. The ping-pong parser only creates its legacy per-PP DSC sub-block when the hardware major revision is below 7; the Yupik runtime hardware version and the M52 R05 overlay must be checked before drawing conclusions from that conditional path.
- The stock resource manager's parity rule remains decisive for the reserved pair: with only `DSC_0`, the selected PP ID must be even. From the four base catalog IDs, PP0 and PP2 satisfy parity; PP1 and PP3 do not.

**Porting conclusion**
- This generic Yupik base configuration is consistent with a one-DSC resource and gives a concrete candidate set of even ping-pongs. It still does **not** identify which PP is selected for the M52 panel at runtime, nor prove that M52 R05 retains these exact values after DTBO overlays.
- The R05 live FDT previously inspected identifies the board as M52XQ board ID `<34 5>`; the checked-in generic Yupik IDP overlay is board ID `<34 0>`. I will not treat those as interchangeable.
- Next, extract the effective `qcom,sde-*` properties from the actual merged R05 live FDT (or its matching R05 overlay source), resolve the selected LM-to-PP mapping and SDE hardware version, then compare against the candidate SC7280 DPU catalog. Only then choose PP0 versus PP2 and implement the one-DSC reservation path.

**Source references**
- Stock Yupik base DTS: `AmgadDean/m52-ost@sep-15/stock:arch/arm64/boot/dts/vendor/qcom/display/yupik-sde-common.dtsi`, blob `e44b556dac4a562dd19c296df0ec4c3cf4f360b7`.
- Stock catalog parser: `AmgadDean/m52-ost@sep-15/stock:techpack/display/msm/sde/sde_hw_catalog.c`, blob `1f66db5eb433c7eaf553043f49ccada44577ec83`.
- Stock Yupik IDP include chain: `yupik-idp.dtsi` -> `yupik-sde-display-idp.dtsi` -> `yupik-sde-display.dtsi` -> `yupik-sde-display-common.dtsi` / `yupik-sde-common.dtsi`.

No production driver code, catalog, or DTS was changed in this extraction.


### Command-mode transfer scheduling boundary (2026-12-23)

A further cross-check compared the candidate Linux 6.6 MDP command-stream setup with the stock Samsung DSI controller's generic command-DMA path.

- The candidate programs `REG_DSI_CMD_MDP_STREAM0_CTRL` and `REG_DSI_CMD_MDP_STREAM0_TOTAL` for the MDP-fetched display stream. This is distinct from the generic CPU-originated DCS command path.
- The stock Samsung `dsi_message_tx()` path builds a standard MIPI-DSI packet with `mipi_dsi_create_packet()`, copies/pads it into the command DMA buffer, and then kicks off command DMA. That path does not establish the MDP stream's DSC slice grouping or the encoding of the candidate's compression packet-count field.
- The candidate command-mode DSC word count is explicitly documented in source as `slice_chunk_size * slice_per_pkt + 1`; the present implementation omits the multiplier because it assumes one slice per packet. For the M52's two 540-byte chunks, the expected payload is 1080 bytes and the extra DCS command byte yields 1081.
- The compression control register exposes a stream-0 packet-per-line field, but the current driver writes `pkt_per_line >> 1`. The field's two-bit width alone is insufficient evidence for the exact hardware encoding. It would be unsafe to infer whether the value represents packet count, packet-count-minus-one, or a hardware-specific paired-slice encoding.
- The stock command-DMA implementation is therefore useful for understanding panel command delivery and PPS transmission, but it is not an authoritative reference for MDP pixel-stream register programming.

**Decision:** no register writes or `slice_per_pkt` API changes are made in this step. The required authoritative evidence is a Qualcomm DSI controller programming guide for the exact controller generation, or a matching implementation that programs the same register block for a two-slice-per-packet command-mode DSC panel. Until then, the one-packet-per-line register value remains unverified.

The next code work should remain limited to a host-side representation of `slice_per_pkt` and validation tests only after the hardware encoding is established. Do not alter the existing default for other DSC panels.


### Stock panel-profile provenance check (2026-12-23)

A targeted review of the stock M52 R05 DTS file and SW83109 Samsung panel driver found an important source-selection trap.

- The file `arch/arm64/boot/dts/samsung/m52/m52xq/m52xq_swa_ins_w00_r05.dts` contains multiple panel profiles, not just the active M52 SW83109 profile. For example, the `nt36672e` profiles at approximately lines 2686–3049 are unrelated video-mode panels.
- The `r66451` profiles around lines 3065–3686 include command-mode DSC configurations with `qcom,mdss-dsc-slice-per-pkt = <2>`. Those are useful examples of Samsung's two-slice command-mode support, but they are **not** evidence that the M52 SW83109 panel uses the same register programming or command tables.
- Another profile around lines 4600 onward is a 120 Hz FHD configuration with `slice-per-pkt = 1`; it is likewise not sufficient to characterize the SW83109 R05 panel without matching its panel node and phandle to the live merged FDT.
- The SW83109 Samsung driver source is present at `techpack/display/msm/samsung/SW83109_BF067XMM/ss_dsi_panel_SW83109_BF067XMM.c` (blob `455bdd4f52ea7522caa35d9145735365d07764c3`) and its command/header data at `ss_dsi_panel_SW83109_BF067XMM.h` (blob `05bdf794811fffda017743305be6855a924fe8e1`). The driver contains panel lifecycle hooks and refers to its own command tables, but merely finding this driver does not identify which DTS profile is selected for the live R05 device.

**Correction / decision**
- Do not cite the unrelated `r66451` two-slice profile or the `nt36672e` / 120 Hz profiles as M52 SW83109 evidence.
- The exact active profile must be identified by following the SW83109 node's label/phandle and panel-compatible/name through the M52 R05 overlay include graph, then matching it to the live merged FDT node.
- Only after that mapping should the SW83109 on/off command tables, PPS delivery, DSC dimensions, and `slice-per-pkt` be ported. No driver code or register programming changed in this step.

**Source references**
- Stock R05 DTS: `AmgadDean/m52-ost@sep-15/stock:arch/arm64/boot/dts/samsung/m52/m52xq/m52xq_swa_ins_w00_r05.dts`, blob `24222e56d59f9fbd180a728e4696b112a0edcc64`.
- SW83109 panel driver: `AmgadDean/m52-ost@sep-15/stock:techpack/display/msm/samsung/SW83109_BF067XMM/ss_dsi_panel_SW83109_BF067XMM.c`, blob `455bdd4f52ea7522caa35d9145735365d07764c3`.
- SW83109 panel command/header data: `AmgadDean/m52-ost@sep-15/stock:techpack/display/msm/samsung/SW83109_BF067XMM/ss_dsi_panel_SW83109_BF067XMM.h`, blob `05bdf794811fffda017743305be6855a924fe8e1`.


### Yupik runtime SDE revision gate (2026-12-23)

Further inspection of the stock catalog initialization and PP parser establishes exactly why the M52 R05 live tree and runtime SDE revision are both required before choosing a ping-pong.

- In stock `sde_hw_catalog.c`, `_sde_get_hw_cfg()` uses `qcom,sde-hw-version` only if that property exists. The generic Yupik base DTS inspected above does not declare it, so stock falls back to `sde_kms_get_hw_version()`.
- Stock `sde_kms_get_hw_version()` reads the live SDE MMIO revision register at offset `0x0` (`readl_relaxed(sde_kms->mmio + 0x0)`). Therefore the exact runtime major revision is not recoverable from the generic DTS values alone; it must be read from the live hardware or reliably decoded from an authoritative hardware dump.
- In stock `_sde_hardware_pingpong_init()`, the PP parser assigns PP IDs sequentially from the `qcom,sde-pp-off` array. It only attempts to attach a per-PP DSC sub-block from `qcom,sde-dsc-off[i]` when the runtime SDE major version is below 7. The PP feature bit is set only when that indexed offset is nonzero.
- The generic Yupik DTS supplies one `qcom,sde-dsc-off` resource, but does not supply a per-PP DSC offset array. For major revision 7 or later, the legacy per-PP DSC attachment branch is skipped entirely. The global DSC catalog resource and PP-side DSC capability/association are therefore distinct facts; one must not infer PP0 or PP2 capability solely from the existence of DSC_0 or the parity rule.
- Stock catalog init gets the hardware revision before building the PP and DSC catalogs, so the effective PP capabilities depend on that live revision. The Yupik hardware capability table is selected by the platform hardware ID, separately from this revision-register read.

**Next exact evidence needed**
1. Obtain the live M52 R05 SDE register value at MDSS base + `0x0`, or a trustworthy stock boot log that reports the SDE core revision.
2. Obtain the effective merged R05 DT node for `qcom,mdss_mdp@ae00000` and verify the PP/DSC arrays and any overlay modifications.
3. Resolve the runtime LM/CTL/interface topology and actual DSC-to-PP association from the stock resource-manager allocation path.

Until those are known, neither PP0 nor PP2 is selected for the Linux 6.6 port. The candidate DPU catalog must be adapted from verified resource topology, not from an assumed parity-only mapping.

Source code inspected:
- `techpack/display/msm/sde/sde_hw_catalog.c`, stock blob `1f66db5eb433c7eaf553043f49ccada44577ec83`, functions `_sde_get_hw_cfg()` and `_sde_hardware_pingpong_init()`.
- `techpack/display/msm/sde/sde_kms.h`, inline `sde_kms_get_hw_version()`, which reads MMIO offset `0x0`.
- `arch/arm64/boot/dts/vendor/qcom/display/yupik-sde-common.dtsi`, stock blob `e44b556dac4a562dd19c296df0ec4c3cf4f360b7`.

No production code or device-tree files changed.


### Stock M52 DSC reservation topology (2026-12-23)

The stock M52 resource manager contains a single-pipe DSC topology. This narrows the software-side requirement, although it still does not identify the physical PP selected at runtime.

- Stock `sde_rm.c` defines `SDE_RM_TOPOLOGY_SINGLEPIPE_DSC` as **1 LM, 1 compression encoder, 1 interface, 1 CTL**, with no split-display requirement.
- The same topology table defines multi-pipe DSC variants separately. The existence of those entries does not mean the M52 panel uses them.
- `_sde_rm_reserve_dsc()` takes the requested encoder count from `reqs->topology->num_comp_enc`. For the single-pipe DSC topology it therefore reserves exactly one DSC block.
- The reservation path first gathers the ping-pong blocks already reserved for the display, then checks the candidate DSC against the corresponding PP. The stock compatibility check requires matching PP/DSC ID parity. With one DSC, there is no second-DSC peer requirement.
- The reservation function does not itself prove that PP0 is the selected PP: the PP list is supplied by the preceding LM/ping-pong reservation path, and its concrete contents depend on the effective catalog and available resources.
- This confirms the correct Linux 6.6 target topology is capable of representing a **single DSC encoder** for the M52 use case. It does not justify retaining the candidate DPU path's unconditional two-DSC/two-LM reservation.
- It also does not remove the earlier hardware-catalog gate: the candidate must expose a DSC-capable PP that is actually routable to the selected DSC resource, based on verified stock runtime capabilities.

**Porting decision:** implement resource-count-driven single-DSC support across topology selection, DSC allocation, PP association, setup, and teardown as one coordinated change. Do not hardcode PP0/PP2, and do not change the M52 display catalog until the live R05 resource association is confirmed.

Source inspected:
- `AmgadDean/m52-ost@sep-15/stock:techpack/display/msm/sde/sde_rm.c`, stock resource-manager topology table, `_sde_rm_check_dsc()`, and `_sde_rm_reserve_dsc()`.
- `AmgadDean/m52-ost@sep-15/stock:arch/arm64/boot/dts/samsung/m52/m52xq/m52xq_swa_ins_w00_r05.dts`, confirming the M52 R05 board overlay identity; it does not by itself expose the merged display catalog or runtime allocation.

No production code or device-tree files changed.


### Candidate DPU single-DSC implementation gap (2026-12-23)

The stock single-pipe topology was compared directly with the pinned Linux 6.6 candidate implementation. This identifies a coordinated set of blockers and rules out a narrow one-line fix.

**Stock behavior**
- The stock topology table explicitly defines `SDE_RM_TOPOLOGY_SINGLEPIPE_DSC` as `1 LM, 1 DSC encoder, 1 interface, 1 CTL`, with no split-display requirement.
- Stock LM reservation obtains the ping-pong associated with the selected LM through `_sde_rm_check_lm_and_get_connected_blks()`. The later DSC reservation receives that already-reserved PP list and allocates one DSC against the corresponding PP.
- Therefore the stock single-engine case is a single LM/PP/DSC/CTL path. It is not a two-DSC merge topology.

**Pinned Linux 6.6 candidate blockers**
- `dpu_encoder_get_topology()` unconditionally sets `num_dsc = 2`, `num_lm = 2`, and `num_intf = 1` whenever DSC is enabled.
- `dpu_encoder_use_dsc_merge()` hardcodes two DSC engines and treats that count as the merge decision.
- `dpu_encoder_prep_dsc()` requires both entries in `hw_pp[]` and `hw_dsc[]`, always enables split-panel mode, halves the encoder input width, and configures both entries.
- Atomic mode-set does retrieve the number of DSC resources actually reserved, but the prep path ignores that count and still expects two. A one-DSC catalog alone therefore cannot make this code safe.
- The candidate SC7280 catalog exposes one DSC resource (`DSC_0`) and explicitly comments that SC7280 has one DSC hard-slice encoder. However, its PP entries currently advertise only the dither feature; they do not advertise a DSC-capable PP feature.
- Candidate SC7280 PP and DSC register bases also differ from the stock Yupik resource offsets already audited. The SC7280 catalog must not be treated as an M52 catalog merely because both platforms expose one DSC resource.

**Implementation boundary**
A correct port needs all of the following to agree:
1. M52-specific DPU catalog with verified register bases, DSC capability, and PP routing.
2. Topology selection capable of reserving 1 LM, 1 PP, 1 DSC, 1 interface, and 1 CTL for this panel.
3. Resource-count-aware DSC merge/split decisions.
4. One-engine setup using the full DSC picture width, without split-panel or multiplex mode; retain the multi-engine path for platforms that need it.
5. Matching disable/teardown and CTL flush behavior, including the single-engine case.
6. Validation that the PP chosen by resource allocation can route to the selected DSC on the live M52 R05 hardware.

**Decision:** no production patch is made yet. The candidate catalog's PP DSC capability and register mapping are not verified for M52, and the live stock PP-to-DSC association remains unknown. Patching only `dpu_encoder_get_topology()` or `dpu_encoder_prep_dsc()` now could reserve a non-routable pipeline or leave the hardware incompletely configured.

Source inspected:
- Stock `AmgadDean/m52-ost@sep-15/stock:techpack/display/msm/sde/sde_rm.c`, topology table and LM/DSC reservation paths.
- Candidate `Project-Kernel-Panic/android_kernel_samsung_sm7325-6.6@wip-dev:drivers/gpu/drm/msm/disp/dpu1/dpu_encoder.c`, topology selection, DSC merge decision, atomic reservation, resource assignment, and DSC setup.
- Candidate `Project-Kernel-Panic/android_kernel_samsung_sm7325-6.6@wip-dev:drivers/gpu/drm/msm/disp/dpu1/catalog/dpu_7_2_sc7280.h`, SC7280 PP/DSC resource catalog.

No production code or device-tree files changed.


### M52 R05 SW83109 panel profile and selector trace (2026-12-23)

A focused read of the actual m52xq_swa_ins_w00_r05.dts overlay resolves part of the panel-profile ambiguity and narrows the DSC packetization target.

**Panel definition and profile data**
- R05 fragment@72 defines ss_dsi_panel_SW83109_BF067XMM_FHD, with qcom,mdss-dsi-panel-name set to the same SW83109 name, samsung,panel-vendor = "BOE", and samsung,disp-model = "SW83109".
- This panel is command mode (qcom,mdss-dsi-panel-type = "dsi_cmd_mode"), uses the TE pin, and defines DCS memory-start/continue commands.
- Within this SW83109-specific fragment, the FHD120 timing profile uses 1080-pixel panel width, 540-pixel DSC slice width, 60-pixel slice height, 8 bpc, 8 bpp, and qcom,mdss-dsc-slice-per-pkt = <2>. Its declared display topology is <1 1 1>.
- This is direct SW83109-specific R05 source evidence for two slices per packet. It is distinct from the unrelated r66451 profiles elsewhere in the same DTS and from other panel fragments that happen to use the same slice width.
- R05 fragment@99 creates qcom,dsi-display@3 with label ss_dsi_panel_SW83109_BF067XMM_FHD and local phandle 0xfb.
- The primary display node contains qcom,dsi-default-panel; fragment@34 modifies that property. The overlay uses local phandle/fixup machinery, so the textual source must be resolved as a compiled/applied overlay before asserting the final numeric phandle. The matching live merged FDT remains the authoritative check for the selected node.

**What this establishes**
- The two-slice packetization requirement is present in the SW83109 panel's own R05 FHD120 timing profile; it is not borrowed from the r66451 panel.
- The panel's own topology declaration is single-pipe in the stock topology encoding, consistent with the separately audited stock SDE_RM_TOPOLOGY_SINGLEPIPE_DSC (1 LM, 1 DSC encoder, 1 interface, 1 CTL).
- The remaining distinction is between the panel's profile declaration and the effective runtime-selected timing. The compiled R05 overlay / live merged FDT must confirm that the FHD120 profile is the active timing on this device. The live merged tree already identifies the M52XQ R05 board, but the source-level selector fixups should still be resolved before claiming a specific refresh profile is active.

**Porting decision**
- Treat slice_per_pkt = 2 as a required supported mode for the SW83109 FHD120 profile in the Linux 6.6 panel/DSI design.
- Do not yet hardcode the DSI packet-count register value: the exact MDP stream register encoding still needs a matching controller implementation or hardware documentation.
- The DPU remains gated on a verified M52 PP-to-DSC association and a M52-specific catalog. The one-LM/one-DSC topology declaration does not by itself identify the physical ping-pong.

**Source reference**
- AmgadDean/m52-ost@sep-15/stock:arch/arm64/boot/dts/samsung/m52/m52xq/m52xq_swa_ins_w00_r05.dts, blob 24222e56d59f9fbd180a728e4696b112a0edcc64, especially R05 fragments 34, 72 and 99.

No production driver code, catalog, or device-tree files changed in this step.



### Stock Yupik ping-pong DSC attachment is SDE-revision-dependent (2026-12-23)

A closer read of stock `sde_pp_parse_dt()` resolves an important conditional in the PP-to-DSC question.

- The M52 Yupik common DTS declares four ordered PP offsets: PP0 `0x6a000`, PP1 `0x6b000`, PP2 `0x6c000`, PP3 `0x6d000`.
- It declares exactly one ordered DSC offset: `qcom,sde-dsc-off = <0x81000>`.
- Stock `sde_pp_parse_dt()` assigns PP IDs sequentially from `PINGPONG_0`, then, only when `major_version < SDE_HW_MAJOR(SDE_HW_VER_700)`, assigns each PP's DSC sub-block from the DSC offset array at the same index and sets `SDE_PINGPONG_DSC` when that offset is nonzero.
- With the single-element DSC offset array, the indexed association is therefore PP0 -> DSC sub-block at `0x81000`; PP1–PP3 have no nonzero DSC sub-block entry. This conclusion is conditional on the runtime SDE major revision being below 7.
- For SDE major revision 7 or newer, this legacy per-PP attachment path is skipped entirely. The stock source inspected here does not establish the equivalent newer-generation PP-to-DSC routing for that case.
- The M52 common DTS does not declare `qcom,sde-hw-version`; stock `_sde_get_hw_cfg()` therefore falls back to reading the SDE hardware version register at MDSS MMIO base + `0x0`. The runtime major revision cannot be safely inferred from the generic Yupik DTS or from the board ID.

**Updated decision**
- PP0 is now a source-supported candidate only if the live M52 R05 SDE major revision is below 7; PP0 must not be hardcoded until that register value is known.
- If the live revision is 7 or newer, this legacy stock PP attachment logic does not answer the routing question. We must trace the corresponding newer-generation hardware/catalog path before choosing any PP.
- The immediate next evidence needed is the live SDE version register value (or a stock boot log/debug dump that reports the decoded SDE hardware version). Do not substitute a guessed revision based on SoC family.
- No Linux 6.6 catalog or production driver changes are justified by this conditional finding alone.

Source inspected:
- `AmgadDean/m52-ost@sep-15/stock:arch/arm64/boot/dts/vendor/qcom/display/yupik-sde-common.dtsi`, blob `e44b556dac4a562dd19c296df0ec4c3cf4f360b7`.
- `AmgadDean/m52-ost@sep-15/stock:techpack/display/msm/sde/sde_hw_catalog.c`, especially `sde_pp_parse_dt()` around lines 3621–3696 and `_sde_get_hw_cfg()` around line 5053; blob SHA is recorded in the source repository.
- Stock MDSS version fallback: `sde_kms_get_hw_version()` in `techpack/display/msm/sde/sde_kms.h`.

No production driver code, catalog, or device-tree files changed in this step.


### Linux 6.6 single-DSC overlay remains compile-only and is not hardware-qualified (2026-12-24)

A re-audit of `porting/linux-6.6/apply-m52-single-dsc.py` confirms that it changes the generic candidate encoder path based on `dpu_kms->catalog->dsc_count == 1`. It adjusts topology and full-width single-engine setup, but it does **not** establish or implement the M52-specific ping-pong-to-DSC route.

The pinned candidate's `dpu_7_2_sc7280.h` catalog is not an M52 catalog:
- Its PP bases are `0x69000` through `0x6c000`, whereas stock Yupik/M52 uses `0x6a000` through `0x6d000`.
- Its PP feature masks advertise DITHER only; they do not advertise the DSC capability needed by the stock M52 legacy PP attachment path.
- Its single DSC resource is at `0x80000`, whereas stock M52 declares the DSC resource at `0x81000`.

Therefore, the script is only an isolated compile experiment against the candidate's one-DSC catalog. The one-engine topology change must not be treated as an M52 hardware port, and no boot/flash package may be produced from it. A correct M52 catalog and the live R05 SDE revision/routing evidence are still required.

The immediate hardware evidence request remains a **read-only** SDE version-register read from the rooted M52:
```sh
su -c 'busybox devmem 0xae00000 32'
```
If the applet is unavailable or access is denied, do not install tools or write to MMIO; return the exact error so a driver-side diagnostic can be designed safely.

No production driver, catalog, or device-tree code changed in this audit.
