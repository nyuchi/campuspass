"""Print the UDID of the newest available iPhone simulator (for CI)."""
import json
import subprocess
import sys

data = json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "devices", "available", "-j"]))
phones = []
for runtime, devices in data["devices"].items():
    if "iOS" not in runtime:
        continue
    for d in devices:
        if d["name"].startswith("iPhone"):
            phones.append((runtime, d["name"], d["udid"]))
if not phones:
    sys.exit("no iPhone simulator available")
runtime, name, udid = sorted(phones)[-1]
print(f"{name} ({runtime})", file=sys.stderr)
print(udid)
