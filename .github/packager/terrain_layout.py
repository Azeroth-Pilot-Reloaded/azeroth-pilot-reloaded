"""Refresh the release layout from the same Retail client used to generate the graphs."""

import argparse
import json
import os
from pathlib import Path
import re
import sys

from terrain import CONFIG, PLATFORMS, ROOT, SOURCE


def refresh(generator, wow, report):
    os.environ["APR_ROOT"] = str(ROOT)
    sys.path.insert(0, str(generator.resolve()))
    from tools.terrain_ui.continent_pack import classify, client_geography, confirmed_entrances
    from tools.terrain_ui.native import DEFINITIONS

    client = client_geography(wow, DEFINITIONS)
    build = client["build"]
    worlds = {}
    for path in SOURCE.glob("[0-9]*/PACK.json"):
        manifest = json.loads(path.read_bytes())
        if (manifest["grid"]["build"], manifest["grid"]["product"]) != (build, "wow"):
            raise ValueError(f"{path} and installed client {build} differ")
        worlds[int(path.parent.name)] = path.parent / manifest["loadOrder"][0]
    if not worlds:
        raise ValueError(f"No Retail worlds under {SOURCE}")

    layout_file = CONFIG / "continents.json"
    previous = json.loads(layout_file.read_bytes()) if layout_file.is_file() else {}
    expected = set(worlds)
    if report:
        generation = json.loads(report.read_bytes())
        if (generation["client"], generation["build"]) != ("wow", build):
            raise ValueError("Generation report and installed Retail client differ")
        expected.update(generation["selectedWorlds"])
    if previous.get("build") == build:
        expected.update(previous.get("pendingWorlds", []))

    def area_parents(world):
        if world not in worlds:
            return set()
        parents = re.search(rb'\["areaParents"\]=\{([^{}]*)\}', worlds[world].read_bytes())
        return set(map(int, re.findall(rb'\]=(\d+)', parents[1]))) - {0} if parents else set()

    groups, _, french = classify(client, expected, confirmed_entrances(), area_parents)
    english = client["continentNames"]
    english["0"], french[0] = "Other Worlds", "Autres mondes"
    projects_file = CONFIG / "projects.json"
    projects = json.loads(projects_file.read_bytes())
    rows = []
    for continent, members in sorted(groups.items()):
        addon = f"APR_Terrain_C{continent}" if continent else "APR_Terrain_OtherWorlds"
        row = dict(name=english[str(continent)], fr=french[continent], worlds=sorted(members))
        rows.append(f"    {json.dumps(addon)}: {json.dumps(row, ensure_ascii=False)}")
        projects.setdefault(addon, dict.fromkeys(PLATFORMS))
    pending = sorted(expected - worlds.keys())
    layout = (f'{{\n  "build": {json.dumps(build)},\n  "pendingWorlds": {json.dumps(pending)},\n'
              + '  "continents": {\n' + ",\n".join(rows) + "\n  }\n}\n")
    projects_file.write_text(json.dumps(projects, indent=2) + "\n", encoding="utf-8", newline="\n")
    layout_file.write_text(layout, encoding="utf-8", newline="\n")
    print(f"{build}: {len(worlds)} installed worlds, {len(pending)} awaiting generation, {len(groups)} addons")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--generator", type=Path, default=ROOT.parent / "Route-generator")
    parser.add_argument("--wow", type=Path, default=Path(r"D:\Jeux\World of Warcraft"))
    parser.add_argument("--report", type=Path, help="Generation report listing expected worlds for this build")
    args = parser.parse_args()
    refresh(args.generator, args.wow, args.report)
