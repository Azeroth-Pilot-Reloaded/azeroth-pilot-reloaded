"""Verify bulk copying and the release download limit on temporary fixtures."""

import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest import mock
from xml.etree import ElementTree


def load(name):
    path = Path(__file__).resolve().parents[2] / ".github/packager" / f"{name}.py"
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


bulk = load("bulk_copy")
archive = load("check_archive")
runner = load("run")


class ReleasePackageTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)

    def test_bulk_copy_preserves_binary_data_and_the_packager_text_contract(self):
        (self.root / "sample.lua").write_bytes(b"first\r\nsecond\nlast\r")
        (self.root / "icon.tga").write_bytes(b"\0@\n\xff")
        (self.root / "empty.xml").write_bytes(b"")
        entries = ["\tsample.lua\n", "\ticon.tga\n", "\tempty.xml\n"]
        for ending, expected in (("dos", b"first\r\nsecond\r\nlast"), ("unix", b"first\nsecond\nlast")):
            dest = self.root / ending
            self.assertEqual(list(bulk.stage(self.root, dest, entries, ending)), [])
            self.assertEqual((dest / "sample.lua").read_bytes(), expected)
            self.assertEqual((dest / "icon.tga").read_bytes(), b"\0@\n\xff")
            self.assertEqual((dest / "empty.xml").read_bytes(), b"")

    def test_empty_terrain_pack_loads_with_the_other_clients_catalogue_present(self):
        library = Path("APR-Core/libs/LibAPRNavigation-1.0")
        for empty, other in (("retail", "forever"), ("forever", "retail")):
            source, dest = self.root / empty, self.root / (empty + "-release")
            files = {}
            for game, profile in (("Standard", "retail"), ("Camelot", "forever")):
                files[library / f"Terrain_{game}.xml"] = f'<Ui><Include file="Data/{profile}/Terrain/Terrain.xml"/></Ui>'
            other_index = library / "Data" / other / "Terrain/Terrain.xml"
            files[other_index] = '<Ui><Script file="Map.lua"/></Ui>'
            files[other_index.with_name("Map.lua")] = "-- terrain declaration"
            for path, content in files.items():
                (source / path).parent.mkdir(parents=True, exist_ok=True)
                (source / path).write_text(content, encoding="utf-8")
            entries = (f"\t{p.as_posix()}\n" for p in files)
            self.assertEqual(list(bulk.stage(source, dest, entries, "unix", include_retail_terrain=True)), [])
            self.assertEqual(list(ElementTree.parse(dest / library / "Data" / empty / "Terrain/Terrain.xml").getroot()), [])
            self.assertEqual((dest / other_index).read_text(encoding="utf-8"), files[other_index])

    def test_retail_terrain_requires_opt_in_even_from_a_full_checkout(self):
        library = "APR-Core/libs/LibAPRNavigation-1.0"
        terrain = f"{library}/Data/retail/Terrain/"
        index = terrain + "Terrain.xml"
        tile = terrain + "maps/tile.lua"
        marked = terrain + "marked.lua"
        plain = terrain + "plain.lua"
        files = {
            f"{library}/Terrain_Standard.xml": '<Ui><Include file="Data/retail/Terrain/Terrain.xml"/></Ui>',
            index: '<Ui><Script file="maps/tile.lua"/></Ui>',
            tile: "-- map", marked: "-- @project-version@", plain: "-- raw",
            f"{library}/Data/retail/TerrainRules.lua": "-- retail geography",
            f"{library}/Data/forever/Terrain/map.lua": "-- forever map",
            "Routes/Retail/guide.lua": "-- guide",
        }
        source = self.root / "source"
        for name, body in files.items():
            path = source / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(body, encoding="utf-8")
        entries = [("plain" if name == plain else "") + "\t" + name + "\n" for name in files]

        default = self.root / "default"
        self.assertEqual(list(bulk.stage(source, default, entries, "unix")), [])
        self.assertEqual([p for p in (default / terrain).rglob("*") if p.is_file()], [default / index])
        self.assertEqual(list(ElementTree.parse(default / index).getroot()), [])
        for name, body in files.items():
            if not name.startswith(terrain):
                self.assertEqual((default / name).read_text(encoding="utf-8"), body)

        full = self.root / "full"
        self.assertEqual(list(bulk.stage(source, full, entries, "unix", include_retail_terrain=True)), [marked, plain])
        self.assertEqual((full / index).read_text(encoding="utf-8"), files[index])
        self.assertEqual((full / tile).read_text(encoding="utf-8"), files[tile])

    def test_delegates_tocs_substitutions_binary_text_and_plain_copy(self):
        files = {"Addon.toc": b"## Interface: 12345", "embed.lua": b"-- @CurseForge-Project-Slug: lib@",
                 "notes.md": b"@project-version@", "strings.lua": b"--@localization()@",
                 "marked.xml": b"<!--@debug@-->", "mixed.txt": b"a\0b", "raw.lua": b"ordinary"}
        dest = self.root / "staging"
        for name, data in files.items():
            (self.root / name).write_bytes(data)
        entries = [("plain" if name == "raw.lua" else "") + "\t" + name + "\n" for name in files]
        self.assertEqual(list(bulk.stage(self.root, dest, entries, "dos")), list(files))
        self.assertFalse(dest.exists())

    def test_all_archives_must_fit_including_the_exact_limit(self):
        first, second = self.root / "main.zip", self.root / "optional.zip"
        with mock.patch.object(archive, "MAX_BYTES", 4):
            first.write_bytes(b"1234")
            second.write_bytes(b"1")
            archive.check_archives([first, second], 6)
            second.write_bytes(b"12345")
            with self.assertRaisesRegex(ValueError, "optional.zip"):
                archive.check_archives([first, second], 6)
            first.write_bytes(b"")
            with self.assertRaisesRegex(ValueError, "empty"):
                archive.check_archives([first], 6)

    def test_timeout_stops_unfinished_build_but_waits_for_upload(self):
        def simulate(ready):
            def popen(args, *, env, start_new_session):
                if ready:
                    Path(env["APR_ARCHIVE_READY"]).touch()
                process = mock.MagicMock()
                process.__enter__.return_value = process
                process.pid = 42
                process.wait.side_effect = [runner.subprocess.TimeoutExpired(args, 300), 7]
                return process
            return popen

        with mock.patch.object(runner.os, "killpg", create=True) as kill:
            with mock.patch.object(runner.subprocess, "Popen", side_effect=simulate(True)):
                self.assertEqual(runner.main(["release.sh"]), 7)
                kill.assert_not_called()
            with mock.patch.object(runner.subprocess, "Popen", side_effect=simulate(False)), \
                    mock.patch.object(runner.signal, "SIGKILL", 9, create=True):
                with self.assertRaisesRegex(SystemExit, "exceeded five minutes"):
                    runner.main(["release.sh"])
                kill.assert_called_once_with(42, 9)
