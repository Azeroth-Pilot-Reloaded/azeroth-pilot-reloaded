"""Round-trip synthetic collision records through a continent ZIP and the Lua reader."""

import base64
import hashlib
import importlib.util
import json
import operator
from pathlib import Path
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


def record(*values):
    alphabet = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    return bytes(alphabet[(v >> shift) & 63] for v in values for shift in (12, 6, 0))


class TerrainReleaseTests(unittest.TestCase):
    def test_pending_shared_world_enters_both_addons_after_installation(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            source = root / terrain.SOURCE.relative_to(terrain.ROOT)
            source.mkdir(parents=True)
            (root / "APR.toc").write_text("## X-Curse-Project-ID: 77\n")
            first, second = "APR_Terrain_C91", "APR_Terrain_C92"
            layout = {"build": "12.3.4.56789", "pendingWorlds": [8],
                      "continents": {first: {"worlds": [7, 8]}, second: {"worlds": [8]}}}
            (root / "continents.json").write_text(json.dumps(layout))
            ids = dict.fromkeys(terrain.PLATFORMS)
            (root / "projects.json").write_text(json.dumps({first: ids, second: {**ids, "wago": "abcd"}}))
            def index(*worlds):
                (source / "Terrain.xml").write_text(
                    "<Ui>" + "".join(f'<Include file="{w}/Terrain.xml"/>' for w in worlds) + "</Ui>")
            with patch.multiple(terrain, ROOT=root, CONFIG=root, SOURCE=source):
                index(7)
                _, continents, projects = terrain.catalogue()
                self.assertEqual(continents, {first: {"worlds": [7]}})
                self.assertEqual(terrain.matrix(continents, projects)[1], {"include": []})
                index(7, 8)
                _, continents, projects = terrain.catalogue()
                self.assertEqual(continents, layout["continents"])
                self.assertEqual(terrain.matrix(continents, projects)[1], {"include": [{"addon": second}]})
                for worlds in ((8,), (7, 8, 9)):
                    index(*worlds)
                    with self.assertRaisesRegex(ValueError, "world IDs"):
                        terrain.catalogue()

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
                                dict.fromkeys(terrain.PLATFORMS), build, root / "encoded", root)
            with zipfile.ZipFile(next(root.glob("*.zip"))) as z:
                toc = z.read(f"{addon}/{addon}_Mainline.toc").decode()
                self.assertIn("## Dependencies: APR", toc)
                self.assertIn("## Interface: 120304", toc)
                self.assertEqual(z.read(f"{addon}/7/{name}").count(b'[0]="columns"'), 3)
                lua = LuaRuntime(encoding=None)
                lua.globals().decode = base64.b64decode
                lua.globals().inflate = zlib.decompress
                lua.globals().bxor = operator.xor
                lua.execute(b'''strmatch=string.match
                    bit={bxor=function(a,b) return bxor(a,b) end}
                    C_EncodingUtil={DecodeBase64=function(s) return decode(s) end,
                        DecompressString=function(s) return inflate(s) end}
                    Enum={CompressionMethod={Zlib=1}}
                    function GetBuildInfo() return "12.3.4", revision, nil, 120304 end''')
                for file in ("../HereBeDragons/LibStub/LibStub.lua", "Core.lua", "Terrain/Namespace.lua",
                             "Terrain/Costs.lua", "Terrain/PathGrid.lua", "Terrain/Path.lua"):
                    lua.execute((terrain.LIB / file).read_bytes())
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
