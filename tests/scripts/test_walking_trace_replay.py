import tempfile
import unittest
from pathlib import Path

from tools.validation.replay_walking import recordings, replay


class WalkingTraceTests(unittest.TestCase):
    def test_import_separates_recorded_intervals_and_keeps_elapsed_game_time(self):
        with tempfile.TemporaryDirectory() as work:
            path = Path(work) / "SavedVariables.lua"
            path.write_text('data = {"APRWalk1/1/1.0.0.1/9/0/10/20/30",'
                            '"APRWalk1/1/1.0.0.1/9/2.5/11/20/30",'
                            '"APRWalk1/2/1.0.0.1/8/0/80/90/40"}')
            traces = recordings(path)
        self.assertEqual(list(traces), [1, 2])
        self.assertEqual(traces[1]["points"], [[10, 20, 30], [11, 20, 30]])
        self.assertEqual(traces[1]["seconds"], [0, 2.5])
        self.assertEqual(traces[2]["world"], 8)

    def test_gaps_and_blocked_ascents_are_checked_separately(self):
        class Fixture:
            digest = "fixture"

            def run(self, world, a, b, segment=False):
                if segment and b[2] > a[2]:
                    return "no_path", []
                return "ready", [a, b]

        a, b, c = [0, 0, 0], [1, 0, 0], [12, 0, 0]
        trace = dict(build="fixture", world=1, evidence="geometry", points=[a, b, c],
                     blocked=[[a, [0, 0, 10]]])
        result = replay(Fixture(), trace)
        self.assertEqual([s["state"] for s in result["samples"]], ["ready", "sampling_gap"])
        self.assertEqual(result["blockedAscents"][0]["state"], "no_path")
        self.assertIsNone(result["recordedSeconds"])
        trace.update(evidence="recording", seconds=[2, 3, 5])
        self.assertEqual(replay(Fixture(), trace)["recordedSeconds"], 3)
