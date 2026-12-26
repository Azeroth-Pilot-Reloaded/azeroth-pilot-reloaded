"""Check the package validator using a minimal unpacked release fixture."""

from pathlib import Path
from contextlib import chdir
import tempfile
import unittest
from xml.sax.saxutils import quoteattr

from tools.validation.check_package import (
    NAVIGATION_LIBRARY,
    validate,
    validate_runtime_files,
)


class PackageValidationTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name) / "APR"
        for name, interface in (("APR.toc", 120105), ("APR_Mainline.toc", 120105), ("APR_Camelot.toc", "16001, 16002")):
            self.write(name, f"## Interface: {interface}\nAPR-Core/libs/LibAPRNavigation-1.0/LibAPRNavigation.xml\n"
                             "APR-Core/data/Dungeons_[Game].xml\nRoutes/RouteList_[Game].xml\n")
        for game, flavor in (("Standard", "Retail"), ("Camelot", "Forever")):
            profile = flavor.lower()
            self.write(NAVIGATION_LIBRARY / f"Data/{profile}/Places.lua", "-- navigation fixture\n")
            self.write(NAVIGATION_LIBRARY / f"Catalog_{game}.xml",
                       f'<Ui><Script file="Data/{profile}/Places.lua"/></Ui>')
            self.write(f"APR-Core/data/Dungeons/Dungeons{flavor}.lua", "-- dungeon fixture\n")
            self.write(f"APR-Core/data/Dungeons_{game}.xml",
                       f'<Ui><Script file="Dungeons/Dungeons{flavor}.lua"/></Ui>')
            self.write(f"Routes/{game}.lua", "-- route fixture\n")
            self.write(f"Routes/RouteList_{game}.xml", f'<Ui><Script file="Routes/{game}.lua"/></Ui>')
        self.write(NAVIGATION_LIBRARY / "LibAPRNavigation.xml",
                   '<Ui><Include file="Catalogue.xml"/><Include file="Catalog_[Game].xml"/></Ui>')
        self.write("APR-Core/libs/LibAPRNavigation-1.0/Catalogue.xml", '<Ui/>')

    def write(self, relative, content):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")

    def test_accepts_client_selected_manifests(self):
        validate(self.root)

    def test_rejects_missing_foreign_or_repeated_navigation_data(self):
        retail = '<Script file="Data/retail/Places.lua"/>'
        forever = '<Script file="Data/forever/Places.lua"/>'
        for scripts in ("", retail, retail + forever, forever * 2):
            with self.subTest(scripts=scripts):
                self.write(NAVIGATION_LIBRARY / "Catalog_Camelot.xml", f"<Ui>{scripts}</Ui>")
                with self.assertRaisesRegex(AssertionError, "navigation catalog"):
                    validate(self.root)

    def test_rejects_navigation_data_outside_the_selected_catalog(self):
        with (self.root / "APR_Mainline.toc").open("a", encoding="utf-8") as toc:
            toc.write(f"{NAVIGATION_LIBRARY.as_posix()}/Data/forever/Places.lua\n")
        with self.assertRaisesRegex(AssertionError, "navigation catalog"):
            validate(self.root)

    def test_rejects_unreferenced_navigation_declarations(self):
        self.write(NAVIGATION_LIBRARY / "Data/retail/More.lua", "-- forgotten declaration\n")
        with self.assertRaisesRegex(AssertionError, "More.lua"):
            validate(self.root)

    def test_rejects_missing_or_foreign_dungeon_catalogs(self):
        retail = '<Script file="Dungeons/DungeonsRetail.lua"/>'
        forever = '<Script file="Dungeons/DungeonsForever.lua"/>'
        for scripts in ("", retail, retail + forever):
            with self.subTest(scripts=scripts):
                self.write("APR-Core/data/Dungeons_Camelot.xml", f"<Ui>{scripts}</Ui>")
                with self.assertRaisesRegex(AssertionError, "Forever dungeon catalog"):
                    validate(self.root)

    def test_rejects_additional_catalog_outside_client_manifest(self):
        self.write("APR-Core/data/Dungeons/DungeonsClassic.lua", "-- offline fixture\n")
        with (self.root / "APR_Mainline.toc").open("a", encoding="utf-8") as toc:
            toc.write("APR-Core/data/Dungeons/DungeonsClassic.lua\n")
        with self.assertRaisesRegex(AssertionError, "Retail dungeon catalog"):
            validate(self.root)

    def test_forever_package_preserves_both_interfaces_and_rejects_retail(self):
        path = self.root / "APR_Camelot.toc"
        original = path.read_text(encoding="utf-8")
        for versions in ("16001", "16002", "16001, 16002, 120200", "16001, 16002, invalid"):
            with self.subTest(versions=versions):
                self.write(path.name, original.replace("16001, 16002", versions))
                with self.assertRaisesRegex(AssertionError, "Forever interface"):
                    validate(self.root)

    def test_rejects_missing_route(self):
        (self.root / "Routes/Camelot.lua").unlink()
        with self.assertRaises(AssertionError):
            validate(self.root)

    def test_rejects_shared_client_route(self):
        self.write("Routes/RouteList_Camelot.xml", '<Ui><Script file="Routes/Standard.lua"/></Ui>')
        with self.assertRaisesRegex(AssertionError, "both client families"):
            validate(self.root)

    def test_rejects_shipped_tests(self):
        (self.root / "tests").mkdir()
        with self.assertRaisesRegex(AssertionError, "Development files must not be distributed: tests"):
            validate(self.root)

    def test_rejects_development_files_in_runtime_folders(self):
        for relative in ("APR-Core/README.md", "APR-Core/assets/ui/mdi/plus.svg",
                         "APR-Core/assets/ui/mdi/manifest.json", "APR-Core/libs/Library/Library.toc"):
            with self.subTest(path=relative):
                self.write(relative, "development source")
                with self.assertRaises(AssertionError):
                    validate(self.root)
                (self.root / relative).unlink()

    def test_rejects_missing_nested_runtime_dependency(self):
        self.write("APR-Core/libs/LibAPRNavigation-1.0/Catalogue.xml", '<Ui><Include file="nested.xml"/></Ui>')
        self.write("APR-Core/libs/LibAPRNavigation-1.0/nested.xml", '<Ui><Script file="missing.lua"/></Ui>')
        with self.assertRaisesRegex(AssertionError, "Missing runtime dependency"):
            validate(self.root)

    def test_rejects_xml_dependencies_outside_package(self):
        package = self.root / "package"
        self.write("package/APR.toc", "Manifests/Catalogue.xml\n")
        outside = self.root / "Shared.xml"
        for reference in ("../../Shared.xml", outside.as_posix()):
            with self.subTest(reference=reference):
                self.write("package/Manifests/Catalogue.xml", f'<Ui><Include file={quoteattr(reference)}/></Ui>')
                with self.assertRaisesRegex(AssertionError, "Runtime dependency outside package root"):
                    validate_runtime_files(package, package / "APR.toc", "Standard")

    def test_accepts_xml_dependency_in_parent_directory_within_package(self):
        self.write("APR-Core/libs/LibAPRNavigation-1.0/Catalogue.xml", '<Ui><Script file="../Shared.lua"/></Ui>')
        self.write("APR-Core/libs/Shared.lua", "-- shared runtime dependency\n")
        validate(self.root)

    def test_keeps_runtime_artwork_and_license_notices(self):
        for relative in ("APR-Core/assets/ui/logo.tga", "APR-Core/assets/Arrow-APR.tga",
                         "CREDITS.md", "LICENSE", "APR-Core/assets/ui/mdi/LICENSE", "APR-Core/libs/Library/LICENSE"):
            self.write(relative, "runtime artwork or license")
        validate(self.root)

    def test_embedded_pack_requires_credits(self):
        self.terrain_manifests()
        (self.root / "CREDITS.md").unlink()
        with self.assertRaisesRegex(AssertionError, "Missing navigation data credits"):
            validate(self.root)

    def test_forever_base_runtime_requires_embedded_data_in_the_archive(self):
        self.terrain_manifests(pack=False)
        with self.assertRaisesRegex(AssertionError, "Incomplete or invalid embedded Forever Base"):
            validate(self.root)

    def test_accepts_wow_shared_schema_prefix(self):
        self.write("APR-Core/libs/LibAPRNavigation-1.0/Catalogue.xml",
                   '<Ui xsi:schemaLocation="http://www.blizzard.com/wow/ui/ UI.xsd">'
                   '<Script file="embedded.lua"/></Ui>')
        self.write("APR-Core/libs/LibAPRNavigation-1.0/embedded.lua", "-- embedded runtime dependency\n")
        validate(self.root)
        (self.root / "APR-Core/libs/LibAPRNavigation-1.0/embedded.lua").unlink()
        with self.assertRaises(AssertionError):
            validate(self.root)

    def terrain_manifests(self, *, pack=True):
        library = "APR-Core/libs/LibAPRNavigation-1.0"
        self.write(f"{library}/Catalogue.xml", '<Ui><Include file="Terrain_[Game].xml"/></Ui>')
        self.write(f"{library}/Terrain_Standard.xml", '<Ui/>')
        self.write(f"{library}/Terrain_Camelot.xml",
                   '<Ui><Script file="Terrain.lua"/><Script file="Terrain/WalkingBase.lua"/>'
                   '<Include file="Data/forever/Terrain/Terrain.xml"/></Ui>')
        self.write(f"{library}/Terrain.lua", "-- synthetic terrain provider\n")
        self.write(f"{library}/Terrain/WalkingBase.lua", "-- synthetic Base engine\n")
        base = f"{library}/Data/forever/Terrain"
        index = '<Ui><Script file="Nav/Nav7/Nav7.lua"/></Ui>' if pack else '<Ui/>'
        self.write(f"{base}/Terrain.xml", index)
        if pack:
            self.write(f"{base}/Nav/Nav7/Nav7.lua", "-- synthetic navigation data")
        self.write("CREDITS.md", "credits fixture")
        self.write("LICENSE", "license fixture")
        return library

    def test_accepts_terrain_loaded_only_by_forever(self):
        self.terrain_manifests()
        validate(self.root)

    def test_retail_can_load_the_reader_for_external_continent_data(self):
        library = self.terrain_manifests()
        self.write(f"{library}/Terrain/Runtime.xml", '<Ui/>')
        self.write(f"{library}/Terrain/RetailBaseData.lua", "-- synthetic terrain adapter")
        loader = ('<Ui><Include file="Terrain/Runtime.xml"/><Script file="Terrain/RetailBaseData.lua"/>'
                  '<Script file="Terrain/WalkingBase.lua"/><Script file="Terrain.lua"/></Ui>')
        self.write(f"{library}/Terrain_Standard.xml", loader)
        validate(self.root)
        for module, error in (("RetailBaseData", "terrain adapter"), ("WalkingBase", "shared walking engine")):
            self.write(f"{library}/Terrain_Standard.xml", loader.replace(f'<Script file="Terrain/{module}.lua"/>', ''))
            with self.assertRaisesRegex(AssertionError, error):
                validate(self.root)
        self.write(f"{library}/Terrain_Standard.xml", '<Ui><Include file="Terrain/Runtime.xml"/></Ui>')
        with self.assertRaisesRegex(AssertionError, "Retail must load its terrain provider"):
            validate(self.root)

    def test_rejects_retired_terrain_and_companions(self):
        library = self.terrain_manifests()
        retired = f"{library}/Data/forever/Terrain"
        self.write(f"{retired}/Base.xml", '<Ui/>')
        with self.assertRaisesRegex(AssertionError, "Retired Forever terrain in package"):
            validate(self.root)
        (self.root / retired / "Base.xml").unlink()
        for name in ("APR_NavData_Forever_4_3", "APR-ForeverTerrain7"):
            with self.subTest(name=name):
                companion = self.root.parent / name
                companion.mkdir()
                with self.assertRaisesRegex(AssertionError, "Retired Forever terrain companion in package"):
                    validate(self.root)
                companion.rmdir()

    def test_accepts_relative_package_directory(self):
        self.terrain_manifests()
        with chdir(self.root.parent):
            validate(Path(self.root.name))

    def test_rejects_terrain_runtime_loaded_by_retail(self):
        library = self.terrain_manifests()
        self.write(f"{library}/Terrain_Standard.xml", '<Ui><Script file="Terrain.lua"/></Ui>')
        with self.assertRaisesRegex(AssertionError, "Retail.*terrain"):
            validate(self.root)

    def test_rejects_nested_terrain_data_loaded_by_retail(self):
        library = self.terrain_manifests()
        self.write(f"{library}/Terrain_Standard.xml",
                   '<Ui><Include file="Data/forever/Terrain/Terrain.xml"/></Ui>')
        with self.assertRaisesRegex(AssertionError, "Retail.*terrain"):
            validate(self.root)

    def test_accepts_retail_runtime_for_its_generated_data_only(self):
        library = self.terrain_manifests()
        generated = "Data/retail/Terrain/Terrain.xml"
        standard = f'<Ui><Script file="Terrain.lua"/><Include file="{generated}"/></Ui>'
        self.write(f"{library}/Terrain_Standard.xml", standard)
        self.write(f"{library}/{generated}", '<Ui><Include file="7/Terrain.xml"/></Ui>')
        self.write(f"{library}/Data/retail/Terrain/7/Terrain.xml", '<Ui/>')
        validate(self.root)
        forever = "Data/forever/Terrain/Terrain.xml"
        self.write(f"{library}/{forever}", '<Ui/>')
        self.write(f"{library}/Terrain_Standard.xml", standard.replace('</Ui>', f'<Include file="{forever}"/></Ui>'))
        with self.assertRaisesRegex(AssertionError, "Retail.*Forever terrain"):
            validate(self.root)

    def test_rejects_missing_forever_terrain_provider(self):
        library = self.terrain_manifests()
        self.write(f"{library}/Terrain_Camelot.xml",
                   '<Ui><Include file="Data/forever/Terrain/Terrain.xml"/></Ui>')
        with self.assertRaisesRegex(AssertionError, "Forever.*terrain provider"):
            validate(self.root)
