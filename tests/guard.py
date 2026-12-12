import sys, tempfile, json, wave, unittest, subprocess
from pathlib import Path
from unittest.mock import patch
from io import StringIO

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root))
from hooks.speech_guard import suspicious, missing_prefix
from Sources import worker


class Guard(unittest.TestCase):
    def test_loop(self):
        self.assertTrue(
            suspicious("Typeless Qwen ChatGPT GitHub TypeScript React Next.js")
        )
        self.assertTrue(suspicious("测试一下重复内容。" * 3))
        self.assertFalse(suspicious("请在 Next.js 项目里使用 React 和 TypeScript。"))

    def test_prefix(self):
        self.assertTrue(missing_prefix("不要改这个首页", "改这个首页。"))
        self.assertFalse(missing_prefix("请把它改成", "请把它改成蓝色"))

    def test_retry(self):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d) / "test.wav"
            with wave.open(str(f), "wb") as w:
                w.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
                w.writeframes(b"\x01\x02" * 16000)

            def mock(args, *rest):
                if len(args) == 1:
                    return rest[1].decode()
                with wave.open(args[2]) as w:
                    secs = w.getnframes() / 16000
                return json.dumps(
                    dict(model=args[4], audio_secs=secs, text=next(outputs))
                )

            with patch.object(worker, "call", side_effect=mock):
                outputs = iter(["改这个首页", "不要改这个首页"])
                with patch("sys.stdin", StringIO("不要改这个首页")):
                    self.assertEqual(worker.transcribe(str(f)), "不要改这个首页")
                outputs = iter(["改这个首页"] * 2)
                with patch("sys.stdin", StringIO("不要改这个首页")):
                    with self.assertRaises(ValueError):
                        worker.transcribe(str(f))

    def test_fillers(self):
        with tempfile.TemporaryDirectory() as d:
            folder = Path(d)
            script = folder / "cleanup.pl"
            script.write_bytes((root / "hooks/cleanup.pl").read_bytes())
            (folder / "words.tsv").write_text("")

            def apply():
                return subprocess.check_output(
                    ["/usr/bin/perl", str(script)], input="嗯，我我想改首页。".encode()
                ).decode()

            self.assertEqual(apply(), "我想改首页。")
            (folder / "keep-fillers").touch()
            self.assertEqual(apply(), "嗯，我我想改首页。")


unittest.main()
