# CodexVoice

**Speak a task in pane A. Review the diff in B while your Mac transcribes.**

Open-source voice input for macOS, built on [Handy](https://github.com/cjpais/Handy). Dictate into desktop clients, browsers, editors and terminals. In **Ghostty + Codex CLI**, release the key and switch panes while your Mac finishes the prompt.

[简体中文](docs/zh-CN.md) · [日本語](docs/ja.md) · [Installation & privacy](docs/setup.md) · [AI agent setup](AGENTS.md)

[**Try the interactive demo**](https://majortomleee.github.io/CodexVoice/?lang=en) · [中文演示](https://majortomleee.github.io/CodexVoice/?lang=zh) · [Copy an install prompt](https://majortomleee.github.io/CodexVoice/?lang=en#install) · [Share cards](docs/share.md)

[![CodexVoice demo illustration — dictate in Ghostty pane A and keep working in B](docs/share-en.png)](https://majortomleee.github.io/CodexVoice/?lang=en)

## Two keys, two ways to finish

| Hold one key | What happens when you let go |
| --- | --- |
| **Right ⌥ · Type** | CodexVoice inserts text without Return. Keep the original input focused, review and send manually. |
| **Right ⌘ · Send to Codex** | In a matched Ghostty Codex session, capture the pane on release and submit there after transcription. Other clients default to foreground insertion. |

**Example** — Dictate a layout fix in pane A, release right Command, and review the diff in pane B. The prompt is addressed to A. If the original session can't be verified, check the microphone menu for **Copy last transcript**. Use right Option for sensitive instructions and review any draft before sending.

Both keys use one draggable panel. Choose Graphite, Paper, Ocean or Plum in **Microphone → Captions**. The theme, position, text size and opacity apply to both modes. Ghostty can queue up to four right Command jobs for sequential processing.

**Multiple displays.** In **Microphone → Captions → Display**, **Follow input** (default) shows captions on the screen containing the text cursor, field or focused window, in that order. When none is available, the pointer screen is used. **Fixed position** pins the panel to the display and spot you drag it to. The two modes remember positions separately. A disconnected pinned screen falls back to the primary display.

![The four shared caption themes with Chinese sample text](docs/skins.png)

## A small model for feedback. A second model for the final words.

A fast draft tells you whether the mic caught “change the login page”. After release, the final model hears the entire clip, including “leave the backend alone”. It's a fresh speech recognition pass, so wording can change. No language-model rewriting service is required.

| Stage | Recommended defaults | Change it |
| --- | --- | --- |
| Live captions | SenseVoice Small (~241 MiB) refreshes the last 12 seconds for both keys. | Microphone → **Models & fillers** → Live captions. |
| Final transcription | Qwen3-ASR 0.6B (~811 MiB) on the full recording. Try 1.7B for another accuracy/latency trade-off. | **Final pass** applies to both keys. |
| Your wording | Optional Chinese filler and repeat removal, spoken restarts and editable spelling rules. | Toggle cleanup, or begin with “保留原文” to keep model output for that recording. |

**Bring your own models.** Download compatible speech recognition models in Handy, choose **Reload Handy models**, then pair the ones you like. The menu uses Handy's installed catalog. Only models supported by Handy's file transcription engine work for the final pass. Live support and languages vary. Longer recordings take longer to finalize.

## Where it works

- **Desktop & web** — Try right Option in an accessible foreground text field. Keep the same field focused until insertion finishes.
- **Editors & terminals** — Use the same dictation in Cursor, VS Code, Claude Code, Terminal or iTerm2. Stay in the original input. Custom controls vary, and some require copying the result. These are target workflows, not a certification of every app.
- **Background send** — Currently limited to matching Codex CLI sessions in Ghostty. Other clients default to text only. Optional foreground Return is described below. The app cannot inspect existing drafts or reliably identify every dialog.

### Client compatibility

Both keys share one background process per model role, keeping the models in memory until quit. If Feishu receives no text, choose **Check permissions** in the mic menu and allow **CodexVoice** under Privacy & Security → Accessibility. CodexVoice tries the app’s Paste menu, then ⌘V if the menu is unavailable. Check the field before retrying.

Both keys use macOS Accessibility. Keep the destination in front. In **Feishu / Lark**, if the editor is hidden from Accessibility, the app can target a stable window for paste. Click the intended input first, then leave it untouched until text appears. A window match cannot prove which chat or field is selected, so Return is off by default. For right Command only, if you enable **Send Return in apps → Lark**, a successful Paste menu action can trigger Return in the same foreground window without checking the recipient or contents. Existing drafts may also be sent. Use an empty chat box and keep the keyboard and mouse idle. A clipboard icon means you can copy the transcript manually.

**Send Return in apps** is off by default. For ChatGPT, Claude, Codex Desktop, Lark or WeChat you can enable it per app. Outside the Lark window fallback, it requires a readable empty text area and a match of the inserted text before requesting Return. Custom editors may support paste only. Return follows the app's own settings. Enable this only where you intend to submit, since it can also activate another action.

## Made for spoken instructions

- **Correct yourself out loud.** “改首页，这句重来，改登录页” becomes “改登录页” when the restart phrase is recognized. Chinese editing commands depend on punctuation. The interface follows macOS in English, Simplified Chinese or Japanese.
- **Keep or clean up your speech.** Keep hesitations for quotes, or clean common Chinese fillers and repeated words. Fix recurring names in a local tab-separated dictionary.
- **Read at a glance.** Drag the shared panel, choose 16–32 pt text, 1–4 lines and background opacity.
- **Catch suspicious results.** CodexVoice retries a likely missing opening or vocabulary loop with different silence padding. Persistent suspect results are withheld. These checks are heuristic.
- **Local speech recognition.** No transcription API key. Text submitted to a coding assistant still goes to its configured service. [How audio, clipboard and session data are handled](docs/setup.md#privacy).

## Install with a coding assistant

Paste this into Codex CLI, Claude Code, Cursor or another coding assistant on your Mac.

> Install https://github.com/MajorTomLeee/CodexVoice on this Mac. Read AGENTS.md and docs/setup.md, inspect install.sh, check compatibility and preserve my existing Handy configuration. Build locally and run the tests. Explain any permissions I must grant. Do not send a real prompt as a test.

These tools can **help install** the project. Background delivery currently targets **Codex CLI in Ghostty only**. For other editors use right Option.

## Install yourself

Requires Apple Silicon, macOS 14+, Xcode Command Line Tools, and Homebrew if Handy or Ghostty is missing. Tested on macOS 26.4 with Handy 0.10.3 and Ghostty 1.3.1. Have about 3 GB free. The installer builds locally, fetches three checksum-verified model files (~1.85 GB), backs up and edits Handy settings and installs two hooks. Review [setup](docs/setup.md) first if Handy is customized.

```bash
git clone https://github.com/MajorTomLeee/CodexVoice.git
cd CodexVoice
bash install.sh
```

Complete Handy onboarding if prompted and quit Handy when the installer asks. Open the microphone menu → **Check permissions**. Grant both apps microphone and Accessibility access. Allow CodexVoice to use the microphone and control Ghostty. Install and sign in to Codex CLI separately.

**First test** — Open an empty text document and hold right Option. For right Command, use an established, idle Codex conversation with an empty composer. Wait for its title to reflect the first prompt. Hold the key until the mic appears, dictate a harmless greeting, then release. Esc cancels recording.

**Auto-send can submit existing drafts.** Matching uses the pane ID, title and local process/session metadata. It cannot inspect the current composer or prove which dialog is visible. If the title signals Action Required, the app attempts text-only input in the same foreground pane. Ambiguous matches fall back to **Copy last transcript**. Use right Option for sensitive tasks, approvals and destructive actions.

## Development

```bash
bash scripts/build.sh
bash scripts/test.sh
```

[MIT](LICENSE) covers the code in this repository. Handy, Ghostty, Codex and model weights are separate projects with their own terms. No models or conversation data are shipped.
