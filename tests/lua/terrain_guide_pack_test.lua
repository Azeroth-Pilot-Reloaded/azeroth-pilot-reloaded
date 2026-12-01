local F = dofile("tests/lua/terrain_runtime_fixture.lua")
strmatch = string.match
local root = "APR-Core/libs/LibAPRNavigation-1.0/"
dofile(root .. "../HereBeDragons/LibStub/LibStub.lua")
dofile(root .. "Core.lua")
local lib = LibStub("LibAPRNavigation-1.0")
for _, file in ipairs({"Namespace.lua", "Costs.lua", "PathGrid.lua", "Path.lua"}) do
    dofile(root .. "Terrain/" .. file)
end
local grid = lib._TerrainNamespace.PathGrid
dofile(root .. "Terrain.lua")
C_EncodingUtil = { DecompressString = function(s) return s end }
Enum = { CompressionMethod = { Zlib = 1 } }

-- Two extra storeys at cells 3 and 5, with a directed override from node 64.
-- These independently specified columns exercise both supported height widths.
for _, width in ipairs({2, 3}) do
    local bytes = string.char(2,0,0,0, 2,0,0,0, 1,0,0,0,
        3,2, 0,0, 0,0, 1,1, 1,2, 7,2, width == 2 and 8 or 0,0,
        width == 2 and 0 or 2,0, 15,33, 64,0,0, 3,1)
    local map = F.map()
    map.heightDigits, map.blocks = width, "zlib"
    map.packed = {floor = {{[0]=true, bytes:sub(1,14), bytes:sub(15)}}}
    -- One graph entrance at cell 3 with distinct directed costs for each profile.
    local graph = "AB" .. string.char(0,0,3, 0,0,1,1, 4,0,0, 0,0,7, 0,0,2, 0,0,63, 0,12)
    map.packed.graph = {{[0]=true, graph}}
    lib:RegisterTerrainData("forever", 899, map, width)
    local st = grid.State(899)
    local tile = grid.grid(st, 0)
    assert(tile.layers[3][1] == 64 and tile.z[64] == 7 and tile.steps[64] == 15)
    assert(tile.layers[5][1] == 65 and tile.z[65] == 9 and tile.steps[65] == 33)
    assert(tile.links[64*8+3][1] == 1)
    local page = grid.graphPage(st, 0)
    assert(#page.nodes == 1 and page.nodes[1].cell == 3)
    for faction, expected in pairs({Alliance=7, Horde=9, neutral=6}) do
        local target, node, cost = grid.edge(st, 0, page.bytes, page.nodes[1].first, faction)
        assert(target == 0 and node == 1 and cost == expected)
    end
end

-- Two retained pages separated by an omitted page. The first reached portal
-- still has its original eastbound edge, including the missing destination.
local partial = F.map()
partial.nx, partial.partialTerrain, partial.blocks = 3, true, "zlib"
partial.height[3] = partial.height[1]
local square = partial.grid[1]
partial.grid = {}
partial.packed = { grid = { [1] = {square}, [3] = {square} } }
local function portal(cell, direction)
    return "AB" .. F.number(cell, 3) .. "AABB"
        .. F.number(direction, 1) .. "AA" .. string.rep(F.number(67, 3), 3) .. F.number(67, 2)
end
partial.graph = { [1] = portal(57, 7), [3] = portal(1, 1) }
local provider = F.provider(lib, partial, 1)
local a, b = F.point(5, 1, 0), F.point(19, 1, 0)
local function walk(p, from, to)
    local job = p:CreatePathJob(from, to, { walkSpeed = 7 })
    local state, result = F.finish(job, 31)
    assert(not job.error, job.error)
    return state, result
end
assert(walk(provider, a, b) == "unavailable")
assert(walk(provider, a, F.point(12, 1, 0)) == "unavailable")

-- An isolated destination with no portals is still positively unreachable.
partial.graph[3] = "AA"
provider = F.provider(lib, partial, 2)
assert(walk(provider, a, b) == "no_path")

-- Replacing the cropped map by a full declaration of the same revision
-- restores its missing central tile even when addons load in the other order.
local full = F.map()
full.nx = 3
for key = 2, 3 do
    full.grid[key], full.height[key], full.graph[key] = full.grid[1], full.height[1], "AA"
end
provider = F.provider(lib, full, 2)
assert(walk(provider, F.point(11, 1, 0), F.point(12, 1, 0)) == "ready")
provider = F.provider(lib, partial, 2)
assert(walk(provider, F.point(11, 1, 0), F.point(12, 1, 0)) == "ready")
