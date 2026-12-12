"""Local checks only. Never store audio or rejected text."""

import re
import unicodedata


def compact(text):
    return "".join(
        c for c in unicodedata.normalize("NFKC", text).casefold() if c.isalnum()
    )


def suspicious(text, words=()):
    s = compact(text)
    if len(s) < 18:
        return False
    # Repeated long phrases or a long ordered run through the prompt vocabulary.
    if re.search(r"(.{6,512}?)\1\1", s):
        return True
    stock = (
        "Codex Handy SenseVoice Typeless Qwen ChatGPT GitHub TypeScript React Next.js Supabase".split()
        + ["Tailwind CSS", "Claude Code", "Docker", "GitHub Actions"]
    )
    for vocab in (stock, words):
        tokens = [compact(w) for w in vocab if isinstance(w, str)][:512]
        for i in range(len(tokens) - 5):
            sequence = "".join(tokens[i : i + 6])
            if len(sequence) >= 18 and sequence in s:
                return True
    return False


def missing_prefix(draft, final):
    a, b = compact(draft), compact(final)
    if not a or not b or a.startswith(b) or b.startswith(a):
        return False
    # A strong overlap after a dropped prefix. Don't invent text from the draft.
    for n in range(1, min(13, len(a) - 2)):
        width = min(10, len(a) - n, len(b))
        if width >= 3 and a[n : n + width] == b[:width]:
            return True
    return False


def selected(role, default):
    from pathlib import Path

    path = (
        Path.home()
        / "Library/Application Support/com.pais.handy/hooks"
        / ("voice-" + role)
    )
    try:
        value = path.read_text().strip()
        if (
            value
            and len(value) < 512
            and not value.startswith("-")
            and "\n" not in value
        ):
            return value
    except OSError:
        pass
    return default


def handy_cli():
    from pathlib import Path

    helper = (
        Path.home()
        / "Library/Application Support/CodexVoice/VoiceASR.app/Contents/MacOS/handy"
    )
    return (
        str(helper)
        if helper.is_file()
        else "/Applications/Handy.app/Contents/MacOS/handy"
    )
