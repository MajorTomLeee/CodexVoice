import sys
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from Sources.engine import Engine


class WorkerTests(unittest.TestCase):
    @patch("Sources.engine.local_model", side_effect=lambda m: Path(m))
    def test_reuse_and_reload(self, resolve):
        engine = Engine()
        engine.start = Mock()
        engine.request = Mock(side_effect=[
            {"Loaded": {}}, {"Transcript": {"text": "one"}},
            {"Transcript": {"text": "two"}},
            {"Loaded": {}}, {"Transcript": {"text": "three"}},
        ])
        self.assertEqual(engine.run("small", bytes(1600)), "one")
        self.assertEqual(engine.run("small", bytes(1600)), "two")
        self.assertEqual(engine.run("large", bytes(1600)), "three")
        self.assertEqual(resolve.call_count, 2)

    def test_long_audio_keeps_all_samples(self):
        engine = Engine()
        engine.start = Mock()
        engine.model = "large"
        engine.request = Mock(return_value={"Transcript": {"text": "part"}})
        samples = 16000 * 31
        self.assertEqual(engine.run("large", bytes(samples * 2)), "part part")
        self.assertEqual(sum(len(c.args[1]) for c in engine.request.call_args_list), samples * 4)


if __name__ == "__main__":
    unittest.main()
