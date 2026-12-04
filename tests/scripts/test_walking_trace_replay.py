import hashlib
import json
import tempfile
import unittest
from pathlib import Path

from tools.validation.replay_walking import Reader, recordings, replay


class WalkingTraceTests(unittest.TestCase):
    def test_reader_replays_verified_base_on_a_different_trace_build(self):
        source_build, trace_build = "1.0.0.1", "1.0.0.2"
        with tempfile.TemporaryDirectory() as work:
            catalog = Path(work)
            shared, world = "Nav/Shared", "Nav/Nav0"
            files = {
                "Terrain.xml": (
                    b'<Ui><Script file="Nav/Shared/RecordedFloorHints.lua"/>'
                    b'<Script file="Nav/Nav0/Nav0.lua"/></Ui>'
                ),
                f"{shared}/RecordedFloorHints.lua": b"APRForeverNavigationRecordedFloorHints = {}\n",
                f"{world}/Nav0.lua": (
                    b'APRForeverNavigationData = {[0] = {format="base", ready=true, '
                    b'cells=2, nx=1, ny=1, cx0=0, cy0=0, swim=2, zstep=1, '
                    b'grid={"QQQQ"}, height={"XXXX"}, graph={"AA"}}}\n'
                ),
            }
            for name, content in files.items():
                file = catalog / name
                file.parent.mkdir(parents=True, exist_ok=True)
                file.write_bytes(content)
            manifest = json.dumps({
                "profile": "forever", "format": "base", "grid": {"build": source_build}, "maps": {"0": {}},
                "terrainManifestSha256": hashlib.sha256(files["Terrain.xml"]).hexdigest(),
                "files": {name: hashlib.sha256(data).hexdigest() for name, data in files.items()
                          if name.endswith(".lua")},
            }).encode()
            (catalog / "PACK.json").write_bytes(manifest)
            generation = {"packManifestSha256": hashlib.sha256(manifest).hexdigest()}
            (catalog / "Generation.json").write_text(json.dumps(generation), encoding="utf-8")
            trace = dict(build=trace_build, world=0, evidence="geometry", points=[[120, 120, 0], [125, 120, 0]])
            result = replay(Reader(trace_build, catalog=catalog), trace)
            self.assertEqual(result["state"], "ready")
            self.assertEqual(result["packSourceBuild"], source_build)
            self.assertEqual(result["build"], trace_build)
            self.assertEqual(result["samples"], [{"from": 0, "to": 1, "state": "ready"}])
            self.assertEqual(result["path"][-1], trace["points"][-1])

            (catalog / f"{world}/Nav0.lua").write_text("-- changed\n", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Checksum mismatch"):
                replay(Reader(trace_build, catalog=catalog), trace)

            (catalog / "PACK.json").write_bytes(manifest + b"\n")
            with self.assertRaisesRegex(ValueError, "Checksum mismatch.*PACK.json"):
                Reader(trace_build, catalog=catalog)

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
