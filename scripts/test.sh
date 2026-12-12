#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash -n install.sh
/usr/bin/python3 -B tests/check.py
/usr/bin/python3 -B tests/guard.py
/usr/bin/python3 -B tests/engine.py
mkdir -p .build
swiftc Sources/{CaptionOptions,Capture,Locale,Target,Skin,InputScreen,FieldTarget}.swift tests/main.swift -o .build/check-captions
for lang in en zh-Hans ja; do
  .build/check-captions -AppleLanguages "($lang)"
done
