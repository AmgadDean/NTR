#!/usr/bin/env python3
"""Apply the audited M52 R05 board corrections to the pinned Linux 6.6 tree."""
from pathlib import Path
import re

common = Path("arch/arm64/boot/dts/qcom/sm7325-samsung-common.dtsi")
board = Path("arch/arm64/boot/dts/qcom/sm7325-samsung-m52xq.dts")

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

# R05 stock DTBO selects Novatek NVT-ts; do not register the two alternate
# controllers on the same I2C bus/IRQ in this board configuration.
text = replace_node_status(text, "touchscreen@49", "okay", "disabled")
text = replace_node_status(text, "touchscreen@4b", "okay", "disabled")

# The audited Novatek driver requests IRQ_TYPE_EDGE_RISING itself, and the
# stock M52 R05 overlay uses the same trigger. Keep the native DT consistent.
pattern = r'(touchscreen@62\s*\{.*?interrupts = <81 )IRQ_TYPE_LEVEL_LOW(>;)'
text, count = re.subn(pattern, r'\g<1>IRQ_TYPE_EDGE_RISING\2', text, count=1, flags=re.S)
if count != 1:
    raise SystemExit("Expected exactly one Novatek GPIO81 level-low interrupt")
board.write_text(text)

if "androidboot.selinux=permissive" in common.read_text() or "enforcing=0" in common.read_text():
    raise SystemExit("Permissive SELinux bootargs remain")
print("Applied M52 R05 corrections: enforcing SELinux, Novatek-only touch, rising-edge IRQ")
