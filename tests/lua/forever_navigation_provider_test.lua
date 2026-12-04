local fixture = dofile("tests/lua/terrain_runtime_fixture.lua")
local root = "APR-Core/libs/LibAPRNavigation-1.0/"
strmatch = string.match
dofile("APR-Core/libs/HereBeDragons/LibStub/LibStub.lua")
dofile(root .. "Core.lua")
dofile(root .. "Search.lua")
dofile("tests/lua/manifest_fixture.lua")(root .. "Terrain/Runtime.xml")
local lib = LibStub("LibAPRNavigation-1.0")
local runtime = lib._TerrainNamespace
dofile(root .. "Terrain/ForeverBaseData.lua")
local engine, inputs = lib.ForeverNavigation, {}
dofile(root .. "Terrain/ForeverProvider.lua")
dofile(root .. "Terrain.lua")

local build = "71139"
function GetBuildInfo() return "1.60.1", build, nil, 16001 end
function GetTime() return 0 end
C_AddOns = { LoadAddOn = function() error("Embedded terrain must not load a separate addon") end }
APRForeverNavigationData = { [0] = { format = "base", ready = true } }

local function point(world, x)
    return { instanceID = world, uiMapID = 10, x = x, y = 0, z = 0, region = "test" }
end

function engine.Route(world, from, to, options, work)
    local data = engine.GetData(world, work)
    if not data or not data.ready then return { state = "unavailable" } end
    assert(options.allowLifts == false, "Walking jobs must leave transport to the transport planner")
    inputs[#inputs + 1] = options
    if to.x < 0 or from.x == to.x and from.z ~= to.z then return { state = "no_path" } end
    if to.x == 17 then
        return { state = "ready", path = { from, { x = 17, y = 0, z = 20, mode = "lift" } } }
    end
    local bend = { x = 7, y = 0, z = 0, mode = "walk" }
    local path = { from, bend, { x = to.x, y = 0, z = 0, mode = "swim" } }
    if options.preview then
        options.preview({ state = "partial", path = { from, bend } })
        for _ = 1, 150 do work() end
    end
    return { state = "ready", path = path, yards = 16, wet = 9, swimFactor = 2, cost = 37.5 }
end

function engine.Height(world, at, previous, work)
    if not engine.GetData(world, work) then return end
    return previous and previous.z or at.z
end

function engine.Sight(world, from, to, options, work)
    if not engine.GetData(world, work) then return end
    return to.x >= from.x, "walk"
end

local owner = setmetatable({ profile = "forever", env = {
    getCharacter = function() return { faction = "Alliance" } end,
} }, lib.Instance)
local provider = assert(owner:GetWalkingProvider())
local a, goal = point(0, 0), point(0, 16)
local outside, outsideGoal = point(900, 0), point(900, 16)
assert(provider:HasMap(0) and not provider:HasMap(900))
assert(lib:GetForeverNavigationStatus(0).provider == "forever_base")
assert(lib:GetForeverNavigationStatus(900).provider == "uncovered")
lib:RegisterTerrainData("forever", 0, fixture.map(), 2)
lib:RegisterTerrainData("forever", 2991, fixture.map(), 2)
lib:RegisterTerrainData("forever", 900, fixture.map(), 2)
assert(runtime.Data(0) == nil and runtime.Data(2991) == nil and runtime.Data(900) == nil,
    "Forever rejects old terrain registration for covered and uncovered worlds")
assert(not lib:MatchesGeneratedTerrain("forever", "1.60.1.71139"))
assert(provider:UsesBase(0) and provider:UsesBase(1) and provider:UsesBase(2991) and not provider:UsesBase(900))
assert(not owner:HasDeferredTerrainImports(0) and provider:RequiresWalkingProof(a, goal))
assert(provider:CreateDepartureJob(a, goal, {}) == nil, "The exact route takes priority over a speculative departure")
assert(provider:GetGuidanceHeight(a) == 0 and lib:GetForeverNavigationStatus(0).loaded)
assert(not (owner:HasDeferredTerrainImports(900) or provider:RequiresWalkingProof(outside, outsideGoal)
    or provider:HasWalkingCoverage(outside)))
local outsideState, outsideFailure = fixture.finish(provider:CreatePathJob(outside, outsideGoal, {}))
assert(outsideState == "unavailable" and outsideFailure.reason == "world_outside_coverage")
local travelState, travel = fixture.finish(lib.Engine:CreateSearch({
    start = outside, goal = outsideGoal, walkingProvider = provider,
    batchTerrainWork = true, walkSpeed = 8, walkingSpeedCeiling = 8,
}))
assert(travelState == "ready" and travel.totalSeconds == 2 and travel.segments[1].path == nil,
    "The travel planner can estimate walking outside Base coverage without terrain proof")

local options = {
    clock = function() return 0 end,
    walkSpeed = 7,
    walkSpeedFor = function(_, to) if to.mode == "swim" then return 3, "swim" end return 7 end,
    previewWalking = true,
    danger = { [10] = 3 },
}
local job = provider:CreatePathJob(a, goal, options)
assert(job:Step(1, 10) == "planning")
assert(job.waitingFor == nil and job.walkingPreview[1].path[2].x == 7 and #job.walkingPreview[1].path == 2)
local status, route = fixture.finish(job, 1)
assert(status == "ready" and route.path[3].mode == "swim" and route.path[2].mandatory)
fixture.near(route.yards, 16)
fixture.near(route.seconds, 4)
fixture.near(route.weightedSeconds, 6)
assert(inputs[1].profile == "Alliance" and inputs[1].danger[10] == 3)
assert(provider:CanFollowWalkingSegment(a, goal) == true)
assert(provider:CanFollowWalkingSegment(goal, a) == false)

options.previewWalking = nil
local costState, batch = fixture.finish(provider:CreateCostJob(a, { goal, point(0, -1) }, options))
assert(costState == "ready" and batch.costs[1].state == "ready" and batch.costs[2].state == "no_path")
assert(batch.costs[1].seconds == 4 and batch.costs[1].weightedSeconds == 6)
assert(inputs[2].batch and inputs[2].batch == inputs[3].batch,
    "A cost batch shares the Base source tree across targets")
do
    local originalSight = engine.Sight
    local player, target = point(0, 40), point(0, 90)
    local loaded, passable, samples = false, true, 0
    local expectedX = 90
    local context = {walkingOrigin = a, clock = options.clock, walkSpeed = 7,
        liveWalkingPosition = function() samples = samples + 1; return player end}
    function engine.Sight(_, from, to, _, work)
        if work then
            assert(from.x == 40)
            fixture.near(to.x, expectedX)
            for _ = 1, 150 do work() end
            loaded = true
        end
        if loaded then return passable end
    end
    assert(provider:CanFollowWalkingSegment(player, target) == nil)
    local preparing = provider:CreatePathJob(a, target, context)
    assert(preparing:Step(1, 1) == "planning" and not loaded)
    local state, ready = fixture.finish(preparing, 1)
    assert(state == "ready" and loaded and ready.path.liveJoinIndex == 3 and samples == 1)
    assert(ready.path[1].x == 0 and provider:CanFollowWalkingSegment(player, target),
        "A sliced collision read prepares the moving player's join without changing the priced itinerary")
    passable = false
    state, ready = fixture.finish(provider:CreatePathJob(a, target, context), 1)
    assert(state == "ready" and not ready.path.liveJoinIndex, "A loaded wall cannot certify a shortcut")
    fixture.finish(provider:CreateCostJob(a, {target}, context), 1)
    assert(samples == 2, "Cost comparisons do not probe the live player or warm steering pages")
    passable, expectedX = true, 75
    state, ready = fixture.finish(provider:CreatePathJob(a, point(0, 400), context), 1)
    assert(state == "ready" and ready.path.liveJoinIndex == 3 and ready.path[3].x == 400)
    fixture.near(ready.path.liveJoinPoint.x, expectedX)
    engine.Sight = originalSight
end
assert(fixture.finish(provider:CreatePathJob(a, point(0, 17), options)) == "unavailable",
    "An unexpected lift from the terrain solver is unusable as a walking path")
local landing = point(0, 0)
landing.z = 20
assert(fixture.finish(provider:CreatePathJob(a, landing, options)) == "no_path")
local liftState, lift = fixture.finish(lib.Engine:CreateSearch({
    start = a, goal = landing, walkingProvider = provider,
    edges = { { id = "lift", kind = "elevator", from = a, to = landing, seconds = 13 } },
}), 8)
assert(liftState == "ready" and #lift.segments == 1 and lift.segments[1].kind == "elevator" and lift.totalSeconds == 13,
    "The transport planner retains authority over lift timing and guidance")
local unavailable, failure = fixture.finish(provider:CreatePathJob(point(2991, 0), point(2991, 16), options))
assert(unavailable == "unavailable" and failure.reason == "terrain_pack_unavailable")
assert(not lib:GetForeverNavigationStatus(2991).loaded)
APRForeverNavigationData[2991] = { format = "base" }
assert(not lib:GetForeverNavigationStatus(2991).loaded)

APRForeverNavigationData[1] = { format = "base", ready = true }
assert(fixture.finish(provider:CreatePathJob(point(1, 0), point(1, 16), options)) == "ready")
assert(lib:GetForeverNavigationStatus(1).loaded)

options.previewWalking = true
local replaced = provider:CreatePathJob(a, goal, options)
assert(replaced:Step(1, 10) == "planning" and replaced.walkingPreview)
replaced:Cancel()
assert(replaced:Step(100, 10) == "cancelled" and replaced.walkingPreview == nil)
build = "71140"
assert(lib:GetForeverNavigationStatus(0).build == "1.60.1.71140")
assert(provider:UsesBase(0) and lib:GetForeverNavigationStatus(0).provider == "forever_base")
