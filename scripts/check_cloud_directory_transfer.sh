#!/usr/bin/env bash
set -euo pipefail
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Pull the actual checked-in directory types, not test-created shapes. Their
# source file also declares PDF models whose Apple graphics types are macOS-only.
python3 - "$tmp/NativeCloudDirectory.swift" <<'PY'
import re
import sys
from pathlib import Path
src = Path("TarkastusCloud/Models/InspectionReport.swift").read_text(encoding="utf-8")
blocks = []
for name in ("SignatureStroke", "SignaturePoint", "InspectorProfile",
             "CustomerProfile", "CustomerSite", "SiteFieldDefinition"):
    pattern = r"^struct " + name + r": Codable, Equatable \{.*?^\}"
    matches = re.findall(pattern, src, flags=re.MULTILINE | re.DOTALL)
    if len(matches) != 1:
        raise SystemExit(f"cannot identify the checked-in definition of {name}")
    blocks.append(matches[0])
Path(sys.argv[1]).write_text("import Foundation\n\n" + "\n\n".join(blocks) + "\n", encoding="utf-8")
PY
swiftc "$tmp/NativeCloudDirectory.swift" TarkastusCloud/Migration/CloudDirectoryTransfer.swift \
    tests/CloudDirectoryTransferTests.swift -o "$tmp/cloud-directory-tests"
"$tmp/cloud-directory-tests" tests/fixtures/cloud-directory/records-v1.json
