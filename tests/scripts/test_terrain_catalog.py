"""Verify installed terrain independently of the offline generator checkout."""
import hashlib
import json
from pathlib import Path
import re
import unittest
from xml.etree import ElementTree

LIBRARY = Path(__file__).resolve().parents[2] / "APR-Core/libs/LibAPRNavigation-1.0"


class TerrainCatalogTests(unittest.TestCase):
    def test_forever_base_catalogue_matches_embedded_manifest(self):
        forever = LIBRARY / "Data" / "forever"
        base = forever / "Terrain"
        pack = json.loads((base / "PACK.json").read_bytes())
        generation = json.loads((base / "Generation.json").read_bytes())
        verification = generation["verification"]
        self.assertEqual((pack["profile"], pack["format"]), ("forever", "base"))
        worlds = set(pack["maps"])
        self.assertTrue(worlds)
        for world in worlds:
            self.assertRegex(world, r"^(?:0|[1-9][0-9]*)$")

        actual = {file.relative_to(base).as_posix() for file in base.rglob("*")
                  if file.is_file()}
        self.assertEqual(set(pack["files"]) | {"PACK.json", "Generation.json", "Terrain.xml"}, actual)

        index = base / "Terrain.xml"
        self.assertEqual(hashlib.sha256(index.read_bytes()).hexdigest(), pack["terrainManifestSha256"])
        declared = [node.attrib["file"] for node in ElementTree.parse(index).getroot()]
        self.assertEqual(verification["previous"]["maps"], pack["maps"])
        self.assertEqual(verification["decodedFields"].keys(), worlds)
        for world in worlds:
            with self.subTest(world=world):
                header, = (name for name in declared if Path(name).name == f"Nav{world}.lua")
                folder = Path(header).parent
                entries = [name for name in declared if Path(name).parent == folder]
                self.assertEqual(entries[0], header)
                content = (base / header).read_bytes()
                self.assertIn(f"APRForeverNavigationData[{world}] =".encode(), content)
                self.assertIn(f'blocks = "{pack["blocks"]}"'.encode(), content)
                self.assertTrue((base / entries[-1]).read_bytes().rstrip().endswith(
                    f"APRForeverNavigationData[{world}].ready = true".encode()))
                self.assertEqual(sum(f["pages"] for f in verification["decodedFields"][world].values()),
                                 pack["maps"][world]["pages"])

        include = index.relative_to(LIBRARY).as_posix()
        for xml in LIBRARY.glob("Terrain_*.xml"):
            loader = ElementTree.parse(xml).getroot()
            self.assertEqual(sum(node.get("file") == include for node in loader), xml.stem.endswith("_Camelot"))
        self.assertFalse((forever / "Base").exists())
        self.assertFalse((base / "Base").exists())

    def test_generated_catalogues_publish_complete_packs_in_load_order(self):
        for index in (LIBRARY / "Data").glob("*/Terrain/Terrain.xml"):
            profile = index.parent.parent.name
            published = set()
            clients = set()
            for entry in ElementTree.parse(index).getroot():
                if entry.tag.rsplit("}", 1)[-1] == "Script":
                    continue
                relative = Path(entry.attrib["file"])
                self.assertRegex(relative.as_posix(), r"^(?:wow(?:t|xptr|_beta)/)?(?:0|[1-9][0-9]*)/Terrain\.xml$")
                world = relative.parent.name
                self.assertNotIn(relative, published)
                published.add(relative)
                with self.subTest(profile=profile, pack=relative):
                    xml = index.parent / relative
                    root = xml.parent
                    manifest_bytes = (root / "PACK.json").read_bytes()
                    manifest = json.loads(manifest_bytes)
                    generation = json.loads((root / "Generation.json").read_bytes())
                    self.assertEqual(hashlib.sha256(manifest_bytes).hexdigest(), generation["packManifestSha256"])
                    product = relative.parts[0] if len(relative.parts) == 3 else {"retail": "wow", "forever": "wowf"}.get(profile, profile)
                    build = generation["clientBuild"]
                    self.assertRegex(build, r"^\d+(?:\.\d+){2,}$")
                    self.assertEqual(product, generation["product"])
                    self.assertEqual((product, build), (manifest["grid"]["product"], manifest["grid"]["build"]))
                    self.assertEqual(profile, manifest["profile"])
                    key = build, world
                    self.assertNotIn(key, clients)
                    clients.add(key)
                    self.assertEqual(generation["maps"], [int(world)])
                    self.assertEqual(set(manifest["maps"]), {world})
                    tiles = json.loads((root / "Tiles.json").read_bytes())
                    self.assertEqual(len(set(tiles)), manifest["maps"][world]["clusters"])
                    order = [node.attrib["file"] for node in ElementTree.parse(xml).getroot()]
                    self.assertEqual(order, manifest["loadOrder"])
                    self.assertCountEqual(order, manifest["files"])
                    for name in order:
                        contents = (root / name).read_bytes()
                        self.assertEqual(hashlib.sha256(contents).hexdigest(), manifest["files"][name])
                        if manifest["profile"] in {"retail", "forever"}:
                            guard = f'MatchesGeneratedTerrain("{manifest["profile"]}","{build}")'.encode("ascii")
                            self.assertIn(guard, contents.split(b"\n", 2)[1])
            directories = [*index.parent.glob("[0-9]*/Terrain.xml"), *index.parent.glob("wow*/[0-9]*/Terrain.xml")]
            self.assertEqual(published, {path.relative_to(index.parent) for path in directories})

    def test_loaded_files_and_generation_describe_the_same_pack(self):
        catalogue_xml = {path for path in (LIBRARY / "Data").glob("*/Terrain/Terrain.xml")
                         if path.parent.parent.name in {"forever", "retail"}}
        declared = {
            LIBRARY / node.attrib["file"].replace("\\", "/")
            for manifest in LIBRARY.glob("Terrain_*.xml")
            for node in ElementTree.parse(manifest).getroot()
            if (relative := node.attrib["file"].replace("\\", "/")).startswith("Data/")
            and relative.endswith("/Terrain/Terrain.xml")
        }
        self.assertTrue(declared, "At least one client manifest must load a terrain catalogue")
        retail = LIBRARY / "Data/retail/Terrain/Terrain.xml"
        self.assertNotIn(retail, declared, "Retail maps load from continent addons")
        if not retail.is_file():
            self.assertFalse(any(retail.parent.glob("*/PACK.json")), "Retail packs require a source index")
        self.assertEqual(catalogue_xml - {retail}, {path for path in declared if path.is_file()})
        for missing in declared - catalogue_xml:
            self.assertFalse(any(path.is_file() for path in missing.parent.rglob("*")),
                             f"Terrain files without a catalogue: {missing.parent}")
        for xml in catalogue_xml:
            if not (xml.parent / "PACK.json").is_file():
                self.assertTrue(all(node.tag.rsplit("}", 1)[-1] == "Include" for node in ElementTree.parse(xml).getroot()))
                continue
            with self.subTest(profile=xml.parent.parent.name):
                root = xml.parent
                manifest_bytes = (root / "PACK.json").read_bytes()
                manifest = json.loads(manifest_bytes)
                source = json.loads((root / "Generation.json").read_bytes())
                self.assertEqual(hashlib.sha256(manifest_bytes).hexdigest(), source["packManifestSha256"])
                self.assertEqual((manifest["grid"]["product"], manifest["grid"]["build"]),
                                 (source["product"], source["clientBuild"]))
                self.assertEqual((manifest["cells"], manifest["format"]), (source["cells"], source["mapFormat"]))
                self.assertCountEqual(manifest["maps"], map(str, source["maps"]))

                scripts = [node.attrib["file"].replace("\\", "/") for node in ElementTree.parse(xml).getroot()
                           if node.tag.rsplit("}", 1)[-1] == "Script"]
                shipped = [path.relative_to(root).as_posix() for path in root.rglob("*.lua")
                           if not re.match(r"^(?:[0-9]+|\.install)/", path.relative_to(root).as_posix())]
                if (root / "Groups.json").is_file():
                    groups = json.loads((root / "Groups.json").read_bytes())
                    self.assertEqual(groups["sourceManifestSha256"], source["packManifestSha256"])
                    self.assertEqual(groups["revision"], manifest["revision"])
                    self.assertCountEqual(groups["maps"], manifest["maps"])
                    self.assertCountEqual([Path(name).name for name in scripts], groups["files"])
                    self.assertCountEqual(scripts, shipped)
                    for relative in scripts:
                        expected = groups["files"][Path(relative).name]
                        file = root / relative
                        self.assertEqual(hashlib.sha256(file.read_bytes()).hexdigest(), expected, relative)
                        if "maxGroupBytes" in groups and relative.startswith("Groups/"):
                            self.assertLessEqual(file.stat().st_size, groups["maxGroupBytes"], relative)
                    first_group = next(i for i, name in enumerate(scripts) if name.startswith("Groups/"))
                    self.assertTrue(all(not name.startswith("Index-") for name in scripts[first_group:]))
                    continue
                self.assertEqual(scripts, manifest.get("loadOrder", list(manifest["files"])),
                                 "Lua scripts must load in pack order")
                self.assertCountEqual(scripts, manifest["files"])
                self.assertCountEqual(scripts, shipped)
                for relative, expected in manifest["files"].items():
                    self.assertEqual(hashlib.sha256((root / relative).read_bytes()).hexdigest(), expected, relative)
