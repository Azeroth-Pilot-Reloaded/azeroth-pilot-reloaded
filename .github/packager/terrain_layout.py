"""Refresh the release layout from the same Retail client used to generate the graphs."""

import argparse
from collections import defaultdict
import json
import os
from pathlib import Path
import re
import sys

from terrain import CONFIG, LAYOUT_FILE, PLATFORMS, ROOT, SOURCE


EXPANSIONS = {
    1: "The Burning Crusade",
    2: "Wrath of the Lich King",
    3: "Cataclysm",
    4: "Mists of Pandaria",
    5: "Warlords of Draenor",
    6: "Legion",
    7: "Battle for Azeroth",
    8: "Shadowlands",
    9: "Dragonflight",
    10: "The War Within",
    11: "Midnight",
}
BASE_CONTINENTS = {12, 13}
CONTINENT_EXPANSIONS = {
    101: 1, 113: 2, 948: 3, 424: 4, 572: 5, 619: 6, 905: 6, 875: 7, 876: 7,
    1550: 8, 1978: 9, 2274: 10, 2537: 11,
}


def expansion_packs(client, geography, french):
    maps = {row["ID"]: row["ExpansionID"] for row in client["Map"]}
    continents = defaultdict(set)
    for continent, worlds in geography.items():
        for world in worlds:
            continents[world].add(continent)

    # Main world maps may also contain physical zones on either base continent.
    # Keep their original terrain available in those packs as well as in the
    # expansion. A scenario with the same projections belongs to its expansion.
    expansion_worlds = {
        row["MapID"] for row in client["UiMapAssignment"]
        if row["OrderIndex"] == 0
        and row["UiMapID"] in CONTINENT_EXPANSIONS
        and CONTINENT_EXPANSIONS[row["UiMapID"]] == maps.get(row["MapID"])
    }

    packs = {}

    def add(addon, name, title_fr, world):
        pack = packs.setdefault(addon, dict(name=name, fr=title_fr, worlds=[]))
        pack["worlds"].append(world)

    for world, locations in sorted(continents.items()):
        expansion = max(0, maps[world])
        base = locations & BASE_CONTINENTS
        if not expansion or world in expansion_worlds:
            for continent in sorted(base):
                add(f"APR_Terrain_C{continent}", client["continentNames"][str(continent)], french[continent], world)
        if not expansion:
            if base:
                continue
            candidates = {CONTINENT_EXPANSIONS[c] for c in locations if c in CONTINENT_EXPANSIONS}
            expansion = next(iter(candidates)) if len(candidates) == 1 else 0
        if expansion:
            if expansion not in EXPANSIONS:
                raise ValueError(f"Unknown expansion {expansion} for map {world}")
            name = EXPANSIONS[expansion]
            add(f"APR_Terrain_E{expansion}", name, name, world)
        else:
            add("APR_Terrain_OtherWorlds", "Other Worlds", "Autres mondes", world)
    return packs


def refresh(generator, wow, report, geography_file=None):
    os.environ["APR_ROOT"] = str(ROOT)
    sys.path.insert(0, str(generator.resolve()))
    from tools.terrain_ui.continent_pack import classify, client_geography, confirmed_entrances
    from tools.terrain_ui.native import DEFINITIONS

    client = json.loads(geography_file.read_bytes()) if geography_file else client_geography(wow, DEFINITIONS)
    build = client["build"]
    worlds = {}
    for path in SOURCE.glob("[0-9]*/PACK.json"):
        manifest = json.loads(path.read_bytes())
        if (manifest["grid"]["build"], manifest["grid"]["product"]) != (build, "wow"):
            raise ValueError(f"{path} and client geography for {build} differ")
        worlds[int(path.parent.name)] = path.parent / manifest["loadOrder"][0]
    if not worlds:
        raise ValueError(f"No Retail worlds under {SOURCE}")

    layout_file = CONFIG / LAYOUT_FILE
    previous_file = layout_file if layout_file.is_file() else CONFIG / "continents.json"
    previous = json.loads(previous_file.read_bytes()) if previous_file.is_file() else {}
    expected = set(worlds)
    if report:
        generation = json.loads(report.read_bytes())
        if (generation["client"], generation["build"]) != ("wow", build):
            raise ValueError("Generation report and Retail client geography differ")
        expected.update(generation["selectedWorlds"])
    if previous.get("build") == build:
        expected.update(previous.get("pendingWorlds", []))

    def area_parents(world):
        if world not in worlds:
            return set()
        parents = re.search(rb'\["areaParents"\]=\{([^{}]*)\}', worlds[world].read_bytes())
        return set(map(int, re.findall(rb'\]=(\d+)', parents[1]))) - {0} if parents else set()

    geography, _, french = classify(client, expected, confirmed_entrances(), area_parents)
    packs = expansion_packs(client, geography, french)
    projects_file = CONFIG / "projects.json"
    projects = json.loads(projects_file.read_bytes())
    projects = {addon: ids for addon, ids in projects.items() if addon in packs or any(ids.values())}
    rows = []
    for addon, row in sorted(packs.items()):
        rows.append(f"    {json.dumps(addon)}: {json.dumps(row, ensure_ascii=False)}")
        projects.setdefault(addon, dict.fromkeys(PLATFORMS))
    pending = sorted(expected - worlds.keys())
    layout = (f'{{\n  "build": {json.dumps(build)},\n  "pendingWorlds": {json.dumps(pending)},\n'
              + '  "packs": {\n' + ",\n".join(rows) + "\n  }\n}\n")
    projects_file.write_text(json.dumps(projects, indent=2) + "\n", encoding="utf-8", newline="\n")
    layout_file.write_text(layout, encoding="utf-8", newline="\n")
    print(f"{build}: {len(worlds)} installed worlds, {len(pending)} awaiting generation, {len(packs)} addons")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--generator", type=Path, default=ROOT.parent / "Route-generator")
    inputs = parser.add_mutually_exclusive_group()
    inputs.add_argument("--wow", type=Path, default=Path(r"D:\Jeux\World of Warcraft"))
    inputs.add_argument("--geography", type=Path, help="Client geography snapshot matching the generated packs")
    parser.add_argument("--report", type=Path, help="Generation report listing expected worlds for this build")
    args = parser.parse_args()
    refresh(args.generator, args.wow, args.report, args.geography)
