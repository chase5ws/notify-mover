#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$(mktemp -d); trap 'rm -rf "$OUT"' EXIT
swiftc -swift-version 5 -parse-as-library Sources/NotificationMover.swift test/unit.swift -o "$OUT/unit"
"$OUT/unit"
swiftc -swift-version 5 Sources/NotificationMover.swift Sources/main.swift -o "$OUT/NotifyMover"
"$OUT/NotifyMover" --check >/dev/null
bash -n scripts/install.sh
