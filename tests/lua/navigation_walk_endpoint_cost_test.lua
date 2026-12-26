local fixture = dofile("tests/lua/navigation_fixture.lua")
fixture:Load({ config = { MapRequirements = { [2] = { quest = 77 } } } })
local unlocked = false
local nav = LibStub("LibAPRNavigation-1.0"):New({
    profile = "retail",
    environment = {
        getCharacter = function() return { mapID = 2 } end,
        getMapInfo = function() return { mapType = 2, parentMapID = 0 } end,
        isQuestCompleted = function(id) return id == 77 and unlocked end,
    },
})

local function point(x, z)
    return { instanceID = 1, uiMapID = 1, x = x, y = 0, z = z, region = "coast" }
end

local function boat(from, to, seconds)
    return { id = "boat", kind = "boat", from = from, to = to, seconds = seconds }
end

local function route(options, seconds)
    local search = nav:CreateSearch(options)
    for _ = 1, 500 do
        local state, result = search:Step(1)
        if state ~= "planning" then
            assert(state == "ready", state)
            assert(result.totalSeconds == seconds, "Expected " .. seconds .. " s, got " .. result.totalSeconds)
            return result.segments, search
        end
    end
    error("Unfinished walking search")
end

local function via(segments, stop, first, last)
    assert(#segments == 2 and segments[1].kind == "walk" and segments[2].kind == "walk")
    assert(segments[1].to == stop and segments[1].seconds == first)
    assert(segments[2].from == stop and segments[2].seconds == last)
end

local island = point(0)
island.region = "island"
local start, goal, dock = point(0), point(1000), point(990)

-- Only the last ten yards require the slow speed. The boat itself is unreachable.
for _, duration in ipairs({ 1001, 1000, 999 }) do
    local segments, search = route({
        start = start, goal = goal, edges = { boat(island, dock, duration) },
        walkSpeedAt = function(p) return p == goal and 1 or 10 end,
    }, 109)
    via(segments, dock, 99, 10)
    assert(search.ingestedEdges == (duration > 1000 and 0 or 1))
end

-- The useful point can also be the departure. Pair speeds need not be symmetric.
do
    local function speed(a, b)
        if a == start and b == dock then return 30 end
        if a == dock and b == goal then return 5 end
        return 1
    end
    local options = { start = start, goal = goal, edges = { boat(dock, island, 1001) }, walkSpeedFor = speed }
    local segments, search = route(options, 35)
    via(segments, dock, 33, 2)
    assert(search.ingestedEdges == 0)

    -- A flight model can supply its own pair-dependent ground speeds.
    options.walkSpeedFor = nil
    options.flight = { groundSpeedFor = speed, canFly = function() return false end }
    via(route(options, 35), dock, 33, 2)
end

-- The start and goal alone cannot establish uniform speed. Two fast stops
-- discovered separately make the middle 800 yards cheaper.
do
    local a, b = point(100), point(900)
    local reads = {}
    local segments, search = route({
        start = start, goal = goal, edges = { boat(island, a, 1200) },
        edgeGroups = { { boat(b, island, 1300) } },
        walkSpeedAt = function(p)
            assert(not reads[p], "Read the speed of a repeated point twice")
            reads[p] = true
            return (p == a or p == b) and 10 or 1
        end,
    }, 280)
    assert(search.ingestedEdges == 0 and #segments == 3)
    assert(segments[1].to == a and segments[2].to == b and segments[2].seconds == 80)
end

-- With both heights the 60 by 80 triangle costs 50 seconds. A missing
-- intermediate height removes the vertical component from both estimates.
do
    local low, high, stop = point(0, 0), point(60, 80), point(20)
    local slow = boat(island, stop, 51)
    local segments, search = route({ start = low, goal = high, walkSpeed = 2, edges = { slow } }, 30)
    via(segments, stop, 10, 20)
    assert(search.ingestedEdges == 0 and search.walkingExpansionsNarrowed == 1)

    local coincident = point(0)
    segments = route({ start = low, goal = high, walkSpeed = 2, edges = { boat(island, coincident, 51) } }, 30)
    via(segments, coincident, 0, 30)

    -- A later group can supply the second height even on a flat direct walk.
    local finish = point(100, 0)
    local exit = { id = "exit", kind = "portal", from = high, to = finish, seconds = 1 }
    segments, search = route({
        start = low, goal = finish, walkSpeed = 2, edges = { slow }, edgeGroups = { { exit } },
    }, 31)
    assert(search.ingestedEdges == 1 and #segments == 3 and segments[3].id == "exit")
    assert(segments[1].to == stop and segments[2].to == high)
end

-- Uniform 2D and 3D walks need no extra candidates. Endpoint speeds take
-- precedence over a pair callback, even when the transport is discarded.
do
    local segments, search = route({
        start = start, goal = goal, walkSpeed = 10, edges = { boat(dock, island, 101) },
    }, 100)
    assert(#segments == 1 and search.ingestedEdges == 0 and #search.nodes == 2 and search.walkChecks == 1)
    segments, search = route({
        start = point(0, 0), goal = point(60, 80), edges = { boat(point(30, 40), point(45, 60), 51) },
        walkSpeedAt = function() return 2 end,
        walkSpeedFor = function() error("Unexpected pair speed") end,
    }, 50)
    assert(#segments == 1 and search.ingestedEdges == 0 and #search.nodes == 2 and search.walkChecks == 1)
end

-- A fast approach cannot open a different floor, private region or locked map.
do
    local function approach(stop, seconds)
        return route({
            start = start, goal = goal, edges = { boat(island, stop, 1001) },
            walkSpeedAt = function(p) return p == goal and 1 or 10 end,
        }, seconds)
    end
    for key, value in pairs({ floor = 2, accessKey = "private", noAutoconnect = true, uiMapID = 2 }) do
        local stop = point(990)
        stop[key] = value
        assert(#approach(stop, 1000) == 1)
    end
    local locked = point(990)
    locked.uiMapID = 2
    unlocked = true
    via(approach(locked, 109), locked, 99, 10)
    unlocked = false
end

-- A player on a closed map can approach its shared observers. Walking via
-- one must not grant access to a departure denied from the original point.
do
    local player, observer, departure, target = point(0), point(10), point(20), point(100)
    player.uiMapID, observer.uiMapID, target.uiMapID = 2, 2, 2
    observer.phaseAgnostic, target.phaseAgnostic = true, true
    assert(nav:CanWalkJourney(player, observer) and nav:CanWalkJourney(observer, departure))
    assert(not nav:CanWalkJourney(player, departure))
    local exit = { id = "exit", kind = "portal", from = departure, to = target, seconds = 1 }
    local options = {
        start = player, goal = target, edges = { boat(island, observer, 101), exit },
        walkSpeedFor = function(a, b) return a == player and b == departure and 0.5 or 1 end,
    }
    local segments = route(options, 100)
    assert(#segments == 1 and segments[1].to == target)

    -- An explicit arrival is still usable even though the walk gets there first.
    options.edges[3] = { id = "arrival", kind = "spell", from = player, to = observer, seconds = 15, sourceFree = true }
    segments = route(options, 26)
    assert(#segments == 3 and segments[1].id == "arrival" and segments[3].id == "exit")
    options.edges[3] = nil

    unlocked = true
    segments = route(options, 21)
    assert(#segments == 3 and segments[1].to == observer and segments[3].id == "exit")
end
