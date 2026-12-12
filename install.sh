#!/bin/bash
# Build locally. No sudo, signing account or GitHub token required.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "Requires an Apple Silicon Mac."; exit 1; }
xcrun --find swiftc >/dev/null || { echo 'Run xcode-select --install first.'; exit 1; }
handy="/Applications/Handy.app"
root="$HOME/Library/Application Support/com.pais.handy"
dest="$HOME/Applications/CodexVoice.app"
settings="$root/settings_store.json"
if pgrep -x CodexVoice >/dev/null; then echo 'Quit CodexVoice in the menu bar first.'; exit 1; fi
if [[ ! -d "$handy" || ! -d /Applications/Ghostty.app ]]; then
  command -v brew >/dev/null || { echo 'Install Homebrew or install Handy and Ghostty first.'; exit 1; }
  [[ -d "$handy" ]] || brew install --cask handy
  [[ -d /Applications/Ghostty.app ]] || brew install --cask ghostty
fi
if ! command -v codex >/dev/null; then
  echo 'Install Codex CLI and sign in for right Option auto-send. Right Command still works.'
fi
"$handy/Contents/MacOS/handy" --help | grep -- '--transcribe-file' >/dev/null || { echo "Handy CLI missing. Use v0.10.3."; exit 1; }
bash scripts/build.sh
bash scripts/prepare-helper.sh
mkdir -p "$root/models" "$HOME/Applications"
while read -r model revision digest; do
  name="$model-Q8_0.gguf"
  file="$root/models/$name"
  if [[ ! -f "$file" ]]; then
    echo "Downloading $model"
    curl -fL --retry 3 --connect-timeout 20 "https://huggingface.co/handy-computer/$model-gguf/resolve/$revision/$name" -o "$file.part"
    [[ "$(shasum -a 256 "$file.part" | cut -d' ' -f1)" == "$digest" ]] || { echo "Bad download: $name"; exit 1; }
    mv "$file.part" "$file"
  else
    [[ "$(shasum -a 256 "$file" | cut -d' ' -f1)" == "$digest" ]] || { echo "Unexpected local file: $file"; exit 1; }
  fi
done < scripts/models.tsv
if [[ ! -f "$settings" ]] || ! /usr/bin/python3 -c 'import sys,json;sys.exit(not json.load(open(sys.argv[1]))["settings"].get("onboarding_completed"))' "$settings"; then
  open "$handy"
  echo 'Complete Handy setup, grant permissions, and choose Nemotron Streaming 3.5 if prompted.'
  for i in {1..180}; do
    if [[ -f "$settings" ]] && /usr/bin/python3 -c 'import sys,json;sys.exit(not json.load(open(sys.argv[1]))["settings"].get("onboarding_completed"))' "$settings" 2>/dev/null; then break; fi
    sleep 2
  done
  /usr/bin/python3 -c 'import sys,json;sys.exit(not json.load(open(sys.argv[1]))["settings"].get("onboarding_completed"))' "$settings" || { echo 'Complete setup and run again.'; exit 1; }
fi
if pgrep -x handy >/dev/null; then
  echo 'Finish any recording and quit Handy from the menu bar to continue.'
  while pgrep -x handy >/dev/null; do sleep 1; done
fi
[[ -f "$settings" ]] || { echo 'Open Handy once, finish onboarding, then rerun.'; exit 1; }
backup=$(mktemp -d "$root/CodexVoice-backup.XXXXXX")
echo "Backup: $backup"
cp "$settings" "$backup/"
mkdir -p "$root/hooks"
for f in transcription cleanup.pl speech_guard.py words.tsv; do
  if [[ -f "$root/hooks/$f" ]]; then cp "$root/hooks/$f" "$backup/"; fi
done
/usr/bin/python3 scripts/configure.py "$settings"
install -m 600 hooks/speech_guard.py "$root/hooks/"
install -m 700 hooks/transcription hooks/cleanup.pl "$root/hooks/"
if [[ ! -e "$root/hooks/words.tsv" ]]; then cp hooks/words.tsv "$root/hooks/"; fi
if [[ -e "$dest" ]]; then mv "$dest" "$backup/previous.bundle"; fi
ditto .build/CodexVoice.app "$dest"
open "$handy"
open "$dest"
echo 'Open the microphone menu → Check permissions. Test right Command first.'
