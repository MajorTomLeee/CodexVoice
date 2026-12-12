# CodexVoice

**Dictate a coding task in one Ghostty pane, release right Option, and move on to another pane.** CodexVoice transcribes on your Mac and targets the Codex CLI session you were using when you released the key.

[简体中文](docs/zh-CN.md) · [日本語](docs/ja.md) · [Install and troubleshoot](docs/setup.md) · [Instructions for coding agents](AGENTS.md)

Early release for Apple Silicon macOS. Independent community project. The menu and caption settings follow your Mac's language (English, Simplified Chinese, Japanese).

## Why use it?

Imagine explaining a layout fix in pane A, then switching to review a diff in pane B. A dictation app that pastes into the focused window when transcription finishes could put your prompt over the diff. **Right Option remembers pane A**. A different shortcut lets you review sensitive instructions first.

| Hold | While speaking | On release |
| --- | --- | --- |
| Right ⌘ Command | Handy shows a streaming draft | Handy pastes into the focused field after local review. Stay there, check it, press Return yourself. |
| Right ⌥ Option | Draggable captions in Ghostty | Captures the pane, transcribes the full recording and attempts to submit to that Codex session. You can switch away. |

- **Separate speed from accuracy.** Right Option refreshes a rolling draft of the last 12 seconds with SenseVoice. Qwen3-ASR 0.6B takes a second pass over the entire recording after release. Longer recordings take longer to finalize.
- **Speak corrections.** In Chinese, try “改首页，这句重来，改登录页，不改后端。” The cleanup rule keeps “改登录页，不改后端。” Use “保留原文” at the start to skip cleanup. The supplied dictionary fixes recurring names such as “Clowcode” → “Claude Code”.
- **Readable captions.** Drag anywhere, resize text from 16 to 32 pt, choose 1–4 lines and tune opacity. Settings apply to right Option. Handy controls its own overlay.
- **Local audio processing.** No transcription API key. Once submitted, text goes to your configured coding service as usual. See [data handling](docs/setup.md#privacy).

## Install with a coding assistant

Paste this into Codex CLI, Claude Code, Cursor or another coding assistant on your Mac.

> Install https://github.com/MajorTomLeee/CodexVoice on this Mac. Read AGENTS.md and docs/setup.md, inspect install.sh, check compatibility and preserve my existing Handy configuration. Build locally and run the tests. Explain any permissions I must grant. Do not send a real prompt as a test.

These tools can **help install** the project. Automatic delivery currently targets **Codex CLI in Ghostty only**. For other editors use right Command.

## Install yourself

Requires Apple Silicon, macOS 14+, Xcode Command Line Tools, and Homebrew if Handy or Ghostty is missing. Tested on macOS 26.4 with Handy 0.10.3 and Ghostty 1.3.1. Have about 3 GB free. The installer builds locally, fetches three checksum-verified model files (~1.85 GB), backs up and edits Handy settings and installs two hooks. Review [setup](docs/setup.md) first if Handy is customized.

```bash
git clone https://github.com/MajorTomLeee/CodexVoice.git
cd CodexVoice
bash install.sh
```

Complete Handy onboarding if prompted and quit Handy when the installer asks. Open the microphone menu → **Check permissions**. Give Handy microphone and Accessibility access. Allow CodexVoice to use the microphone and control Ghostty. Install and sign in to Codex CLI separately.

**First test** — Open an empty text document and hold right Command. For right Option, use an established, idle Codex conversation with an empty composer. Wait for its title to reflect the first prompt. Hold the key until the mic appears, dictate a harmless greeting, then release. Esc cancels recording.

**Auto-send can submit existing drafts.** Matching uses the pane ID, title and local process/session metadata. It cannot inspect the current composer or prove which dialog is visible. If the title signals Action Required, the app attempts text-only input in the same foreground pane. Ambiguous matches fall back to **Copy last transcript**. Use right Command for sensitive tasks, approvals and destructive actions.

## Development

```bash
bash scripts/build.sh
bash scripts/test.sh
```

[MIT](LICENSE) covers the code in this repository. Handy, Ghostty, Codex and model weights are separate projects with their own terms. No models or conversation data are shipped.
