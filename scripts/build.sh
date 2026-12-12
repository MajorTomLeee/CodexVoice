#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=.build/CodexVoice.app
mkdir -p "$out/Contents/MacOS" "$out/Contents/Resources"
swiftc -O Sources/*.swift -o "$out/Contents/MacOS/CodexVoice"
cp Sources/Info.plist "$out/Contents/"
cp Sources/worker.py Sources/engine.py hooks/speech_guard.py "$out/Contents/Resources/"
cp -R Sources/*.lproj "$out/Contents/Resources/"
plutil -lint "$out/Contents/Info.plist" Sources/*.lproj/InfoPlist.strings
if [[ -n "${CODEXVOICE_BUNDLE_ID:-}" ]]; then
  plutil -replace CFBundleIdentifier -string "$CODEXVOICE_BUNDLE_ID" "$out/Contents/Info.plist"
fi
codesign --force --sign "${CODEXVOICE_SIGN_IDENTITY:--}" "$out"
codesign --verify --strict "$out"
