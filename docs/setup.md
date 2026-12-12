# Setup and troubleshooting

## Before installation

- Use an Apple Silicon Mac with macOS 14 or later and a graphical login. Run `xcode-select --install` if Swift, Git or system Python is unavailable. The build also uses /usr/bin/perl.
- Install [Homebrew](https://brew.sh) or put [Handy 0.10.3](https://github.com/cjpais/Handy/releases/tag/v0.10.3) and [Ghostty](https://ghostty.org/download) in /Applications. Homebrew installs the current casks. Newer versions can differ in their settings schema, CLI or AppleScript support.
- For background delivery use [Codex CLI](https://github.com/openai/codex) running directly in Ghostty. Custom titles, tmux, SSH, renamed sessions, new conversations and other CLI builds may prevent matching.
- Run the three commands in the [README](../README.md#install-yourself). Keep the computer online for downloads. The terminal prints the local backup directory. Finish the Handy wizard if needed. Quit Handy using its menu when prompted. Quit CodexVoice before updating.

## What changes

The installer builds an ad-hoc signed menu app at ~/Applications/CodexVoice.app. It clears a conflicting Handy transcription binding for either right modifier, selects Nemotron streaming, enables the live overlay, turns off automatic Return, built-in filler removal and post-processing, leaves existing Handy vocabulary untouched and sets the pre-paste delay to 25 ms. If you launch Handy separately, its installed transcription hook runs a local Qwen review when it can verify the WAV belongs to that transcript. A timeout or missing history falls back to Handy's text. Start with 快速模式 to skip that pass. Disabling recording retention can also disable the second pass.

Handy data lives under `~/Library/Application Support/com.pais.handy`. Existing settings and replaced hook files are copied to the printed CodexVoice-backup directory. Custom hooks are replaced, not chained. Existing words.tsv is preserved. Each line is a mistaken spelling, a literal tab, then its replacement. Rules apply after recognition and may change code or punctuation. The voice control phrases are Chinese only. The menu language doesn't force a speech language.

## Verify

1. Check that right Option fills a blank TextEdit document without sending. If prompted, enable CodexVoice in System Settings → Privacy & Security → Accessibility and Microphone.
2. Click the CodexVoice menu bar microphone → Check permissions. Check Accessibility, Microphone and Automation → Ghostty. Rebuilding may require granting access again.
3. Open a named Codex session with an empty input. Use right Command only if sending is intended. Wait for the recording indicator before speaking. The recording limit is three minutes. Very short taps, other key presses or changing apps before release can cancel. You can switch away after release. The microphone menu can cancel during transcription.
4. If you see a clipboard icon, use Copy last transcript before the next recording. For a question, focus its free-text field first. If a selection dialog is open, use its normal controls. During Action Required, auto-Return is disabled for recognized title prefixes. A change of prompt can leave text unsubmitted. Inspect the original pane before retrying.
5. On older versions of Ghostty, check that the scripting dictionary supports terminal IDs, input text and send key. If the mic menu is missing, reopen ~/Applications/CodexVoice.app. The installer does not add login items.

## Pick models and cleanup

In Handy, download compatible ASR weights. Then open the CodexVoice microphone → Models & fillers → Reload Handy models. Pick a shared caption model and a final model. Names list installed catalog entries. Verify language support and file transcription compatibility. Both keys use the same caption and final models. The Handy GUI can stay closed. A larger model may need more memory and time. The term dictionary works after ASR. If older installations show vocabulary loops, review custom words in Handy.

CodexVoice rolls a short preview, compares the beginning of available draft text with the full transcript and can retry on suspicious repetition or missing words. Detection is approximate. Short taps start capture but are discarded. A Mac or headset that takes time to open its microphone can still miss speech.

## Dock helper

The installer verifies the installed Handy signature and makes a separate local copy at ~/Library/Application Support/CodexVoice/VoiceASR.app. It sets a distinct identifier and LSBackgroundOnly and signs this helper locally for CLI jobs. The original Handy app is unchanged. The helper is not in this repository. After updating Handy, rerun bash scripts/prepare-helper.sh. Remove VoiceASR.app on uninstall.

CodexVoice keeps two local workers alive after first use, one for captions and one for the final pass. This trades idle memory for faster repeat requests. The workers use Handy 0.10.3’s internal `--transcribe-worker` pipe protocol. Other Handy versions may change it. Quit CodexVoice to release the models. The separate VoiceASR copy remains for model listing and CLI hooks.

## Accessibility after a rebuild

The default local build uses an ad hoc signature. macOS can keep a checked entry for a previous build while refusing the new executable. If that happens, remove just CodexVoice from Accessibility with the minus button. Add the installed `~/Applications/CodexVoice.app` again and enable it. Choose **Check permissions** from the mic menu. CodexVoice watches for approval for up to three minutes. Recheck after that window.

For local development, set `CODEXVOICE_SIGN_IDENTITY` to the hash of your own Apple Development identity before running `bash install.sh` or `bash scripts/build.sh`. Keep the same signing identity and bundle identifier across updates. `CODEXVOICE_BUNDLE_ID` is an optional override for an existing custom install. A change of signing identity can require fresh consent. Leave both unset for a standard install without a developer certificate.

## Privacy

Outside Ghostty, CodexVoice uses macOS Accessibility to identify the original focused text element. It tries direct insertion or temporarily uses the pasteboard for a targeted paste. The previous clipboard is restored if unchanged. Clipboard managers may retain copied text. Switching fields or an unavailable Accessibility API can require Copy last transcript. Per-app Return is off by default. Other apps require a verified foreground text area. If you explicitly enable Lark, a successful Paste menu action in an opaque foreground window may trigger Return after 550 ms without checking the chat or existing draft. The keyboard paste fallback does not trigger Return in that mode. Avoid passwords, approval dialogs and untrusted panes.

- CodexVoice polls modifier state and a key-down count for hotkey conflicts. It records on right Option or right Command. Only right Command can submit. Temporary WAV files in its local app support directory are removed after processing. A crash may leave clips until next launch. The last result is held in memory. Local status files contain status or timing.
- To check the target, it reads Ghostty titles, foreground process information and the start of candidate local Codex session JSONL files to compare their initial user messages. This is a heuristic. Only use auto-send in trusted, idle panes. It cannot tell if there is existing unsent text or a pending approval without a recognized title.
- Handy may keep local audio, transcript history and logs according to its own settings. OS permissions, logs and model licenses are independent. The transcription pipeline runs locally. Sending to an AI service transmits the text according to that service's configuration. Local transcription does not prevent nearby people from hearing your voice.

## Update or uninstall

Quit both apps. To update, run `git pull --ff-only` and `bash install.sh` from the checkout. To roll back, move ~/Applications/CodexVoice.app to Trash, restore previous.bundle from the desired backup as CodexVoice.app if present, and restore settings_store.json and the original hook files from that backup. Remove installed hooks/transcription, hooks/cleanup.pl, hooks/speech_guard.py, hooks/voice-preview, hooks/voice-final, hooks/keep-fillers and hooks/words.tsv only when they had no predecessor and you no longer need them. Keep personal dictionary edits. Remove unused models in Handy. Uninstall Handy or Ghostty separately only if wanted.

## Models

The [manifest](../scripts/models.tsv) pins SHA-256 digests. Check the individual terms before downloading or deploying at work.

- [SenseVoice Small](https://huggingface.co/handy-computer/SenseVoiceSmall-gguf) for both caption modes
- [Qwen3-ASR 0.6B](https://huggingface.co/handy-computer/Qwen3-ASR-0.6B-gguf) for final transcription
- [Nemotron Streaming 3.5](https://huggingface.co/handy-computer/nemotron-3.5-asr-streaming-0.6b-gguf) for Handy streaming
