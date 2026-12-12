# Helping someone install CodexVoice

Read docs/setup.md and inspect install.sh before changes. This is a Mac menu bar app with two different input paths. An AI coding agent can install it. Automatic submission specifically requires Codex CLI inside Ghostty.

1. Check macOS, arm64, Xcode Command Line Tools, /usr/bin/python3, Perl and available space. Check for existing Handy, Ghostty, CodexVoice and custom Handy hooks. Never print personal settings, tokens, transcripts, filenames from session logs or audio.
2. Use a local checkout. Run bash scripts/build.sh and bash scripts/test.sh in a logged-in macOS desktop session. For installation run bash install.sh. Avoid running a second instance or interrupting an active recording. The installer prints a backup location. Preserve it and any personal word lists. Avoid sudo.
3. If dependencies are missing, explain the casks and model downloads. Respect device management and local policies. Leave microphone, Apple Events and Accessibility prompts to the user. Do not bypass macOS controls.
4. Verify the app bundle and keyboard settings. Do not send prompts or press Return in a real conversation to test. Use synthetic data. If a title is unrecognized, explain the copy fallback. Use right Option for supervised input. Right Command can submit.
5. Report what was actually verified, any remaining permission steps, the backup path and how to revert. Do not commit build artifacts or user state.
