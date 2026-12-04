"""Stage ordinary release files and return the paths requiring WoW Packager filters."""

import os
from pathlib import Path
import shutil
import sys


LIBRARY = Path("APR-Core/libs/LibAPRNavigation-1.0")
RETAIL_TERRAIN = LIBRARY / "Data/retail/Terrain"
RETAIL_TERRAIN_PREFIX = RETAIL_TERRAIN.as_posix() + "/"
WOW_UI_NAMESPACE = "http://www.blizzard.com/wow/ui/"
FOREVER_BASE_PREFIX = (LIBRARY / "Data/forever/Terrain").as_posix() + "/"


def stage(source, destination, entries, line_ending, *, include_retail_terrain=False):
    copied = 0
    for entry in entries:
        plain, name = entry.rstrip("\n").split("\t", 1)
        if not include_retail_terrain and name.startswith(RETAIL_TERRAIN_PREFIX):
            continue
        path = source / name
        if name.startswith(FOREVER_BASE_PREFIX):
            # Preserve the generated manifest and declaration hashes.
            target = destination / name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, target)
            copied += 1
            continue
        # TOCs select clients. Plain-copy can still declare an embedded library.
        if path.suffix == ".toc" or plain:
            yield name
            continue

        data = None
        if path.suffix in {".lua", ".xml", ".txt", ".md"}:
            data = path.read_bytes()
            # Every substitution, conditional block and embedded-library marker
            # contains @. Let the official filters decide what any such file means.
            if b"@" in data or b"\0" in data:
                yield name
                continue
            data = data.replace(b"\r\n", b"\n").removesuffix(b"\r")
            if line_ending == "dos":
                data = data.replace(b"\n", b"\r\n")

        target = destination / name
        target.parent.mkdir(parents=True, exist_ok=True)
        if data is None:
            shutil.copy(path, target)
        else:
            target.write_bytes(data)
        copied += 1
    # Retail can ship without its optional generated terrain catalogue.
    loader = destination / LIBRARY / "Terrain_Standard.xml"
    terrain = destination / RETAIL_TERRAIN
    if loader.is_file() and not any(path.is_file() for path in terrain.rglob("*")):
        terrain.mkdir(parents=True, exist_ok=True)
        (terrain / "Terrain.xml").write_bytes(f'<Ui xmlns="{WOW_UI_NAMESPACE}"/>'.encode("ascii"))
    print(f"Bulk copied {copied} release files", file=sys.stderr)


if __name__ == "__main__":
    include = os.getenv("APR_INCLUDE_RETAIL_TERRAIN") == "true"
    for name in stage(Path.cwd(), Path(sys.argv[1]), sys.stdin, sys.argv[2], include_retail_terrain=include):
        print(name)
