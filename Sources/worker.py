#!/usr/bin/python3
import subprocess as sp, sys, os, json, re, hashlib, unicodedata, wave, array, math
from pathlib import Path


def call(args, timeout=4, inp=None):
    return sp.run(
        args, input=inp, stdout=sp.PIPE, stderr=sp.DEVNULL, check=True, timeout=timeout
    ).stdout.decode()


def clean(s):
    return " ".join(re.sub(r"^[\u2800-\u28ff\s]+", "", s).split())


def session(title):
    # Only compare the first user prompt of foreground Codex TUI processes.
    name = clean(title).rsplit(" | ", 1)[0].strip()
    if not name or " | " not in title:
        return ""
    found = []
    rows = call(["/bin/ps", "-axo", "pid,tty,stat,comm"]).splitlines()
    for row in rows:
        fields = row.strip().split(None, 3)
        if len(fields) != 4:
            continue
        pid, tty, state, exe = fields
        if not (
            tty.startswith("ttys") and "+" in state and os.path.basename(exe) == "codex"
        ):
            continue
        try:
            files = call(["/usr/sbin/lsof", "-nP", "-Fn", "-p", pid]).splitlines()
            logs = [
                p[1:]
                for p in files
                if p.startswith("n/")
                and "/sessions/" in p
                and "/rollout-" in p
                and p.endswith(".jsonl")
            ]
            if len(logs) != 1:
                continue
            with open(logs[0]) as f:
                for line in f:
                    j = json.loads(line).get("payload", {})
                    if j.get("role") != "user":
                        continue
                    q = clean(" ".join(v.get("text", "") for v in j.get("content", [])))
                    if not q or q.startswith(
                        (
                            "<environment_context",
                            "<permissions",
                            "<INSTRUCTIONS",
                            "<turn_aborted",
                            "# AGENTS.md",
                        )
                    ):
                        continue
                    if q == name or (
                        len(name) >= 16 and q.startswith(name.rstrip("…"))
                    ):
                        found.append(
                            hashlib.sha256((pid + tty + logs[0]).encode()).hexdigest()
                        )
                    break
        except Exception:
            continue
    return found[0] if len(found) == 1 else ""


def transcribe(path):
    with wave.open(path, "rb") as f:
        if f.getframerate() != 16000 or f.getnchannels() != 1 or f.getsampwidth() != 2:
            raise ValueError()
        raw = f.readframes(f.getnframes())
        if (
            len(raw) < 8000
            or math.sqrt(sum(x * x for x in array.array("h", raw)) / (len(raw) / 2))
            < 18
        ):
            raise ValueError()
    model = "handy-computer/Qwen3-ASR-0.6B-gguf/Qwen3-ASR-0.6B-Q8_0.gguf"
    d = json.loads(
        call(
            [
                "/Applications/Handy.app/Contents/MacOS/handy",
                "--transcribe-file",
                path,
                "--model",
                model,
                "--json",
            ],
            45,
        )
    )
    if d["model"] != model or abs(d["audio_secs"] - len(raw) / 32000) > 0.12:
        raise ValueError()
    s = call(
        [
            str(
                Path.home()
                / "Library/Application Support/com.pais.handy/hooks/cleanup.pl"
            )
        ],
        2,
        d["text"].encode(),
    )
    s = " ".join(s.split())
    if (
        not s
        or len(s) > 12000
        or s.startswith(("/", "!", "$"))
        or any(unicodedata.category(c) == "Cc" for c in s)
    ):
        raise ValueError()
    return s


if __name__ == "__main__":
    try:
        if sys.argv[1] == "session":
            print(session(sys.stdin.read()))
        elif sys.argv[1] == "preview":
            model = "handy-computer/SenseVoiceSmall-gguf/SenseVoiceSmall-Q8_0.gguf"
            data = json.loads(
                call(
                    [
                        "/Applications/Handy.app/Contents/MacOS/handy",
                        "--transcribe-file",
                        sys.argv[2],
                        "--model",
                        model,
                        "--json",
                    ],
                    4,
                )
            )
            print(" ".join(data["text"].split()))
        elif sys.argv[1] == "audio":
            print(transcribe(sys.argv[2]))
    except Exception:
        sys.exit(1)
