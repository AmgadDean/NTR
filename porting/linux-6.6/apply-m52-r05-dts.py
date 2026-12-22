#!/usr/bin/env python3
"""Apply the audited M52 R05 board corrections to the pinned Linux 6.6 tree."""
from pathlib import Path
import re

common = Path("arch/arm64/boot/dts/qcom/sm7325-samsung-common.dtsi")
board = Path("arch/arm64/boot/dts/qcom/sm7325-samsung-m52xq.dts")
touch = Path("drivers/input/touchscreen/nt36xxx/nt36xxx.c")

text = common.read_text()
old = 'bootargs = "console=null androidboot.hardware=qcom androidboot.selinux=permissive enforcing=0";'
new = 'bootargs = "console=null androidboot.hardware=qcom androidboot.selinux=enforcing enforcing=1";'
if text.count(old) != 1:
    raise SystemExit("Expected exactly one permissive common bootargs property")
common.write_text(text.replace(old, new, 1))

text = board.read_text()
def replace_node_status(source, node, expected, replacement):
    pattern = rf'({re.escape(node)}\s*\{{.*?\n\s*status = ")({expected})(";)'
    updated, count = re.subn(pattern, rf'\g<1>{replacement}\3', source, count=1, flags=re.S)
    if count != 1:
        raise SystemExit(f"Expected exactly one {node} status={expected}")
    return updated

# The exported merged live FDT selects Synaptics at 0x4b and disables
# Novatek at 0x62. Keep STM at 0x49 disabled and mirror the observed active
# controller rather than assuming unmerged overlay fragments are active.
text = replace_node_status(text, "touchscreen@49", "okay", "disabled")
text = replace_node_status(text, "touchscreen@4b", "disabled", "okay")
text = replace_node_status(text, "touchscreen@62", "okay", "disabled")
board.write_text(text)

# The candidate driver allocates its state with devm_kzalloc(). Its remove
# callback must not kfree() that devres-managed allocation (double free on
# detach); clear the legacy singleton pointer and let devres release memory.
driver = touch.read_text()
old_free = """\tif (ts) {
\t\tkfree(ts);
\t\tts = NULL;
\t}
"""
if driver.count(old_free) != 1:
    raise SystemExit("Expected exactly one devm-managed touchscreen state kfree block")
touch.write_text(driver.replace(old_free, "\tts = NULL;\n", 1))

if "androidboot.selinux=permissive" in common.read_text() or "enforcing=0" in common.read_text():
    raise SystemExit("Permissive SELinux bootargs remain")
if "kfree(ts);" in touch.read_text():
    raise SystemExit("devm-managed touchscreen state is still manually freed")
print("Applied M52 R05 corrections: enforcing SELinux, live-matched Synaptics touch, STM/Novatek disabled, devm-safe remove")
