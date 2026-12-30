"""Round-trip synthetic collision records through a terrain ZIP and the Lua reader."""

import base64
import hashlib
import importlib.util
import json
import operator
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile
import zlib

from lupa.lua51 import LuaRuntime


ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location("terrain", ROOT / ".github/packager/terrain.py")
terrain = importlib.util.module_from_spec(spec)
spec.loader.exec_module(terrain)
layout_spec = importlib.util.spec_from_file_location("terrain_layout", spec.origin.replace("terrain.py", "terrain_layout.py"))
terrain_layout = importlib.util.module_from_spec(layout_spec)
with patch.dict(sys.modules, {"terrain": terrain}):
    layout_spec.loader.exec_module(terrain_layout)


def record(*values):
    alphabet = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    return bytes(alphabet[(v >> shift) & 63] for v in values for shift in (12, 6, 0))


def load_reader_runtime(lua):
    lua.execute(b"strmatch = string.match")
    for file in ("../HereBeDragons/LibStub/LibStub.lua", "Core.lua", "Terrain/Namespace.lua",
                 "Terrain/Costs.lua", "Terrain/PathGrid.lua", "Terrain/Path.lua"):
        lua.execute((terrain.LIB / file).read_bytes())


class TerrainPlanTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Terrain test")
        self.git("config", "user.email", "test@example.invalid")
        self.git("config", "commit.gpgsign", "false")
        self.source = self.root / terrain.SOURCE.relative_to(terrain.ROOT)
        for world in (7, 8, 9):
            folder = self.source / str(world) / "Nav"
            folder.mkdir(parents=True)
            (folder / "data.lua").write_text("initial")
        (self.source / "Terrain.xml").write_text(
            '<Ui><Include file="7/Terrain.xml"/><Include file="8/Terrain.xml"/><Include file="9/Terrain.xml"/></Ui>')
        config = self.root / terrain.CONFIG.relative_to(terrain.ROOT)
        config.mkdir(parents=True)
        self.script = config.parent / "terrain.py"
        shutil.copyfile(terrain.__file__, self.script)
        (self.root / "APR.toc").write_text("")
        self.layout = config / terrain.LAYOUT_FILE
        packs = {"APR_Terrain_C91": {"worlds": [7, 8]}, "APR_Terrain_E92": {"worlds": [8, 9]},
                 "APR_Terrain_E93": {"worlds": [9]}}
        self.layout.write_text(json.dumps({"build": "12.3.4.56789", "packs": packs}))
        projects = {addon: dict.fromkeys(terrain.PLATFORMS) for addon in packs}
        projects["APR_Terrain_C91"]["curseforge"] = 123
        projects["APR_Terrain_E92"]["curseforge"] = 456
        (config / "projects.json").write_text(json.dumps(projects))
        self.commit("v1.0.0")

    def git(self, *args):
        subprocess.run(["git", *args], cwd=self.root, capture_output=True, check=True)

    def commit(self, tag):
        self.git("add", ".")
        self.git("commit", "-qm", tag)
        self.git("tag", tag)

    def plan(self, tag):
        output = subprocess.check_output([sys.executable, self.script, "matrix", "--release-tag", tag],
                                         cwd=self.root, text=True)
        values = dict(line.split("=", 1) for line in output.splitlines())
        builds = json.loads(values["jobs"])["include"] if values["jobs"] else []
        uploads = json.loads(values["publish"])["include"]
        self.assertEqual(values["configured"], "true" if uploads else "false")
        if not builds:
            self.assertEqual(values["jobs"], "")
        return [row["addon"] for row in builds], [row["addon"] for row in uploads]

    def test_only_first_release_and_manual_build_include_unchanged_packs(self):
        all_packs = (["APR_Terrain_C91", "APR_Terrain_E92", "APR_Terrain_E93"],
                     ["APR_Terrain_C91", "APR_Terrain_E92"])
        self.assertEqual(self.plan("v1.0.0"), all_packs)
        (self.root / "APR.toc").write_text("## Version: 2")
        self.commit("v1.0.1")
        self.assertEqual(self.plan("v1.0.1"), ([], []))
        self.assertEqual(self.plan(""), all_packs)

    def test_only_affected_packs_are_built_and_configured_ones_published(self):
        (self.source / "7/Nav/data.lua").write_text("updated")
        self.commit("v1.0.1")
        self.assertEqual(self.plan("v1.0.1"), (["APR_Terrain_C91"], ["APR_Terrain_C91"]))
        (self.source / "8/Nav/data.lua").unlink()
        (self.source / "8/Terrain.xml").write_text("<Ui/>")
        self.commit("v1.0.2")
        shared = ["APR_Terrain_C91", "APR_Terrain_E92"]
        self.assertEqual(self.plan("v1.0.2"), (shared, shared))
        (self.source / "9/Nav/more.lua").write_text("added")
        self.commit("v1.0.3")
        self.assertEqual(self.plan("v1.0.3"), (["APR_Terrain_E92", "APR_Terrain_E93"], ["APR_Terrain_E92"]))

    def test_removing_a_shared_world_changes_only_the_pack_that_lost_it(self):
        layout = json.loads(self.layout.read_bytes())
        layout["packs"]["APR_Terrain_E92"]["worlds"] = [9]
        self.layout.write_text(json.dumps(layout))
        self.commit("v1.0.1")
        self.assertEqual(self.plan("v1.0.1"), (["APR_Terrain_E92"], ["APR_Terrain_E92"]))


class TerrainReleaseTests(unittest.TestCase):
    def test_only_unpacked_apr_accepts_older_retail_terrain_on_the_same_patch(self):
        source = (terrain.LIB / "Terrain.lua").read_bytes()
        # Apply the packager's Lua do-not-package filter before simulating a release.
        release = re.sub(rb"(?ms)^--@do-not-package@.*?^--@end-do-not-package@[^\n]*", b"", source)
        for script, addon, allow_hotfix in ((source, b"APR", True), (release, b"APR", False),
                                            (source, b"Fixture", False)):
            with self.subTest(addon=addon, allow_hotfix=allow_hotfix):
                lua = LuaRuntime(encoding=None)
                load_reader_runtime(lua)
                lua.execute(script, addon, lua.table())
                lua.execute(b'function GetBuildInfo() return version, revision, nil, interface end')
                matches = lua.eval(b'function(...) return LibStub("LibAPRNavigation-1.0"):MatchesGeneratedTerrain(...) end')
                env = lua.globals()
                env.version, env.revision, env.interface = b"1.60.1", b"10002", 16001
                self.assertFalse(matches(b"forever", b"1.60.1.10001"))
                env.version, env.revision = b"12.3.4", b"10002"
                self.assertFalse(matches(b"retail", b"12.3.4.10001"))
                env.interface = 120304
                for build in (None, b"12.3.4", b"12.3.4.bad", b"12.3.3.10001", b"12.3.4.10003"):
                    self.assertFalse(matches(b"retail", build))
                self.assertEqual(matches(b"retail", b"12.3.4.10001"), allow_hotfix)
                self.assertTrue(matches(b"retail", b"12.3.4.10002"))

    def test_expansion_membership_groups_geography_and_retains_shared_base_zones(self):
        client = {
            "Map": [
                {"ID": world, "ExpansionID": expansion}
                for world, expansion in enumerate((0, 0, 1, 1, 6, 6, 0, 0, 0), 101)
            ],
            "UiMapAssignment": [
                {"MapID": 103, "UiMapID": 101, "OrderIndex": 0},
                {"MapID": 104, "UiMapID": 101, "OrderIndex": 1},
            ],
            "continentNames": {"12": "West", "13": "East"},
        }
        geography = {
            12: [101, 103, 104],
            13: [102, 103, 104],
            101: [103, 104],
            619: [105, 107, 108],
            905: [106, 107],
            876: [108],
            0: [109],
        }
        packs = terrain_layout.expansion_packs(client, geography, {12: "Ouest", 13: "Est"})
        self.assertEqual({name: row["worlds"] for name, row in packs.items()}, {
            "APR_Terrain_C12": [101, 103],
            "APR_Terrain_C13": [102, 103],
            "APR_Terrain_E1": [103, 104],
            "APR_Terrain_E6": [105, 106, 107],
            "APR_Terrain_OtherWorlds": [108, 109],
        })

    def test_pending_shared_world_enters_both_addons_after_installation(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            source = root / terrain.SOURCE.relative_to(terrain.ROOT)
            source.mkdir(parents=True)
            (root / "APR.toc").write_text("## X-Curse-Project-ID: 77\n")
            first, second = "APR_Terrain_C91", "APR_Terrain_E92"
            layout = {"build": "12.3.4.56789", "pendingWorlds": [8],
                      "packs": {first: {"worlds": [7, 8]}, second: {"worlds": [8]}}}
            (root / terrain.LAYOUT_FILE).write_text(json.dumps(layout))
            ids = dict.fromkeys(terrain.PLATFORMS)
            (root / "projects.json").write_text(json.dumps({first: ids, second: {**ids, "wago": "abcd"}}))
            def index(*worlds):
                (source / "Terrain.xml").write_text(
                    "<Ui>" + "".join(f'<Include file="{w}/Terrain.xml"/>' for w in worlds) + "</Ui>")
            with patch.multiple(terrain, ROOT=root, CONFIG=root, SOURCE=source):
                index(7)
                _, packs, projects = terrain.catalogue()
                self.assertEqual(packs, {first: {"worlds": [7]}})
                self.assertEqual(terrain.matrix(packs, projects)[1], {"include": []})
                index(7, 8)
                _, packs, projects = terrain.catalogue()
                self.assertEqual(packs, layout["packs"])
                self.assertEqual(terrain.matrix(packs, projects)[1], {"include": [{"addon": second}]})
                for worlds in ((8,), (7, 8, 9)):
                    index(*worlds)
                    with self.assertRaisesRegex(ValueError, "world IDs"):
                        terrain.catalogue()

    def test_archive_rejects_non_retail_tocs_and_mismatched_projects(self):
        addon = "APR_Terrain_E91"
        build = "12.3.4.56789"
        projects = {"curseforge": 123, "wago": "Aa12", "wowinterface": None}
        toc = "## Interface: 120304\n## X-Curse-Project-ID: 123\n## X-Wago-ID: Aa12\n"
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "terrain.zip"
            for body, extra_toc, error in (
                (toc.replace("120304", "120304, 16001"), False, "Retail interface"),
                (toc + "## Interface-Camelot: 16001\n", False, "Retail interface"),
                (toc, True, "single Retail TOC"),
                (toc.replace("123", "456"), False, "curseforge"),
                (toc.replace("Aa12", "aa12"), False, "wago"),
            ):
                with self.subTest(body=body, extra_toc=extra_toc):
                    with zipfile.ZipFile(path, "w") as z:
                        z.writestr(f"{addon}/{addon}_Mainline.toc", body)
                        if extra_toc:
                            z.writestr(f"{addon}/{addon}_Camelot.toc", "## Interface: 16001\n")
                    with self.assertRaisesRegex(ValueError, error):
                        terrain.verify_archive(path, addon, build, projects)

    def test_packed_collision_pages_retain_every_record_and_require_the_matching_build(self):
        support, clearance, sub = bytearray(), bytearray(), bytearray()
        for node in range(1024):
            mask = (65535 - node * 17) & 65535
            z = 131072 - node * 3
            support.extend(record(node, mask, z, z + 4, z - 10, z + 1, z - 9))
            clearance.extend(record(node, mask))
            sub.extend(record(node, *(mask ^ (i + node) for i in range(16))))
        build = "12.3.4.56789"
        name = "Nav/Nav7.lua"
        body = ['local terrain=LibStub("LibAPRNavigation-1.0")',
                f'if not terrain:MatchesGeneratedTerrain("retail","{build}") then return end',
                'local D={format=3, cells=32, nx=1, ny=1, cx0=0, cy0=0, zstep=1, swim=2,',
                'grid={string.rep("Q",1024)},height={string.rep("X",1024)},class={},floor={},graph={"AA"},',
                'packed={support={},clearance={},subclearance={}}}']
        for field, raw in (("support", support), ("clearance", clearance), ("subclearance", sub)):
            blocks = [base64.b64encode(zlib.compress(raw[i:i + 16384], level=0)).decode()
                      for i in range(0, len(raw), 16384)]
            body.append(f'D.packed.{field}[1]={{"{blocks[0]}"}}')
            for i, block in enumerate(blocks[1:], 2):
                body.append(f'D.packed.{field}[1][{i}]="{block}"')
        body.append('terrain:RegisterTerrainData("retail",7,D,1,true)')
        source = ("\n".join(body) + "\n").encode()
        addon = "APR_Terrain_C81"
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            folder = root / "7"
            (folder / "Nav").mkdir(parents=True)
            (folder / name).write_bytes(source)
            (folder / "Terrain.xml").write_text(f'<Ui><Script file="{name}"/></Ui>')
            manifest = json.dumps({"grid": {"build": build, "product": "wow"}, "profile": "retail",
                                   "maps": {"7": {}}, "files": {name: hashlib.sha256(source).hexdigest()},
                                   "loadOrder": [name]}).encode()
            (folder / "PACK.json").write_bytes(manifest)
            (folder / "Generation.json").write_text(json.dumps({"packManifestSha256": hashlib.sha256(manifest).hexdigest()}))
            with patch.object(terrain, "SOURCE", root):
                terrain.encode_worlds([7], build, root / "encoded")
                terrain.archive(addon, {"worlds": [7], "name": "Sample", "fr": "Exemple"},
                                {"curseforge": 123, "wago": "Aa12", "wowinterface": None},
                                build, root / "encoded", root)
            with zipfile.ZipFile(next(root.glob("*.zip"))) as z:
                self.assertEqual([n for n in z.namelist() if n.endswith(".toc")], [f"{addon}/{addon}_Mainline.toc"])
                toc = z.read(f"{addon}/{addon}_Mainline.toc").decode()
                self.assertIn("## Dependencies: APR", toc)
                self.assertEqual([line for line in toc.splitlines() if line.startswith("## Interface")],
                                 ["## Interface: 120304"])
                self.assertIn("## X-Curse-Project-ID: 123", toc.splitlines())
                self.assertIn("## X-Wago-ID: Aa12", toc.splitlines())
                self.assertNotIn("## X-WoWI-ID", toc)
                self.assertEqual(z.read(f"{addon}/7/{name}").count(b'[0]="columns"'), 3)
                lua = LuaRuntime(encoding=None)
                lua.globals().decode = base64.b64decode
                lua.globals().inflate = zlib.decompress
                lua.globals().bxor = operator.xor
                lua.execute(b'''bit={bxor=function(a,b) return bxor(a,b) end}
                    C_EncodingUtil={DecodeBase64=function(s) return decode(s) end,
                        DecompressString=function(s) return inflate(s) end}
                    Enum={CompressionMethod={Zlib=1}}
                    function GetBuildInfo() return "12.3.4", revision, nil, 120304 end''')
                load_reader_runtime(lua)
                grid = lua.eval(b'LibStub("LibAPRNavigation-1.0")._TerrainNamespace.PathGrid')
                lua.execute((terrain.LIB / "Terrain.lua").read_bytes())
                for revision in (56788, 56789):
                    lua.globals().revision = revision
                    private = lua.table()
                    for line in toc.splitlines():
                        if line.endswith(".lua"):
                            lua.execute(z.read(f"{addon}/{line}"), addon.encode(), private)
                    self.assertIsNone(private[b"blocks"])
                    if revision == 56788:
                        self.assertIsNone(grid.State(7))
                tile = grid.grid(grid.State(7), 0)
                self.assertEqual(tile.supportBytes, support)
                self.assertEqual(tile.subBytes, sub)
                for node in range(1024):
                    self.assertEqual(tile.clearance[node], (65535 - node * 17) & 65535)

    def test_oversized_download_rejected_at_first_byte_above_limit(self):
        with tempfile.TemporaryDirectory() as temp, patch.object(terrain, "LIMIT", 4):
            candidate = Path(temp) / "continent.zip"
            candidate.write_bytes(b"1234")
            self.assertEqual(terrain.check_size(candidate), 4)
            candidate.write_bytes(b"12345")
            with self.assertRaisesRegex(ValueError, "limit"):
                terrain.check_size(candidate)
