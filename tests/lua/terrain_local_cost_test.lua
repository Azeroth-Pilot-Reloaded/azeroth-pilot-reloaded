-- Local search must account for edges cheaper than their centre-to-centre span.
local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local lib = F.load()
local world, unit = 900, F.cellSize

-- A fast water lane is two rows away. Even the first step towards it looks
-- more expensive than the straight path if the estimate assumes dry land.
do
    function GetBuildInfo() return "99.0.0", "1", nil, 990000 end
    assert(lib:MatchesGeneratedTerrain("retail", "99.0.0.1"))
    local data = F.map()
    data.format, data.swim = 3, 0.25
    data.grid[1] = string.rep("QQgQQQQQ", 8)
    lib:RegisterTerrainData("retail", world, data)
    local provider = assert(setmetatable({ profile = "retail", env = {} }, lib.Instance):GetWalkingProvider())
    local function route(waterWalking)
        local job = provider:CreatePathJob(F.point(0, 0, 0), F.point(6, 0, 0),
            { walkSpeed = 7, waterWalking = waterWalking })
        local status, result = F.finish(job, 1)
        assert(status == "ready" and result.path.baseGrid)
        return result.path
    end
    local wet = route(false)
    local swam = false
    for _, point in ipairs(wet) do
        if point.y == F.point(0, 2).y then swam = true end
    end
    assert(swam, "The seven water cells plus three land cells cost less than six land cells")
    for _, point in ipairs(route(true)) do
        F.near(point.y, F.point(0, 0).y)
    end
end

local root = "APR-Core/libs/LibAPRNavigation-1.0/Terrain/"
dofile(root .. "ForeverBaseData.lua")
dofile(root .. "WalkingBase.lua")
local engine = lib.ForeverNavigation
local function column(value)
    if value < 32 then return F.number(value, 1) end
    return F.number(32 + value % 32, 1) .. column(math.floor(value / 32))
end

local function map(edges)
    local data = F.map()
    data.format, data.ready = "base", true
    if edges then
        local from, to, yards, previous = {}, {}, {}, 0
        for i, edge in ipairs(edges) do
            local delta = edge[2] - edge[1]
            from[i], previous = column(edge[1] - previous), edge[1]
            to[i] = column(delta < 0 and -2 * delta - 1 or 2 * delta)
            yards[i] = column(edge[3] * 4)
        end
        data.arc = { column(#edges) .. table.concat(from) .. table.concat(to) .. table.concat(yards) }
        data.grid[1] = string.rep("T", 64) -- Disable ordinary grid links.
    end
    APRForeverNavigationData = { [world] = data }
    lib.datasets.forever = {}
    return data
end

-- An independent shortest-path oracle on a tiny directed graph. Scores are in
-- yards and rates are specified explicitly for each synthetic objective.
local function reference(edges, rates, upperAllowed)
    local costs = { [0] = 0 }
    for _ = 1, #edges do
        for _, edge in ipairs(edges) do
            local a, b = edge[1], edge[2]
            if costs[a] then
                costs[b] = math.min(costs[b] or math.huge, costs[a] + edge[3] * (rates[b] or 1))
            end
        end
    end
    return math.min(costs[17], upperAllowed and costs[64] or math.huge)
end

local start, goal = F.point(0, 0, 0), F.point(2, 1, 0)
local function check(edges, options, rates, expected, target)
    local result = engine.Route(world, start, target or goal, options)
    assert(result.state == "ready")
    F.near(result.cost, expected)
    F.near(result.cost, reference(edges, rates, target and not target.z))
    return result
end

-- The expensive route costs 45 + 45 + 55. The winning last edge costs 28
-- while a full cell is over 66 yards. A fixed octile estimate returns too soon.
local edges = { {0, 8, 53}, {0, 9, 45}, {8, 16, 53}, {9, 18, 45}, {16, 17, 28}, {18, 17, 55} }
local data = map(edges)
assert(check(edges, {}, {}, 134).path[2].node == 8)
assert(engine.Route(world, goal, start).state == "no_path", "An estimate cannot create a reverse edge")

-- Reuse the same tile under different travel profiles.
data = map(edges)
data.grid[1] = string.rep("T", 8) .. "j" .. string.rep("T", 55)
data.class[1] = string.rep("A", 8) .. "B" .. string.rep("A", 55)
check(edges, {style = "fastest"}, {[8] = 2}, 145)
check(edges, {style = "roads"}, {[8] = 1}, 134)
check(edges, {waterWalking = true}, {[8] = 0.8}, 123.4)

-- A second goal on the upper floor has a different node ID but the same XY.
-- The lower floor remains reachable when the destination specifies its height.
edges[5][2] = 64
data = map(edges)
data.floor[1] = column(1) .. column(17) .. "BB" .. column(40) .. "AA" .. column(0)
local upper = check(edges, {}, {}, 134, F.point(2, 1))
assert(upper.goalSurface.node == 64 and upper.goalSurface.z == 20)
assert(check(edges, {}, {}, 145).goalSurface.node == 17)

-- A road can exist solely in the additional layers, with a faction flag.
-- Ignoring it would incorrectly favour the direct edge to the lower goal.
local storey = data.floor[1]
edges = { {0, 8, 50}, {0, 17, 85}, {8, 64, 50} }
data = map(edges)
data.floor[1] = storey
data.class[1] = string.rep("A", 64) .. "J"
local road = check(edges, {style = "roads"}, {[64] = 0.5}, 75, F.point(2, 1))
assert(road.goalSurface.node == 64)
local hostile = check(edges, {style = "roads", profile = "Horde"}, {[64] = 10}, 85, F.point(2, 1))
assert(hostile.goalSurface.node == 17)

-- Free long arcs are valid, including those spanning several cell boundaries.
map({ {0, 1, 20}, {0, 17, 50}, {1, 17, 0} })
local cheap = engine.Route(world, start, goal)
assert(cheap.state == "ready" and cheap.cost == 20 and cheap.path[2].node == 1)

-- Lifts have a fixed cost regardless of their horizontal displacement.
map()
local bottom, top = F.point(0, 2, 0), F.point(4, 0, 0)
lib.datasets.forever.passages = { chokepoints = { [world] = {
    {kind = "lift", liftEnd = "bottom", wx = bottom.x, wy = bottom.y, z = 0, ride = 2, pair = 2},
    {kind = "lift", liftEnd = "top", wx = top.x, wy = top.y, z = 0, pair = 1},
} } }
local lift = engine.Route(world, start, top)
assert(lift.state == "ready" and lift.path[#lift.path].liftSeconds == 2)
F.near(lift.cost, 2 * unit + 14)
F.near(engine.Route(world, start, top, {allowLifts = false}).cost, 4 * unit)

-- A remote free arc must not collapse the estimate for an unrelated corridor.
-- Count expanded cells on a fresh tile, independently of timing or smoothing.
local size, span = 64, 50
data = map({ {3900, 3901, 0} })
data.cells = size
data.grid[1], data.height[1] = string.rep("Q", size * size), string.rep("X", size * size)
data.class = {} -- Omitted class pages represent ordinary land.
local moves, expanded = engine.Data.BaseMoves, 0
engine.Data.BaseMoves = function(...)
    expanded = expanded + 1
    return moves(...)
end
local cellSize = (1600 / 3) / size
local function centre(x)
    return { instanceID = world, x = (x + 0.5) * cellSize, y = 0.5 * cellSize, z = 0 }
end
local fast = engine.Route(world, centre(0), centre(span), {style = "roads"})
engine.Data.BaseMoves = moves
assert(fast.state == "ready" and fast.path[2].x > fast.path[1].x)
F.near(fast.cost, span * cellSize)
assert(expanded > 0 and expanded < 2 * span, "A nearby direction must not require flooding a 64x64 tile")

-- A line of cheap crossings several rows away is separate from the road.
-- Reaching each crossing requires a full off-road step. Combining the two
-- discounts across the whole map would expand most of the intervening strip.
local crossings = {}
for x = 6, 57, 4 do
    for y = 6, 59, 4 do
        local from = x * size + y
        crossings[#crossings + 1] = { from, from + size, 5 }
        crossings[#crossings + 1] = { from, from + 1, 4.5 }
    end
end
data = map(crossings)
data.cells = size
data.grid[1], data.height[1] = string.rep("Q", size * size), string.rep("X", size * size)
data.class[1] = string.rep("AAB" .. string.rep("A", size - 3), size)
expanded = 0
engine.Data.BaseMoves = function(...)
    expanded = expanded + 1
    return moves(...)
end
local preferred = engine.Route(world, centre(0), centre(span), {style = "balanced"})
engine.Data.BaseMoves = moves
-- Two diagonal steps onto the road and two back. One enters a road cell.
F.near(preferred.cost, cellSize * ((span - 4) * .8 + 3.8 * math.sqrt(2)))
assert(expanded > 0 and expanded < 4 * span, "A dense but separate set of arcs must not erase the road bound")
F.near(engine.Route(world, centre(0), centre(span), {style = "roads"}).cost,
    cellSize * ((span - 4) * .5 + 3.5 * math.sqrt(2)))

-- A cheap incoming arc or a road at the departure removes the allowance.
-- The winning second leg is last in the stream. An overestimate would let
-- the direct edge win before the intermediate vertex leaves the queue.
local chain = { {0, 8, 1}, {0, 17, 47}, {8, 17, 40} }
data = map(chain)
data.class[1] = "B" .. string.rep("A", 63)
check(chain, {style = "balanced"}, {[0] = .8}, 41)
data = map(chain)
data.class[1] = string.rep("A", 8) .. "B" .. string.rep("A", 55)
check(chain, {style = "balanced"}, {[8] = .8}, 40.8)

-- Even a single hub can exceed a time slice. Suspend during its outgoing
-- scan, then improve candidates that are already waiting in the heap.
local hub = {}
for i = 1, 63 do hub[#hub + 1] = {0, i, 100 + i} end
hub[#hub + 1] = {0, 17, 24}
hub[#hub + 1] = {0, 9, 6}
hub[#hub + 1] = {9, 17, 7}
map(hub)
assert(engine.Data.Grid(engine.Data.State(world), 0, function() end))
local search = coroutine.create(function()
    return engine.Route(world, start, goal, {}, function(deadline)
        if deadline then coroutine.yield("planning") end
    end)
end)
local ok, state = coroutine.resume(search)
assert(ok and state == "planning", "High-degree vertices must check the frame deadline during expansion")
while coroutine.status(search) ~= "dead" do
    ok, state = coroutine.resume(search)
    assert(ok, state)
end
assert(state.state == "ready" and state.cost == 13 and state.path[2].node == 9)
