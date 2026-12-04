#!/bin/bash
# Installs Tickbar by building it locally (no Apple Developer account, no Gatekeeper warning).
# Usage: curl -fsSL https://raw.githubusercontent.com/thanh-tan-mit/tickbar/main/install.sh | bash
set -euo pipefail

REPO_URL="${TICKBAR_REPO:-https://github.com/thanh-tan-mit/tickbar.git}"

if ! command -v swift >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
  echo "Tickbar needs git and the Swift toolchain. Install them with: xcode-select --install" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

git clone --depth 1 "$REPO_URL" "$WORK_DIR/tickbar"
"$WORK_DIR/tickbar/build_app.sh"

if [ -z "${NO_OPEN:-}" ]; then
  open "${INSTALL_DIR:-$HOME/Applications}/Tickbar.app"
fi
