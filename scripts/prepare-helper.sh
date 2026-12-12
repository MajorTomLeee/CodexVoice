#!/bin/bash
set -euo pipefail
umask 077
source_app=/Applications/Handy.app
root="$HOME/Library/Application Support/CodexVoice"
mkdir -p "$root"
stage=$(mktemp -d "$root/prepare.XXXXXXXX")
helper="$stage/VoiceASR.app"
codesign --verify --strict "$source_app"
ditto "$source_app" "$helper"
info="$helper/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string io.github.majortomleee.CodexVoice.ASR "$info"
plutil -replace LSBackgroundOnly -bool YES "$info"
codesign --force --sign - "$helper"
codesign --verify --strict "$helper"
"$helper/Contents/MacOS/handy" --help | grep -- --transcribe-file >/dev/null
if [[ -d "$root/VoiceASR.app" ]]; then mv "$root/VoiceASR.app" "$stage/old.bundle"; fi
mv "$helper" "$root/VoiceASR.app"
if [[ -d "$stage/old.bundle" ]]; then rm -rf "$stage/old.bundle"; fi
rmdir "$stage"
