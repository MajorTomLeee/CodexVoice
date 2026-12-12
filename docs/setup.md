# Setup and troubleshooting

## Before installation

- Use an Apple Silicon Mac with macOS 14 or later and a graphical login. Run `xcode-select --install` if Swift, Git or system Python is unavailable. The build also uses /usr/bin/perl.
- Install [Homebrew](https://brew.sh) or put [Handy 0.10.3](https://github.com/cjpais/Handy/releases/tag/v0.10.3) and [Ghostty](https://ghostty.org/download) in /Applications. Homebrew installs the current casks. Newer versions can differ in their settings schema, CLI or AppleScript support.
- For background delivery use [Codex CLI](https://github.com/openai/codex) running directly in Ghostty. Custom titles, tmux, SSH, renamed sessions, new conversations and other CLI builds may prevent matching.
- Run the three commands in the [README](../README.md#install-yourself). Keep the computer online for downloads. The terminal prints the local backup directory. Finish the Handy wizard if needed. Quit Handy using its menu when prompted. Quit CodexVoice before updating.

## What changes

The installer builds an ad-hoc signed menu app at ~/Applications/CodexVoice.app. It sets Handy's push-to-talk key to right Command, selects Nemotron streaming, enables the live overlay, turns off automatic Return, built-in filler removal and post-processing, merges technical terms and sets the pre-paste delay to 25 ms. The installed transcription hook runs a local Qwen review when it can verify the WAV belongs to that transcript. A timeout or missing history falls back to Handy's text. Start with 快速模式 to skip that pass. Disabling recording retention can also disable the second pass.

Handy data lives under `~/Library/Application Support/com.pais.handy`. Existing settings and replaced hook files are copied to the printed CodexVoice-backup directory. Custom hooks are replaced, not chained. Existing words.tsv is preserved. Each line is a mistaken spelling, a literal tab, then its replacement. Rules apply after recognition and may change code or punctuation. The voice control phrases are Chinese only. The menu language doesn't force a speech language.

## Verify

1. Check that right Command fills a blank TextEdit document without sending. If prompted, enable Handy in System Settings → Privacy & Security → Accessibility and Microphone.
2. Click the CodexVoice menu bar microphone → Check permissions. Check Microphone and Automation → Ghostty. Rebuilding may require granting access again.
3. Open a named Codex session with an empty input. Use right Option only if sending is intended. Wait for the recording indicator before speaking. The right Option limit is three minutes. Very short taps, other key presses or changing apps before release can cancel. You can switch away after release. The microphone menu can cancel during transcription.
4. If you see a clipboard icon, use Copy last transcript before the next recording. For a question, focus its free-text field first. If a selection dialog is open, use its normal controls. During Action Required, auto-Return is disabled for recognized title prefixes. A change of prompt can leave text unsubmitted. Inspect the original pane before retrying.
5. On older versions of Ghostty, check that the scripting dictionary supports terminal IDs, input text and send key. If the mic menu is missing, reopen ~/Applications/CodexVoice.app. The installer does not add login items.

## Privacy

- CodexVoice polls modifier state and a key-down count for hotkey conflicts. It records on right Option in Ghostty. Temporary WAV files in its local app support directory are removed after processing. A crash may leave clips until next launch. The last result is held in memory. Local status files contain status or timing.
- To check the target, it reads Ghostty titles, foreground process information and the start of candidate local Codex session JSONL files to compare their initial user messages. This is a heuristic. Only use auto-send in trusted, idle panes. It cannot tell if there is existing unsent text or a pending approval without a recognized title.
- Handy may keep local audio, transcript history and logs according to its own settings. OS permissions, logs and model licenses are independent. The transcription pipeline runs locally. Sending to an AI service transmits the text according to that service's configuration. Local transcription does not prevent nearby people from hearing your voice.

## Update or uninstall

Quit both apps. To update, run `git pull --ff-only` and `bash install.sh` from the checkout. To roll back, move ~/Applications/CodexVoice.app to Trash, restore previous.bundle from the desired backup as CodexVoice.app if present, and restore settings_store.json and the original hook files from that backup. Remove installed hooks/transcription, hooks/cleanup.pl and hooks/words.tsv only when they had no predecessor and you no longer need them. Keep personal dictionary edits. Remove unused models in Handy. Uninstall Handy or Ghostty separately only if wanted.

## Models

The [manifest](../scripts/models.tsv) pins SHA-256 digests. Check the individual terms before downloading or deploying at work.

- [SenseVoice Small](https://huggingface.co/handy-computer/SenseVoiceSmall-gguf) for right Option captions
- [Qwen3-ASR 0.6B](https://huggingface.co/handy-computer/Qwen3-ASR-0.6B-gguf) for final transcription
- [Nemotron Streaming 3.5](https://huggingface.co/handy-computer/nemotron-3.5-asr-streaming-0.6b-gguf) for Handy streaming
