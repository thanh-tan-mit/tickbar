#!/bin/bash
# Compiles and runs the dependency-free checks in Tests/Checks (no XCTest needed).
set -euo pipefail
cd "$(dirname "$0")/.."
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
swiftc -swift-version 5 Sources/Tickbar/Models.swift Sources/Tickbar/Providers.swift Sources/Tickbar/L10n.swift \
  Tests/Checks/main.swift -o "$WORK/checks"
"$WORK/checks"
