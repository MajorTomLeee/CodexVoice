"""Modify only the reviewed Handy settings. Handy must be stopped first."""

import json, os, sys
from pathlib import Path


def configure(path):
    data = json.loads(path.read_bytes())
    s = data["settings"]
    if s.get("settings_schema_version") != 3:
        raise ValueError("Unsupported Handy settings schema. Use Handy 0.10.3.")
    s["bindings"]["transcribe"]["current_binding"] = "CmdRight"
    s.update(
        shortcut_activation="push_to_talk",
        keyboard_implementation="handy_keys",
        selected_model="handy-computer/nemotron-3.5-asr-streaming-0.6b-gguf/nemotron-3.5-asr-streaming-0.6b-Q8_0.gguf",
        overlay_style="live",
        auto_submit=False,
        post_process_enabled=False,
        paste_delay_ms=25,
        filler_word_removal_enabled=False,
    )
    if not s.get("spoken_languages"):
        s["spoken_languages"] = ["zh", "en", "ja"]
    s["custom_words"] = list(
        dict.fromkeys(
            s.get("custom_words", [])
            + [
                "Codex",
                "Ghostty",
                "Handy",
                "SenseVoice",
                "Qwen",
                "GitHub",
                "TypeScript",
                "React",
                "Next.js",
                "Tailwind CSS",
                "Docker",
                "Claude Code",
                "GitHub Actions",
            ]
        )
    )
    tmp = path.with_suffix(".codexvoice.tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2))
    os.replace(tmp, path)


if __name__ == "__main__":
    os.umask(0o077)
    configure(Path(sys.argv[1]))
