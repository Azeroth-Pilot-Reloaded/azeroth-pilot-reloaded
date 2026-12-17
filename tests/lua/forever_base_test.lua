local Fixture = dofile("tests/lua/terrain_runtime_fixture.lua")
local Lib = Fixture.load()
local root = "APR-Core/libs/LibAPRNavigation-1.0/Terrain/"
dofile(root .. "ForeverBaseData.lua")
dofile(root .. "ForeverBaseDetail.lua")
dofile(root .. "WalkingBase.lua")
local Engine = Lib.ForeverNavigation
local number, near = Fixture.number, Fixture.near
local world, cells, unit = 900, 8, Fixture.cellSize
local function column(value)
    if value < 32 then return number(value, 1) end
    return number(32 + value % 32, 1) .. column(math.floor(value / 32))
end
local function make()
    local data = Fixture.map()
    data.format, data.ready = "base", true
    APRForeverNavigationData = { [world] = data }
    APRForeverNavigationRecordedFloorHints = nil
    Lib.datasets.forever = {}
    return data
end
local function route(x, y, z, tx, ty, tz, options)
    return Engine.Route(world, Fixture.point(x, y, z), Fixture.point(tx, ty, tz), options)
end

-- A bridge is its own surface. Its only exit is a directed drop.
local data = make()
local low, high, bridgeEnd = 9, 64, 65
data.floor[1] = column(2) .. column(low) .. column(cells - 1)
    .. "BBBB" .. column(40) .. column(0) .. "ABAC" .. column(0)
data.arc = { column(1) .. column(bridgeEnd) .. column(2 * (bridgeEnd - low) - 1) .. column(200) }
local highRoute = route(1, 1, 20, 2, 1, 20)
assert(highRoute.state == "ready" and highRoute.startSurface.node == high and highRoute.goalSurface.node == bridgeEnd)
assert(Engine.Sight(world, Fixture.point(1, 1, 0), Fixture.point(1, 1, 20)) == false)
local drop = route(2, 1, 20, 1, 1, 0)
assert(drop.state == "ready" and drop.path[#drop.path].mode == "drop")
near(drop.cost, 50)
assert(route(1, 1, 0, 2, 1, 20).state == "no_path")
local height, witness = Engine.Height(world, Fixture.point(1, 1, 20))
assert(height == 20 and Engine.Height(world, Fixture.point(2, 1), witness) == 20)
assert(Engine.Height(world, Fixture.point(3, 1), witness) == nil)

-- A cold indoor start can share XY with a disconnected exterior surface.
local storeys = data.floor[1]
data = make()
data.floor[1] = storeys
data.class[1] = string.rep("A", cells * cells) .. "EE"
local upper = Fixture.point(2, 1, 20)
data.spawn = { table.concat({ upper.x, upper.y, upper.z }, " ") }
local inside = Fixture.point(1, 1)
inside.indoors = true
assert(Engine.Route(world, inside, upper).state == "ready")
assert(Engine.Height(world, inside) == 20)
assert(Engine.Route(world, inside, Fixture.point(2, 1, 0)).state == "no_path")
local outside = Fixture.point(1, 1)
outside.indoors = false
assert(Engine.Height(world, outside) == 0)
assert(Engine.Route(world, outside, upper).state == "no_path",
    "An outdoor start cannot use the indoor storey to reach an otherwise disconnected objective")
local terrace = Fixture.point(2, 1)
assert(Engine.Route(world, inside, terrace).goalSurface.z == 20)
terrace.indoors = false
assert(Engine.Route(world, inside, terrace).state == "no_path",
    "An indoor spawn at the same XY cannot override an explicit exterior objective")
assert(Engine.Sight(world, Fixture.point(1, 1, 20), terrace) == false)
inside.z = 0
assert(Engine.Height(world, inside) == 0 and Engine.Route(world, inside, upper).state == "no_path")

-- Several plausible indoor storeys stay unresolved until there is evidence.
data = make()
data.floor[1] = storeys
data.class[1] = string.rep("E", cells * cells + 2)
inside.z = nil
assert(Engine.Route(world, inside, upper).startSurface.z == 20)
assert(Engine.Height(world, inside) == nil)
assert(Engine.Height(world, inside, Fixture.point(1, 1)) == nil, "Previous XY alone carries no altitude evidence")
assert(Engine.Height(world, inside, Fixture.point(1, 1, 0)) == 0)
assert(Engine.Height(world, inside, 10) == nil, "An equidistant hint cannot identify the occupied floor")
assert(Engine.Route(world, outside, upper).state == "ready",
    "Unreliable indoor tags cannot block both layers of an outdoor passage")

-- City cells can have no indoor classification at all.
data = make()
data.floor[1] = storeys
data.class[1] = string.rep("F", cells * cells + 2)
assert(Engine.Route(world, inside, upper).state == "ready")
assert(Engine.Sight(world, inside, terrace) == true)

-- A roof can be the additional layer rather than the primary grid surface.
data = make()
data.floor[1] = storeys
data.class[1] = string.rep("E", cells * cells) .. "FF"
assert(Engine.Route(world, outside, upper).state == "ready")
assert(Engine.Height(world, outside) == 20 and Engine.Height(world, inside) == 0)
assert(Engine.Sight(world, outside, terrace) == true)
assert(Engine.Height(world, outside, Fixture.point(1, 1, 0)) == nil,
    "An incompatible previous floor cannot teleport through a ceiling")
assert(Engine.Route(world, inside, upper).state == "no_path")

-- A recorded floor hint resolves an unobserved height without connecting floors.
data = make()
data.floor[1] = column(1) .. column(low) .. "BB" .. column(40) .. "AA" .. column(0)
local function binary(value)
    if value < 128 then return string.char(value) end
    return string.char(128 + value % 128) .. binary(math.floor(value / 128))
end
local onBridge = Fixture.point(1, 1)
local hintUnit = (1600 / 3) / 128
local row, col = math.floor(4096 - onBridge.x / hintUnit), math.floor(4096 - onBridge.y / hintUnit)
local key = math.floor(col / 128) .. "_" .. math.floor(row / 128)
local tile = binary(((row % 128) * 128 + col % 128) * 4 + 3) .. binary(160)
APRForeverNavigationRecordedFloorHints = { [world] = { [key] = { "YQ==" } } }
Enum = { CompressionMethod = { Zlib = 1 } }
local hintDeadlineChecks, hintInflations = 0, 0
C_EncodingUtil = {
    DecodeBase64 = function(value) if value == "YQ==" then return "a" end end,
    DecompressString = function(value)
        assert(value == "a" and hintDeadlineChecks == 1)
        hintInflations = hintInflations + 1
        return tile
    end,
}
Engine.Height(world, onBridge)
assert(hintInflations == 0)
local function hintWork(checkDeadline)
    if checkDeadline then hintDeadlineChecks = hintDeadlineChecks + 1 end
end
assert(Engine.Height(world, onBridge, nil, hintWork) == 20)
assert(Engine.Height(world, onBridge, nil, hintWork) == 20 and hintInflations == 1)
assert(Engine.Height(world, Fixture.point(1, 1, 0)) == 0)

data = make()
data.floor[1] = storeys
data.class[1] = string.rep("E", cells * cells) .. "FF"
APRForeverNavigationRecordedFloorHints = { [world] = { [key] = tile } }
assert(Engine.Height(world, onBridge, nil, hintWork) == 20)
assert(Engine.Height(world, inside) == 0, "A nearby roof hint cannot override an indoor observation")
assert(Engine.Route(world, inside, upper).state == "no_path")
assert(Engine.Height(world, outside) == 20)

-- Only callers that delegate rides to this engine can use an explicit lift.
data = make()
data.floor[1] = column(1) .. column(low) .. "BB" .. column(40) .. "AA" .. column(0)
Lib.datasets.forever.passages = { chokepoints = { [world] = {
    { wx = onBridge.x, wy = onBridge.y, z = 0, kind = "lift", liftEnd = "bottom", ride = 10, pair = 2 },
    { wx = onBridge.x, wy = onBridge.y, z = 20, kind = "lift", liftEnd = "top", ride = 10, pair = 1 },
} } }
local lift = route(1, 1, 0, 1, 1, 20)
assert(lift.state == "ready" and lift.path[#lift.path].liftSeconds == 10 and lift.path[#lift.path].mode == "lift")
near(lift.cost, 70)
assert(route(1, 1, 0, 1, 1, 20, { allowLifts = false }).state == "no_path")

-- Shoreline geometry retains swim transitions and applies the terrain price
-- once to each destination cell, even when the displayed line can be pulled.
data = make()
local grid, class = {}, {}
for cell = 0, cells * cells - 1 do
    local x, y = math.floor(cell / cells), cell % cells
    grid[cell + 1] = y == 1 and (x == 1 and "g" or "Q") or "A"
    class[cell + 1] = x == 2 and "B" or "A"
end
data.grid[1], data.height[1], data.class[1] = table.concat(grid), string.rep("X", cells), table.concat(class)
local swim = route(0, 1, 0, 3, 1, 0)
assert(swim.state == "ready" and #swim.path >= 3)
assert(swim.path[2].mode == "swim" and swim.path[#swim.path].mode == "walk")
near(swim.cost, 3.8 * unit)
near(swim.wet, unit)
local waterWalk = route(0, 1, 0, 3, 1, 0, { waterWalking = true })
near(waterWalk.wet, 0)
near(waterWalk.cost, 2.8 * unit)
for _, point in ipairs(waterWalk.path) do assert(point.mode == "walk") end
data.zone = { string.rep("AB", 256) }
local dangerous = route(0, 1, 0, 3, 1, 0, { danger = { [1] = 3 } })
near(dangerous.cost, 3 * swim.cost)

-- Danger uses the zone of each step, the character level and the journey ends.
data = make()
local chunks = {}
for x = 0, 15 do
    local zone = ({ [0] = 1, [1] = 2, [2] = 3 })[math.floor(x / 2)] or 4
    chunks[#chunks + 1] = string.rep(number(zone, 2), 16)
end
data.zone = { table.concat(chunks) }
Lib.datasets.forever.geography = { walkingZones = {
    { minimumLevel = 60 }, { minimumLevel = 10 }, { minimumLevel = 16 }, { minimumLevel = 60 },
} }
near(route(0, 1, 0, 3, 1, 0, { level = 6 }).cost, 7 * unit)
near(route(0, 1, 0, 3, 1, 0, { level = 5 }).cost, 24 * unit)
near(route(0, 1, 0, 3, 1, 0, { level = 13 }).cost, 3 * unit)
near(route(0, 1, 0, 2, 1, 0, { level = 6, walkingGoal = Fixture.point(3, 1, 0) }).cost, 6 * unit)
near(route(0, 1, 0, 3, 1, 0, { level = 6, dangerOverrides = { [3] = 1 } }).cost, 5 * unit)

data = make()
local crossing = Fixture.point(2, 1, 0)
Lib.datasets.forever.passages = { chokepoints = { [world] = {
    { wx = crossing.x, wy = crossing.y, z = 0, kind = "bridge", name = "Walkable crossing" },
    { wx = crossing.x, wy = crossing.y, z = 25, kind = "bridge", name = "Upper crossing" },
} } }
local marked = route(0, 1, 0, 5, 1, 0, { passages = true })
local marks = 0
for _, point in ipairs(marked.path) do
    for _, mark in ipairs(point.passages or {}) do
        marks = marks + 1
        assert(mark.name == "Walkable crossing" and mark.x == crossing.x and mark.z == 0)
    end
end
assert(marks == 1, "A crossing is displayed once and only on its verified floor")

data = make()
local zones = string.rep(number(1, 2), 64) .. string.rep(number(2, 2), 64) .. string.rep(number(3, 2), 128)
data.zone = { zones }
local function mouth(x, zone)
    local p = Fixture.point(x, 1, 0)
    return { wx = p.x, wy = p.y, c = world, map = zone, r = 10 }
end
Lib.datasets.forever.geography = {
    walkingZones = { { c = world }, { c = world }, { c = world } },
    previewOpenBorders = {},
}
Lib.datasets.forever.passages = {
    previewApproaches = {},
    previewCrossings = {
        { id = "gate", a = mouth(1, 1), b = mouth(2, 2) },
        { id = "drop", a = mouth(3, 2), b = mouth(4, 3), oneWay = true },
    },
}
local planned, readGrid = nil, Engine.Data.Grid
Engine.Data.Grid = function(...)
    assert(planned ~= nil, "Every declared passage arrives before the first local grid read")
    return readGrid(...)
end
local verified = route(0, 1, 0, 6, 1, 0, { passages = true, previewPassages = function(points) planned = points end })
Engine.Data.Grid = readGrid
assert(verified.state == "ready" and #planned == 4
    and planned[1].id == "gate:a" and planned[2].id == "gate:b"
    and planned[3].id == "drop:a" and planned[4].id == "drop:b")
local visited = {}
for _, point in ipairs(verified.path) do
    for _, mark in ipairs(point.passages or {}) do visited[#visited + 1] = mark.id end
end
for i, point in ipairs(planned) do assert(visited[i] == point.id, "Refinement preserves an ordered, confirmed passage") end
route(6, 1, 0, 0, 1, 0, { previewPassages = function() error("A one-way crossing cannot produce reverse pins") end })

-- The added region advertises an entrance, but its data must wait for combat
-- to end. Its single outgoing crossing gives no proof of a return route.
data = make()
data.nx = 2
local function portal(cell, outgoing)
    local node = number(cell, 3) .. "AAB" .. number(outgoing and 1 or 0, 1)
    local edge = number(7, 1) .. "AA" .. string.rep(number(67, 3), 3) .. number(67, 2)
    return "AB" .. node .. (outgoing and edge or "")
end
data.graph = { portal(57, true), portal(1, false) }
data.height[2] = data.height[1]
local grid = data.grid[1]
local fields = "packed.grid:"
local row = string.char(1, 0, 0, 2, 2, 0, 0, 4) .. "YQ==" .. string.char(0, 0, 4) .. "Yg=="
data.packed, data.regions = { grid = { [2] = 6 } }, { [6] = fields .. row }
data.blocks = "base64-zlib"
local inflations = 0
C_EncodingUtil = {
    DecodeBase64 = function(value) return ({ ["YQ=="] = "a", ["Yg=="] = "b" })[value] end,
    DecompressString = function(value)
        inflations = inflations + 1
        return ({ a = grid:sub(1, 3), b = grid:sub(4) })[value]
    end,
}
Enum = { CompressionMethod = { Zlib = 1 } }
local combat = true
InCombatLockdown = function() return combat end
assert(route(0, 1, 0, 14, 1, 0).state == "unavailable")
assert(inflations == 0, "Region payloads remain compressed when a cold read is unavailable")
combat = false
local cross = route(0, 1, 0, 14, 1, 0)
assert(cross.state == "ready")
near(cross.yards, 14 * unit)
assert(inflations == 2, "Both blocks of the requested page decode in order")
assert(route(14, 1, 0, 0, 1, 0).state == "no_path")
assert(Engine.Sight(world, Fixture.point(7, 1, 0), Fixture.point(8, 1, 0)) == true)
assert(Engine.Sight(world, Fixture.point(8, 1, 0), Fixture.point(7, 1, 0)) == false)
assert(Engine.Sight(world, Fixture.point(7, 1, 0), Fixture.point(8, 2, 0)) == false)

-- A nearby crossing can prove a departure without walking every cell on
-- either side. An expensive candidate still gets a complete graph search.
do
    local from, goal = Fixture.point(4, 1, 0), Fixture.point(11, 1, 0)
    local fullWork, quickWork, prefix = 0, 0, nil
    local full = Engine.Route(world, from, goal, nil, function() fullWork = fullWork + 1 end)
    local fast = Engine.Route(world, from, goal, {
        quick = true,
        preview = function(fragment)
            assert(not prefix and fragment.state == "partial")
            prefix = fragment.path
        end,
    }, function() quickWork = quickWork + 1 end)
    assert(fast.state == "ready" and fast.startSurface.x == from.x and fast.goalSurface.x == goal.x)
    near(fast.cost, 6 * unit + 67)
    near(fast.cost, full.cost)
    assert(quickWork < fullWork, "A nearby crossing avoids exhausting both endpoint grids")
    assert(prefix and prefix[1].x == from.x and prefix[#prefix].x == Fixture.point(8, 1, 0).x
        and prefix[#prefix].discrete and fast.path[#prefix].node == prefix[#prefix].node
        and fast.path[#prefix] ~= prefix[#prefix])
    assert(Engine.Route(world, goal, from, { quick = true }).state == "no_path",
        "The quick search cannot walk a directed crossing backwards")

    data.zone = { string.rep("AB", 256), string.rep("AC", 256) }
    local detour = Engine.Route(world, from, goal, { quick = true, danger = { [2] = 3 } })
    assert(detour.state == "ready", "Rejecting an expensive shortcut still allows the only complete route")
    near(detour.cost, 12 * unit + 3 * 67)
end

-- Dropping a paused worker leaves the shared region and grid cache coherent.
data = make()
local suspended = coroutine.create(function()
    return Engine.Route(world, Fixture.point(1, 1, 0), Fixture.point(6, 1, 0), {}, coroutine.yield)
end)
assert(coroutine.resume(suspended))
assert(coroutine.status(suspended) == "suspended")
assert(route(1, 1, 0, 6, 1, 0).state == "ready")

-- A fine edge verifies the actual sheet rather than using XY intersection.
data = make()
local nativeUnit, nativeRow, nativeColumn = 25 / 24, 16380, 16380
local function surface(r, c, layer, z, links)
    local address = ((r % 32) * 32 + c % 32) * 32 + layer
    assert(z * 64 < 256)
    return string.char(address % 256, math.floor(address / 256), z * 64, 0, 0,
        0, 0, links[1], links[2], links[3], links[4])
end
local nativeKey = math.floor(nativeRow / 32) * 1024 + math.floor(nativeColumn / 32)
data.astraSurfaces = { [nativeKey] =
    surface(nativeRow - 1, nativeColumn, 0, 0, { 0, 1, 0, 0 }) ..
    surface(nativeRow, nativeColumn, 0, 0, { 0, 0, 0, 1 }) ..
    surface(nativeRow, nativeColumn, 1, 3, { 0, 0, 0, 0 })
}
C_EncodingUtil.DecodeBase64 = function(value) return value end
C_EncodingUtil.DecompressString = function(value) return value end
local a = { x = (16384 - nativeRow) * nativeUnit, y = (16384 - nativeColumn) * nativeUnit, z = 0 }
local b = { x = a.x + nativeUnit, y = a.y, z = 0 }
assert(Engine.Sight(world, a, b) == nil)
assert(Engine.Sight(world, a, b, nil, function() end) == true)
a.z = 3
assert(Engine.Sight(world, a, b) == false)
