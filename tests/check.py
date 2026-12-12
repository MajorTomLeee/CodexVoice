import subprocess, json, tempfile, sys, unittest
from pathlib import Path
from unittest.mock import patch

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root))
from Sources import worker
from scripts.configure import configure


class Checks(unittest.TestCase):
    def test_cleanup(self):
        for s, expected in [
            ("保留原文，呃，我我想改首页。", "呃，我我想改首页。"),
            (
                "先备份。改首页，这句重来，改登录页，不改后端。",
                "先备份。改登录页，不改后端。",
            ),
            ("Clowcode 和 Tywin CSS", "Claude Code 和 Tailwind CSS"),
            ("/src/sensevoice.py", "/src/sensevoice.py"),
            ("日本語のテスト", "日本語のテスト"),
        ]:
            self.assertEqual(
                subprocess.check_output(
                    [str(root / "hooks/cleanup.pl")], input=s.encode()
                ).decode(),
                expected,
            )

    def test_config(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "settings.json"
            p.write_text(
                json.dumps(
                    {
                        "settings": dict(
                            settings_schema_version=3,
                            bindings={"transcribe": {"current_binding": "CmdRight"}},
                            custom_words=["Example"],
                            theme="light",
                        )
                    }
                )
            )
            configure(p)
            before = p.read_bytes()
            configure(p)
            self.assertEqual(before, p.read_bytes())
            s = json.loads(before)["settings"]
            self.assertIn("Example", s["custom_words"])
            self.assertFalse(s["auto_submit"])
            self.assertEqual(s["theme"], "light")
            self.assertEqual(s["bindings"]["transcribe"]["current_binding"], "")

    def test_session(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "sessions/rollout-sample.jsonl"
            p.parent.mkdir()
            p.write_text(
                json.dumps(
                    {
                        "payload": {
                            "role": "user",
                            "content": [{"text": "My sample task"}],
                        }
                    }
                )
            )
            ps = "123 ttys001 S+ /bin/codex\n"

            def fake(args):
                return ps if args[0] == "/bin/ps" else "n" + str(p)

            with patch.object(worker, "call", side_effect=fake):
                title = "⠙ My sample task | demo"
                self.assertTrue(worker.session(title))
                self.assertFalse(worker.session("zsh"))
                self.assertFalse(worker.session("Other | demo"))
                ps += "124 ttys002 S+ /bin/codex\n"
                self.assertFalse(worker.session(title))


if __name__ == "__main__":
    unittest.main()
