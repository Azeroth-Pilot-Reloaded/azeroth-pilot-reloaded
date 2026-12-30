"""Build independently installable Retail terrain addons from the generated APR catalogue."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from xml.etree import ElementTree
import zipfile


TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parents[1]
LIB = ROOT / "APR-Core/libs/LibAPRNavigation-1.0"
SOURCE = LIB / "Data/retail/Terrain"
CONFIG = TOOLS / "terrain"
LAYOUT_FILE = "layout.json"
LIMIT = 250_000_000
PLATFORMS = {"curseforge": "X-Curse-Project-ID", "wago": "X-Wago-ID", "wowinterface": "X-WoWI-ID"}
BLOCK = re.compile(rb'"([A-Za-z0-9+/=]+)"')


def declared_worlds(index):
    declared = set()
    for entry in ElementTree.fromstring(index):
        name = entry.attrib["file"]
        if re.fullmatch(r"wow(?:t|xptr|_beta)/\d+/Terrain\.xml", name):
            continue
        match = re.fullmatch(r"(\d+)/Terrain\.xml", name)
        if not match or int(match[1]) in declared:
            raise ValueError(f"Unexpected Retail index entry {name}")
        declared.add(int(match[1]))
    return declared


def catalogue():
    layout = json.loads((CONFIG / LAYOUT_FILE).read_bytes())
    projects = json.loads((CONFIG / "projects.json").read_bytes())
    packs = layout["packs"]
    if not re.fullmatch(r"\d+\.\d+\.\d+\.\d+", layout["build"]) or not packs.keys() <= projects.keys():
        raise ValueError("Invalid build or mismatched terrain addon and project lists")
    declared = declared_worlds((SOURCE / "Terrain.xml").read_bytes())
    assigned = set()
    main_toc = (ROOT / "APR.toc").read_text(encoding="utf-8")
    used = {key: set(re.findall(rf"^## {tag}:\s*(\S+)", main_toc, re.M)) for key, tag in PLATFORMS.items()}
    for addon, pack in packs.items():
        if not re.fullmatch(r"APR_Terrain_(?:[CE]\d+|OtherWorlds)", addon):
            raise ValueError(f"Invalid addon folder {addon}")
        worlds = pack["worlds"]
        if not worlds or len(worlds) != len(set(worlds)) or any(type(w) is not int or w < 0 for w in worlds):
            raise ValueError(f"Invalid world list for {addon}")
        assigned.update(worlds)
        if projects[addon].keys() != PLATFORMS.keys():
            raise ValueError(f"Unexpected platform list for {addon}")
        for key, value in projects[addon].items():
            if value is None:
                continue
            pattern = r"[A-Za-z0-9]+" if key == "wago" else r"[1-9]\d*"
            if not re.fullmatch(pattern, str(value)) or str(value) == "0" or str(value) in used[key]:
                raise ValueError(f"Invalid or duplicate {key} project ID for {addon}")
            used[key].add(str(value))
    pending = set(layout.get("pendingWorlds", []))
    unexpected = (assigned - declared - pending) | (declared - assigned) | (pending - assigned)
    if unexpected:
        raise ValueError(f"Terrain addon layout and Retail index differ on world IDs {sorted(unexpected)}")
    available = {}
    for addon, pack in packs.items():
        worlds = [w for w in pack["worlds"] if w in declared]
        if worlds:
            available[addon] = {**pack, "worlds": worlds}
    if not available:
        raise ValueError("No generated Retail maps to package")
    return layout["build"], available, projects


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, encoding="utf-8").strip()


def changed_packs(packs, release_tag):
    if git("rev-parse", "--is-shallow-repository") == "true":
        raise ValueError("Terrain release planning requires full tag history")
    previous = git("describe", "--tags", "--match=v[0-9]*", f"--exclude={release_tag}",
                   "--abbrev=0", "--always", "HEAD")
    layout = (CONFIG / LAYOUT_FILE).relative_to(ROOT).as_posix()
    if not previous.startswith("v") or not git("ls-tree", previous, "--", layout):
        print("First Retail terrain release, building all packs.", file=sys.stderr)
        return packs

    source = SOURCE.relative_to(ROOT).as_posix()
    prior = json.loads(git("show", f"{previous}:{layout}"))["packs"]
    declared = declared_worlds(git("show", f"{previous}:{source}/Terrain.xml"))

    # Tree IDs include every file in a world without downloading the terrain blobs.
    def world_trees(ref):
        rows = git("ls-tree", "-d", "--format=%(path) %(objectname)", f"{ref}:{source}")
        return dict(row.split(" ", 1) for row in rows.splitlines())

    before, after = world_trees(previous), world_trees("HEAD")
    changed = {}
    for addon, pack in packs.items():
        old_worlds = [w for w in prior.get(addon, {}).get("worlds", []) if w in declared]
        if old_worlds != pack["worlds"] or any(before[str(w)] != after[str(w)] for w in pack["worlds"]):
            changed[addon] = pack
    print(f"Retail terrain changes since {previous}: {len(changed)} of {len(packs)} packs.", file=sys.stderr)
    return changed


def matrix(packs, projects):
    rows = []
    for addon, pack in packs.items():
        directories = [(SOURCE / str(w)).relative_to(ROOT).as_posix() for w in pack["worlds"]]
        rows.append({"addon": addon, "directories": "\n".join(directories)})
    return {"include": rows}, {"include": [
        {"addon": addon} for addon in packs if any(projects[addon].values())
    ]}


def encode_worlds(worlds, build, stage):
    for w in worlds:
        directory = SOURCE / str(w)
        order = [e.attrib["file"] for e in ElementTree.parse(directory / "Terrain.xml").getroot()]
        manifest = json.loads((directory / "PACK.json").read_bytes())
        if not order or order != manifest["loadOrder"] or sorted(order) != sorted(manifest["files"]):
            raise ValueError(f"Invalid script load order for world {w}")
    workers = min(4, os.cpu_count() or 1, len(worlds))

    def encode(batch):
        subprocess.run(["node", TOOLS / "terrain_records.cjs", SOURCE, stage, build, *map(str, batch)], check=True)

    with ThreadPoolExecutor(workers) as pool:
        list(pool.map(encode, [worlds[i::workers] for i in range(workers)]))


def script_with_shared_blocks(source, block_ids):
    # WoW passes the same private addon table to every file in its TOC.
    # Number each compressed string on first use, including across phased worlds.
    out = bytearray()
    for line in source.splitlines(keepends=True):
        if line.startswith(b"D.packed."):
            def reference(match):
                block = match[1]
                if block == b"columns":
                    return match[0]
                key = hashlib.sha256(block).digest()
                index = block_ids.get(key)
                if index is None:
                    index = len(block_ids) + 1
                    block_ids[key] = index
                    out.extend(b"B[%d]=%s\n" % (index, match[0]))
                return b"B[%d]" % index
            line = BLOCK.sub(reference, line)
        out.extend(line)
    return bytes(out)


def check_size(path):
    size = path.stat().st_size
    if not 0 < size <= LIMIT:
        raise ValueError(f"{path.name} is {size:,} bytes (limit {LIMIT:,})")
    return size


def retail_interface(build):
    major, minor, patch, _ = map(int, build.split("."))
    return major * 10000 + minor * 100 + patch


def verify_archive(path, addon, build, projects):
    toc_path = f"{addon}/{addon}_Mainline.toc"
    with zipfile.ZipFile(path) as z:
        if [name for name in z.namelist() if name.lower().endswith(".toc")] != [toc_path]:
            raise ValueError(f"Expected a single Retail TOC at {toc_path}")
        toc = z.read(toc_path).decode()
        lines = toc.splitlines()
        interfaces = [line for line in lines if re.match(r"##\s*(?:X-)?Interface\b", line, re.I)]
        if interfaces != [f"## Interface: {retail_interface(build)}"]:
            raise ValueError(f"Expected only the Retail interface for {build} in {toc_path}")
        for platform, tag in PLATFORMS.items():
            ids = [line.split(": ", 1)[1] for line in lines if line.startswith(f"## {tag}: ")]
            if ids != ([str(projects[platform])] if projects[platform] else []):
                raise ValueError(f"{platform} project in {toc_path} differs from projects.json")
        if bad := z.testzip():
            raise ValueError(f"Bad ZIP checksum in {bad}")
    return toc


def archive(addon, pack, projects, build, stage, out):
    toc = [f"## Interface: {retail_interface(build)}",
           f"## Title: APR Terrain - {pack['name']}", f"## Title-frFR: APR Terrain - {pack['fr']}",
           "## Dependencies: APR", f"## Version: {build}"]
    toc.extend(f"## {tag}: {projects[key]}" for key, tag in PLATFORMS.items() if projects[key])
    toc.append("")
    block_ids = {}
    filename = f"{addon}-{build}.zip"
    with tempfile.TemporaryDirectory(dir=out) as temporary:
        candidate = Path(temporary) / filename
        with zipfile.ZipFile(candidate, "w") as z:
            def write(name, body):
                z.writestr(zipfile.ZipInfo(f"{addon}/{name}"), body,
                           compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)

            write("LICENSE-GPL3", (LIB / "LICENSE-GPL3").read_bytes())
            write("Init.lua", b"local _, addon = ...\naddon.blocks = {}\n")
            toc.append("Init.lua")
            for w in pack["worlds"]:
                order = json.loads((SOURCE / str(w) / "PACK.json").read_bytes())["loadOrder"]
                for relative in order:
                    name = f"{w}/{relative}"
                    script = script_with_shared_blocks((stage / name).read_bytes(), block_ids)
                    write(name, b"local _, addon = ...\nlocal B = addon.blocks\n" + script)
                    toc.append(name)
            write("Finish.lua", b"local _, addon = ...\naddon.blocks = nil\n")
            toc.append("Finish.lua")
            write(addon + "_Mainline.toc", ("\n".join(toc) + "\n").encode())
        size = check_size(candidate)
        verify_archive(candidate, addon, build, projects)
        os.replace(candidate, out / filename)
    print(f"{filename}  {size:,} bytes  ({len(pack['worlds'])} worlds)", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    plan = commands.add_parser("matrix")
    plan.add_argument("--release-tag")
    pack = commands.add_parser("build")
    pack.add_argument("--addon")
    pack.add_argument("--output", type=Path, default=ROOT / "target/retail-terrain")
    args = parser.parse_args()
    build, packs, projects = catalogue()
    if args.command == "matrix":
        if args.release_tag:
            packs = changed_packs(packs, args.release_tag)
        jobs, publish = matrix(packs, projects)
        print("jobs=" + (json.dumps(jobs) if jobs["include"] else ""))
        print("publish=" + json.dumps(publish))
        print("configured=" + ("true" if publish["include"] else "false"))
        return
    if args.addon:
        packs = {args.addon: packs[args.addon]}
    worlds = sorted({w for pack in packs.values() for w in pack["worlds"]})
    args.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.output) as temporary:
        stage = Path(temporary)
        encode_worlds(worlds, build, stage)
        for addon, pack in packs.items():
            archive(addon, pack, projects[addon], build, stage, args.output)


if __name__ == "__main__":
    main()
