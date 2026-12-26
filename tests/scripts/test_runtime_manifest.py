"""Check shared modules and client-specific data in the runtime manifests."""
from contextlib import chdir
from pathlib import Path
import unittest

from lupa.lua51 import LuaRuntime

from tools.validation.check_package import (
    DUNGEONS, NAVIGATION_LIBRARY, manifest_references, read_manifest, validate_navigation_loading,
)

ROOT = Path(__file__).resolve().parents[2]
TERRAIN_DATA = ROOT / NAVIGATION_LIBRARY / "Data"
CATALOGS = set((ROOT / DUNGEONS).glob("*.lua"))


def visit_manifest(path, reached, game):
    path = path.resolve()
    if path in reached:
        return
    reached.add(path)
    if path.suffix != ".xml":
        return
    for reference in manifest_references(path, game):
        relative = Path(reference)
        nested = path.parent / relative
        # A terrain-free checkout gets an empty index during package staging.
        if (nested.match("*/Terrain/Terrain.xml") and nested.parent.parent.parent == TERRAIN_DATA
                and not nested.exists() and not any(p.is_file() for p in nested.parent.rglob("*"))):
            continue
        visit_manifest(nested if nested.is_file() else ROOT / relative, reached, game)


def loaded_core_sources(toc, game):
    reached = set()
    for line in toc.read_text(encoding="utf-8-sig").splitlines():
        entry = line.strip().replace("\\", "/").replace("[Game]", game)
        if entry.startswith("APR-Core/"):
            visit_manifest(ROOT / entry, reached, game)
    return reached


class RuntimeManifestTests(unittest.TestCase):
    def test_navigation_catalog_selectors(self):
        library = ROOT / NAVIGATION_LIBRARY
        manifest = read_manifest(library / "LibAPRNavigation.xml")
        includes = [node.get("file") for node in manifest if node.tag.rsplit("}", 1)[-1] == "Include"]
        self.assertEqual(includes.count("Catalog_[Game].xml"), 1)
        self.assertLess(includes.index("Terrain_[Game].xml"), includes.index("Catalog_[Game].xml"))
        for game, profile in (("Standard", "retail"), ("Camelot", "forever")):
            with self.subTest(game=game):
                # Some profile declarations already belong to the walking provider.
                terrain = set()
                visit_manifest(library / f"Terrain_{game}.xml", terrain, game)
                expected = set((TERRAIN_DATA / profile).glob("*.lua")) - terrain
                catalog = read_manifest(library / f"Catalog_{game}.xml")
                scripts = [library / node.attrib["file"].replace("\\", "/")
                           for node in catalog if node.tag.rsplit("}", 1)[-1] == "Script"]
                self.assertCountEqual(scripts, expected)

    def test_offline_dungeon_checks_cover_all_catalogs(self):
        runtime = LuaRuntime()
        with chdir(ROOT):
            runtime.execute('APR = {}; dofile("tests/lua/dungeon_data_test_env.lua")')
        profiles = {path.stem.removeprefix("Dungeons").lower() for path in CATALOGS}
        for field in ("DungeonData", "DungeonNPCJournal"):
            self.assertEqual(set(runtime.globals().APR[field]), profiles, field)

    def test_all_owned_core_sources_are_loaded(self):
        sources = {p.resolve() for p in (ROOT / "APR-Core").rglob("*.lua")
                   if "libs" not in p.relative_to(ROOT).parts}
        shared = sources - CATALOGS
        tocs = sorted(ROOT.glob("APR*.toc"))
        self.assertTrue(tocs)
        for toc in tocs:
            for game, profile in (("Standard", "retail"), ("Camelot", "forever")):
                with self.subTest(toc=toc.name, game=game):
                    reached = loaded_core_sources(toc, game)
                    validate_navigation_loading(ROOT, reached, game)
                    self.assertEqual(sorted(p.relative_to(ROOT).as_posix() for p in shared - reached), [],
                                     "Owned runtime Lua files must be loaded by the TOC or its XML includes")
                    selected = reached & CATALOGS
                    self.assertEqual(len(selected), 1, selected)
                    runtime = LuaRuntime()
                    runtime.execute("APR = {}")
                    runtime.execute(selected.pop().read_text(encoding="utf-8-sig"))
                    for field in ("DungeonData", "DungeonNPCJournal"):
                        self.assertEqual(set(runtime.globals().APR[field]), {profile}, field)
