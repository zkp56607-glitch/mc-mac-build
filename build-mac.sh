#!/bin/bash
# MeetingCopilot macOS arm64 build script
# Target: Apple Silicon (M1/M2/M3), macOS 13.3.1+
# Output: release/*-mac-arm64.pkg and .dmg

set -euo pipefail

cd "$(dirname "$0")"
ROOT="$(pwd)"
echo "== workdir: $ROOT =="

echo
echo "== 0/5 environment check =="

if ! command -v node >/dev/null 2>&1; then
  echo "ERROR: Node.js not found. Install with: brew install node@22"
  exit 1
fi

NODE_MAJOR="$(node -p "process.versions.node.split('.')[0]")"
echo "Node: $(node -v) (major $NODE_MAJOR)"
if [ "$NODE_MAJOR" -lt 20 ]; then
  echo "ERROR: Node 20+ required"
  exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "ERROR: Xcode command line tools missing. Run: xcode-select --install"
  exit 1
fi
echo "Xcode CLT: $(xcode-select -p)"
echo "CPU arch: $(uname -m)"
echo "macOS: $(sw_vers -productVersion)"

echo
echo "== 1/5 install dependencies (first run 5-20 min) =="
if [ -d node_modules ]; then
  echo "node_modules exists, skipping npm ci"
else
  npm ci
fi

echo
echo "== 2/5 build =="
npm run build

echo
echo "== 3/5 verify patches =="
npm run verify:patched || echo "WARN: patch verify failed, continue"

echo
echo "== 4/5 package pkg + dmg for arm64 =="
export CSC_IDENTITY_AUTO_DISCOVERY=false
npx electron-builder --mac pkg dmg --arm64 --publish never

echo
echo "== 5/5 done =="
ls -lh release/ || true
echo
echo "Installers: release/"
echo "  *.pkg -> double click (unsigned: right click -> Open)"
echo "  *.dmg -> drag to Applications"
echo
echo "If blocked by Gatekeeper:"
echo "  sudo xattr -rd com.apple.quarantine "$ROOT/release/MeetingCopilot-0.2.0-beta.2-mac-arm64.pkg""
echo
echo "Grant permissions on first run:"
echo "  System Settings -> Privacy & Security -> Screen Recording / Microphone"
