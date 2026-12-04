"""Replay a world-space walking trace through the APR Base terrain provider.

Input JSON: build, world, evidence ("geometry" or "recording"), points (north,
west, altitude in yards). Optional blocked entries are pairs of XYZ points
for explicitly observed failed ascents. Movement modes, loading screens and
teleports must be split into separate traces. Only nearby consecutive samples
can provide evidence about a single straight walking instruction.

--inspect A B --terrain EXE --geometry DIR --extract DIR rebuilds a local
fine surface window from the client, including swept entry and exit joins.
Use that independent geometry to investigate a refused passage.

Use /aprrc walktrace start and /aprrc walktrace stop in the route recorder.
After the client saves APR-Recorder.lua, pass that file here with --record ID.
--list-recordings lists the available uninterrupted walking intervals.
"""
import argparse
import base64
from collections import deque
import hashlib
import json
import math
from pathlib import Path
import re
import subprocess
import xml.etree.ElementTree as ET
import zlib

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[2]
LIB = ROOT / "APR-Core/libs/LibAPRNavigation-1.0"


def xyz(values):
    if not isinstance(values, list) or len(values) != 3 or not all(
        type(v) in (float, int) and math.isfinite(v) for v in values
    ):
        raise ValueError(f"Expected a finite world position: {values!r}")
    return values


def recordings(path):
    # Read only numeric records from the SavedVariables file, without executing Lua.
    traces = {}
    for match in re.finditer(rb'"APRWalk1/(\d+)/(\d+\.\d+\.\d+\.\d+)/(\d+)/([\d.]+)/([-\d.]+)/([-\d.]+)/([-\d.]+)"', path.read_bytes()):
        key, build, world, elapsed, x, y, z = match.groups()
        build, world, elapsed = build.decode(), int(world), float(elapsed)
        row = traces.setdefault(int(key), {"build": build, "world": world, "evidence": "recording",
                                           "points": [], "seconds": []})
        if (row["build"], row["world"]) != (build, world) or (row["seconds"] and elapsed < row["seconds"][-1]):
            raise ValueError("Recording identity or sample time changed")
        row["points"].append(xyz([float(x), float(y), float(z)]))
        row["seconds"].append(elapsed)
    return traces


class Reader:
    def __init__(self, build, catalog=None, library=LIB):
        if not isinstance(build, str) or not re.fullmatch(r"\d+\.\d+\.\d+\.\d+", build):
            raise ValueError("Expected the Forever client's version and build number")
        embedded = library / "Data/forever/Terrain"
        self.catalog = catalog or embedded
        manifest = (self.catalog / "PACK.json").read_bytes()
        generation = json.loads((self.catalog / "Generation.json").read_bytes())
        self.digest = hashlib.sha256(manifest).hexdigest()
        if self.digest != generation["packManifestSha256"]:
            raise ValueError("Checksum mismatch for APR Base file PACK.json")
        pack = json.loads(manifest)
        if (pack["profile"], pack["format"]) != ("forever", "base"):
            raise ValueError("Expected an APR Base terrain catalogue")
        self.source_build = pack["grid"]["build"]
        self.worlds = {int(world) for world in pack["maps"]}
        self.hashes = pack["files"] | {"Terrain.xml": pack["terrainManifestSha256"]}
        self.lua = lua = LuaRuntime(encoding=None, unpack_returned_tuples=True)
        lua.globals().decode = base64.b64decode
        lua.globals().inflate = zlib.decompress
        lua.globals().version, lua.globals().number = (v.encode() for v in build.rsplit(".", 1))
        lua.execute("""
            function GetBuildInfo() return version,number,nil,16001 end
            strmatch=string.match
            Enum={CompressionMethod={Zlib=1}}
            C_EncodingUtil={DecodeBase64=function(s) return decode(s) end,
                DecompressString=function(s) return inflate(s) end}
        """)

        def load(path):
            if path == embedded / "Terrain.xml":
                for child in ET.fromstring(self.verified("Terrain.xml")):
                    name = child.attrib["file"]
                    lua.execute(self.verified(name), name=name)
                return
            if path.suffix == ".xml":
                for child in ET.parse(path).getroot():
                    if name := child.get("file"):
                        load(path.parent / name.replace("\\", "/"))
            else:
                lua.execute(path.read_bytes(), name=str(path))

        load(library.parent / "HereBeDragons/LibStub/LibStub.lua")
        for name in ("Core.lua", "Geography.lua", "Data/forever/Geography.lua",
                     "Data/forever/Passages.lua", "Terrain_Camelot.xml"):
            load(library / name)
        self.query = lua.eval("""
            function(map,a,b,segment)
                local lib=LibStub("LibAPRNavigation-1.0")
                local provider=setmetatable({profile="forever",env={}},lib.Instance):GetWalkingProvider()
                if not provider:HasMap(map) then return "unavailable" end
                local function point(v) return {instanceID=map,x=v[1],y=v[2],z=v[3]} end
                local options={clock=function() return 0 end,walkSpeed=7}
                local make=segment and provider.CreateWalkingSegmentJob or provider.CreatePathJob
                local job=make(provider,point(a),point(b),options)
                for i=1,8192 do
                    local state,result=job:Step(1024,1000)
                    assert(not job.error,job.error)
                    if state~="planning" then return state,result and result.path end
                end
                job:Cancel()
                return "budget"
            end
        """)

    def verified(self, name):
        content = (self.catalog / name).read_bytes()
        if hashlib.sha256(content).hexdigest() != self.hashes.get(name):
            raise ValueError(f"Checksum mismatch for APR Base file {name}")
        return content

    def run(self, world, a, b, segment=False):
        if world not in self.worlds:
            return "unavailable", []
        result = self.query(world, self.lua.table_from(a), self.lua.table_from(b), segment)
        state, path = result if isinstance(result, tuple) else (result, None)
        points = [] if path is None else [[path[i][k] for k in (b"x", b"y", b"z")]
                                          for i in range(1, len(path)+1)]
        return state.decode(), points


def replay(reader, trace):
    points = [xyz(p) for p in trace["points"]]
    evidence, world = trace["evidence"], trace["world"]
    if evidence not in ("geometry", "recording") or type(world) is not int or len(points) < 2:
        raise ValueError("Missing world, trace evidence or endpoints")
    state, path = reader.run(world, points[0], points[-1])
    samples = []
    for i, (a, b) in enumerate(zip(points, points[1:])):
        # A long chord can cut across several bends in a valid recorded walk.
        status = "sampling_gap" if math.dist(a, b) > 5 else reader.run(world, a, b, True)[0]
        samples.append({"from": i, "to": i+1, "state": status})
    blocked = []
    for a, b in trace.get("blocked", []):
        if xyz(b)[2] <= xyz(a)[2]:
            raise ValueError("Expected an explicitly identified uphill attempt")
        blocked.append({"from": a, "to": b, "state": reader.run(world, a, b, True)[0]})
    times = trace.get("seconds")
    if times is not None and (len(times) != len(points) or any(type(t) not in (int,float) or not math.isfinite(t) for t in times)
                              or any(a > b for a,b in zip(times,times[1:]))):
        raise ValueError("Expected one monotonic time for every position")
    return {"build": trace["build"], "world": world, "evidence": evidence, "packSha256": reader.digest,
            "packSourceBuild": getattr(reader, "source_build", None),
            "recordedSeconds": times[-1]-times[0] if times and evidence == "recording" else None,
            "state": state, "path": path, "samples": samples, "blockedAscents": blocked,
            "arrivalHeightError": abs(path[-1][2]-points[-1][2]) if path and path[-1][2] is not None else None}


def inspect(args, trace):
    pair = trace["blocked"][args.inspect_blocked] if args.inspect_blocked is not None else [
        trace["points"][i] for i in args.inspect]
    a, b = map(xyz, pair)
    if math.dist(a, b) > 64:
        raise ValueError("Inspect a local passage at most 64 yards long")
    identity = json.loads((args.geometry / "index.json").read_bytes())
    if (identity["build"], identity["product"]) != (trace["build"], "wowf"):
        raise ValueError("Geometry and trace have different identities")
    bounds = [math.floor(min(a[k], b[k]))-4 for k in (0, 1)] + [math.ceil(max(a[k], b[k]))+4 for k in (0, 1)]

    def native(*options):
        return json.loads(subprocess.check_output([str(args.terrain.resolve()), *map(str, options)]))

    native("surface-extract", "--geometry", args.geometry, "--map", trace["world"],
           "--bounds", ",".join(map(str, bounds)), "--subdivisions", 4, "--out", args.extract)
    graph = json.loads((args.extract / "Surface.json").read_bytes())

    def joins(point, direction):
        probe = native("surface-access", "--dir", args.extract, "--xy", f"{point[0]},{point[1]}",
                       "--direction", direction)
        return {tuple(link["node"]): link["points"] for surface in probe["surfaces"]
                if abs(surface["point"][2] - point[2]) <= 1
                for link in surface["connections"]}

    starts, ends = joins(a, "out"), joins(b, "in")
    nodes = {tuple(p): i for i, p in enumerate(graph["points"])}
    queue = deque(nodes[p] for p in starts if p in nodes)
    parent = dict.fromkeys(queue)
    goals = {nodes[p] for p in ends if p in nodes}
    path = []
    while queue:
        node = queue.popleft()
        if node in goals:
            chain = [graph["points"][node]]
            while parent[node] is not None:
                node = parent[node]
                chain.append(graph["points"][node])
            chain.reverse()
            path = starts[tuple(chain[0])][:-1] + chain + ends[tuple(chain[-1])][1:]
            break
        for other in graph["edges"][node]:
            if other not in parent:
                queue.append(other)
                parent[other] = node
    return {"from": a, "to": b, "bounds": bounds, "startJoins": len(starts), "endJoins": len(ends),
            "connectedInWindow": bool(path), "witness": path, "sourceTiles": graph["sources"]}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("trace", type=Path)
    parser.add_argument("--catalog", type=Path, help="Replay with an alternate verified APR Base catalogue")
    parser.add_argument("--library", type=Path, default=LIB, help="Verify and replay an installed LibAPRNavigation checkout")
    recording = parser.add_mutually_exclusive_group()
    recording.add_argument("--record", type=int, metavar="ID")
    recording.add_argument("--list-recordings", action="store_true")
    inspection = parser.add_mutually_exclusive_group()
    inspection.add_argument("--inspect", type=int, nargs=2, metavar=("A", "B"))
    inspection.add_argument("--inspect-blocked", type=int, metavar="INDEX")
    for option in ("terrain", "geometry", "extract"):
        parser.add_argument("--"+option, type=Path)
    args = parser.parse_args()
    if args.list_recordings or args.record is not None:
        rows = recordings(args.trace)
        if args.list_recordings:
            print(json.dumps({key: {"world": r["world"], "build": r["build"], "samples": len(r["points"])}
                              for key,r in rows.items()}))
            raise SystemExit(0)
        if args.record not in rows:
            parser.error("Recording ID absent from SavedVariables")
        trace = rows[args.record]
    else:
        trace = json.loads(args.trace.read_bytes())
    report = replay(Reader(trace["build"], args.catalog, args.library), trace)
    if args.inspect or args.inspect_blocked is not None:
        if not (args.terrain and args.geometry and args.extract):
            parser.error("--inspect needs --geometry, --terrain and --extract")
        report["inspection"] = inspect(args, trace)
    print(json.dumps(report, allow_nan=False))
