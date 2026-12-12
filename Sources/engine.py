"""Persistent local Handy 0.10.3 worker over inherited pipes. No network listener."""

import array
import json
import os
from pathlib import Path
import struct
import subprocess
import wave


def local_model(model):
    rel = Path(model)
    if rel.is_absolute() or ".." in rel.parts or not rel.name:
        raise ValueError("invalid model")
    home = Path.home()
    directory = home / "Library/Application Support/com.pais.handy/models"
    for p in [directory / rel.name, directory / rel]:
        if p.is_file():
            return p
    if len(rel.parts) == 3:
        cache = Path(
            os.environ.get(
                "HF_HUB_CACHE",
                str(
                    Path(os.environ.get("HF_HOME", str(home / ".cache/huggingface")))
                    / "hub"
                ),
            )
        )
        repo = cache / ("models--" + "--".join(rel.parts[:2]))
        for p in sorted(
            (repo / "snapshots").glob("*/" + rel.name),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        ):
            if p.is_file():
                return p
    raise FileNotFoundError(model)


def frame(part):
    return struct.pack("<I", len(part)) + part


class Engine:
    def __init__(self):
        self.proc = None
        self.model = None

    def close(self):
        if self.proc:
            self.proc.stdin.close()
            try:
                self.proc.wait(timeout=1)
            except subprocess.TimeoutExpired:
                self.proc.kill()
                self.proc.wait()
            self.proc.stdout.close()
        self.proc = None
        self.model = None

    def request(self, body, pcm=b""):
        self.proc.stdin.write(frame(json.dumps(body).encode()) + frame(pcm))
        self.proc.stdin.flush()

        def receive():
            size = struct.unpack("<I", self.proc.stdout.read(4))[0]
            if size > 32 * 1024 * 1024:
                raise ValueError("bad frame")
            return self.proc.stdout.read(size)

        result = json.loads(receive())
        receive()
        return result

    def start(self):
        if self.proc and self.proc.poll() is None:
            return
        self.close()
        self.proc = subprocess.Popen(
            ["/Applications/Handy.app/Contents/MacOS/handy", "--transcribe-worker"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        )
        if "Hello" not in self.request({"Hello": {"list_devices": False}}):
            raise RuntimeError("protocol")

    def run(self, model, raw):
        self.start()
        if self.model != model:
            loaded = self.request(
                {
                    "Load": {
                        "path": str(local_model(model)),
                        "backend": "Auto",
                        "device": "Auto",
                    }
                }
            )
            if "Loaded" not in loaded:
                raise RuntimeError("load")
            self.model = model
        chunks = []
        samples = array.array("h", raw)
        begin = 0
        while begin < len(samples):
            end = min(len(samples), begin + 16000 * 28)
            if end < len(samples):
                end = (
                    min(
                        range(end - 16000 * 4, end, 320),
                        key=lambda i: sum(abs(v) for v in samples[i : i + 320]),
                    )
                    + 160
                )
            data = array.array("f", (n / 32768 for n in samples[begin:end])).tobytes()
            result = self.request({"Run": {"options": {}}}, data)
            chunks.append(result["Transcript"]["text"].strip())
            begin = end
        return " ".join(chunks).strip()
