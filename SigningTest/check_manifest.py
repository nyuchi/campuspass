#!/usr/bin/env python3
"""Check that every file in a .pkpass matches its manifest.json SHA-256 hash."""
import hashlib, json, os, sys

d = sys.argv[1]
with open(os.path.join(d, "manifest.json")) as f:
    manifest = json.load(f)

ok = True
for name, digest in sorted(manifest.items()):
    path = os.path.join(d, name)
    if not os.path.exists(path):
        print(f"MISSING: {name}")
        ok = False
        continue
    actual = hashlib.sha256(open(path, "rb").read()).digest()
    import base64
    if base64.b64encode(actual).decode() != digest:
        print(f"HASH MISMATCH: {name}")
        ok = False
    else:
        print(f"OK: {name}")

sys.exit(0 if ok else 1)
