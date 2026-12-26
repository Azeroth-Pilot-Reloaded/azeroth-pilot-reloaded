"""Validate runtime dependencies and client-specific loading in an APR release."""
from pathlib import Path
import argparse
import re
import xml.etree.ElementTree as ET


FOREVER_WALKING_RUNTIME = {
    'ForeverProvider.lua', 'ForeverBase.lua', 'ForeverBaseData.lua', 'ForeverBaseDetail.lua',
}
NAVIGATION_LIBRARY = Path('APR-Core/libs/LibAPRNavigation-1.0')
FOREVER_BASE = Path('Data/forever/Terrain')
DUNGEONS = Path('APR-Core/data/Dungeons')


def read_manifest(path):
    text = path.read_text(encoding='utf-8-sig')
    # WoW accepts the shared xsi schema prefix without a local declaration;
    # Embedded library manifests can rely on that convention.
    if 'xsi:' in text and 'xmlns:xsi=' not in text:
        text = re.sub(r'<Ui\b', '<Ui xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"', text, count=1)
    return ET.fromstring(text)


def is_navigation_catalog_file(library, path):
    # Data/<profile>/*.lua includes declarations loaded via the terrain selector.
    # The generated packs under Data/<profile>/Terrain have their own checks.
    return (path.parent == library and path.match('Catalog_*.xml')
            or path.parent.parent == library / 'Data' and path.suffix == '.lua')


def validate_runtime_files(root, toc, game):
    root = root.resolve()
    visited = set()

    def resolve_dependency(path):
        path = path.resolve()
        if not path.is_relative_to(root):
            raise AssertionError(f'Runtime dependency outside package root: {path}')
        return path

    def visit(path):
        assert path.is_file(), f'Missing runtime dependency: {path.relative_to(root)}'
        if path in visited:
            assert not is_navigation_catalog_file(root / NAVIGATION_LIBRARY, path), \
                f'Duplicate navigation catalog dependency: {path.relative_to(root)}'
            return
        visited.add(path)
        if path.suffix != '.xml':
            return
        for reference in manifest_references(path, game):
            nested = resolve_dependency(path.parent / reference)
            visit(nested if nested.is_file() else resolve_dependency(root / reference))

    for line in resolve_dependency(toc).read_text(encoding='utf-8-sig').splitlines():
        if line.strip() and not line.lstrip().startswith('#'):
            reference = line.strip().replace('\\', '/').replace('[Game]', game)
            visit(resolve_dependency(root / reference))
    return visited


def manifest_references(path, game):
    for element in read_manifest(path).iter():
        if element.tag.rsplit('}', 1)[-1] in ('Include', 'Script') and 'file' in element.attrib:
            yield element.attrib['file'].replace('\\', '/').replace('[Game]', game)


def validate_dungeon_loading(root, files, game):
    directory = (root / DUNGEONS).resolve()
    profile = {'Standard': 'Retail', 'Camelot': 'Forever'}[game]
    loaded = {path for path in files if path.is_relative_to(directory) and path.suffix == '.lua'}
    assert loaded == {directory / f'Dungeons{profile}.lua'}, \
        f'{game} must load only the {profile} dungeon catalog, found {sorted(path.name for path in loaded)}'


def validate_navigation_loading(root, files, game):
    library = (root / NAVIGATION_LIBRARY).resolve()
    profile = {'Standard': 'retail', 'Camelot': 'forever'}[game]
    declarations = set((library / 'Data' / profile).glob('*.lua'))
    assert declarations, f'Missing {profile} navigation catalog declarations'
    expected = declarations | {library / f'Catalog_{game}.xml'}
    loaded = {path for path in files if is_navigation_catalog_file(library, path)}
    assert loaded == expected, (
        f'{game} navigation catalog mismatch: '
        f'missing {sorted(str(path.relative_to(library)) for path in expected - loaded)}, '
        f'unexpected {sorted(str(path.relative_to(library)) for path in loaded - expected)}'
    )


def validate_terrain_loading(root, files, game):
    library = (root / NAVIGATION_LIBRARY).resolve()
    retail_terrain = library / 'Data/retail/Terrain'
    forever_base = library / FOREVER_BASE
    if game == 'Standard':
        has_retail_terrain = retail_terrain / 'Terrain.xml' in files
        has_reader = library / 'Terrain/Runtime.xml' in files
        for path in files:
            if not path.is_relative_to(library):
                continue
            relative = path.relative_to(library)
            assert relative.name not in FOREVER_WALKING_RUNTIME and not path.is_relative_to(forever_base), \
                f'Retail must not load Forever terrain: {relative}'
            if (has_reader or has_retail_terrain) and (relative == Path('Terrain.lua') or relative.parts[0] == 'Terrain'):
                continue
            if has_retail_terrain and path.is_relative_to(retail_terrain):
                continue
            assert relative.name != 'Terrain.lua' and 'Terrain' not in relative.parts, \
                f'Retail must not load Forever terrain: {relative}'
        if has_reader or has_retail_terrain:
            assert library / 'Terrain.lua' in files, 'Retail must load its terrain provider'
        if has_reader:
            assert library / 'Terrain/RetailBaseData.lua' in files, 'Retail must load its terrain adapter'
            assert library / 'Terrain/WalkingBase.lua' in files, 'Retail must load the shared walking engine'
    elif (library / 'Terrain_Camelot.xml').is_file():
        assert library / 'Terrain.lua' in files, 'Forever must load its terrain provider'
        assert not any(path.is_relative_to(retail_terrain) for path in files), 'Forever must not load Retail terrain'
        assert library / 'Terrain/WalkingBase.lua' in files, 'Forever must load its Base terrain engine'
        assert library / 'Terrain/RetailBaseData.lua' not in files, 'Forever must not load the Retail tile reader'
        index = forever_base / 'Terrain.xml'
        assert index in files, 'Forever must load the embedded Base manifest'
        declared = [(forever_base / reference).resolve() for reference in manifest_references(index, game)]
        shipped = {path.resolve() for path in (forever_base / 'Nav').rglob('*.lua')}
        assert shipped and len(declared) == len(shipped) and set(declared) == shipped and shipped <= files, \
            'Incomplete or invalid embedded Forever Base navigation pack'
        assert (root / 'CREDITS.md').is_file(), 'Missing navigation data credits'
        assert (root / 'LICENSE').is_file(), 'Missing navigation data license'


def validate_runtime_only(root):
    for name in ('tools', 'tests', 'docs', 'readme', '.github', '.githooks', '.vscode', '.cache', '.venv'):
        assert not (root / name).exists(), f'Development files must not be distributed: {name}'
    for path in root.rglob('*'):
        if not path.is_file():
            continue
        relative = path.relative_to(root)
        # The packager generates the release changelog; license notices also stay.
        if relative.as_posix() in ('CHANGELOG.md', 'CREDITS.md') or path.name.upper().startswith(('LICENSE', 'COPYING')):
            continue
        assert not any(part.startswith('.') for part in relative.parts), f'Repository metadata in package: {relative}'
        assert path.suffix.lower() not in ('.md', '.svg', '.json', '.py', '.cmd', '.yml', '.yaml'), \
            f'Development source in package: {relative}'
        assert not (path.suffix == '.toc' and len(relative.parts) > 1), f'Standalone library TOC in package: {relative}'


def route_entries(toc):
    return [line.strip().replace('\\', '/') for line in toc.read_text(encoding='utf-8-sig').splitlines()
            if line.strip().startswith('Routes/')]


def validate_navigation(root, toc, game):
    entries = [line.strip().replace('\\', '/') for line in toc.read_text(encoding='utf-8-sig').splitlines()]
    entry = 'APR-Core/libs/LibAPRNavigation-1.0/LibAPRNavigation.xml'
    assert entries.count(entry) == 1, f'{toc.name} must load the navigation catalogue once'
    assert not any('Farstrider' in line for line in entries if line and not line.startswith('#')), 'Legacy navigation must not be loaded'
    assert (root / entry).is_file(), 'Missing navigation catalogue'


def validate(root):
    library = root / NAVIGATION_LIBRARY
    forever_terrain = library / FOREVER_BASE
    assert not (library / 'Data/forever/Base').exists() and all(
        entry.name in {'Terrain.xml', 'Nav'} for entry in forever_terrain.glob('*')
    ), 'Retired Forever terrain in package'
    assert not any(path for pattern in ('APR_NavData_Forever_*', 'APR-ForeverTerrain*')
                   for path in root.parent.glob(pattern)), 'Retired Forever terrain companion in package'
    retail = root / 'APR_Mainline.toc'
    forever = root / 'APR_Camelot.toc'
    assert retail.is_file() and forever.is_file(), 'Both client TOCs must exist in the same package'
    for toc in (retail, forever, root / 'APR.toc'):
        assert route_entries(toc) == ['Routes/RouteList_[Game].xml'], f'{toc.name} must select routes by client'
    forever_toc = forever.read_text(encoding='utf-8-sig')
    headers = re.findall(r'^## Interface:[ \t]*([^\r\n]+)', forever_toc, re.MULTILINE)
    assert len(headers) == 1, 'Expected one Forever interface declaration'
    versions = {value.strip() for value in headers[0].split(',')}
    assert all(re.fullmatch(r'16[0-9]{3}', value) for value in versions), 'Invalid Forever interface'
    assert {'16001', '16002'} <= versions, 'Missing supported Forever interface'
    validate_navigation(root, retail, 'Standard')
    validate_navigation(root, forever, 'Camelot')
    validate_navigation(root, root / 'APR.toc', 'Standard')
    for toc, game in ((retail, 'Standard'), (forever, 'Camelot'),
                      (root / 'APR.toc', 'Standard'), (root / 'APR.toc', 'Camelot')):
        files = validate_runtime_files(root, toc, game)
        validate_dungeon_loading(root, files, game)
        validate_navigation_loading(root, files, game)
        validate_terrain_loading(root, files, game)
    manifests = [root/'Routes/RouteList_Standard.xml', root/'Routes/RouteList_Camelot.xml']
    scripts = []
    for manifest in manifests:
        entries = [element.attrib['file'] for element in read_manifest(manifest)]
        assert all((root / entry).is_file() for entry in entries)
        assert len(entries) == len(set(entries)), f'Duplicate route in {manifest.name}'
        scripts.append(set(entries))
    assert not scripts[0] & scripts[1], 'A route file is loaded by both client families'
    validate_runtime_only(root)
    print(f'Package passed: Retail ({len(scripts[0])} route files), Forever ({len(scripts[1])} route files), complete runtime dependencies, no development files')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('package', type=Path, help='Unpacked addon directory, normally .release/APR')
    validate(parser.parse_args().package)
