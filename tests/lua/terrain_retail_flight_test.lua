local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local lib = F.load()
dofile("APR-Core/libs/LibAPRNavigation-1.0/Search.lua")

function GetBuildInfo() return "99.0.0", "1", nil, 990000 end
assert(lib:MatchesGeneratedTerrain("retail", "99.0.0.1"))
local data = F.map()
local heights = {}
for x = 0, 7 do
    for y = 0, 7 do
        local z = x == 3 and y == 3 and 22 or 0
        heights[#heights + 1] = "v" .. F.number(2048 + z, 2)
    end
end
data.height[1] = table.concat(heights)
lib:RegisterTerrainData("retail", 900, data, 1)
local instance = setmetatable({ profile = "retail", env = {} }, lib.Instance)
local provider = assert(instance:GetWalkingProvider())
local start, goal = F.point(1, 3), F.point(6, 3)
local model = {
    origin = start,
    airborne = false,
    speed = 60,
    climbSpeed = 18,
    groundSpeedCeiling = 7,
    groundSpeedFor = function() return 7 end,
    canFly = function(_, to) return not to.noFlight end,
}
local options = { flight = model, walkSpeed = 60, walkingGoalXY = true }
local function path(a, b)
    local status, result = F.finish(provider:CreatePathJob(a or start, b or goal, options), 1)
    assert(status == "ready")
    return result
end

-- Ground preferences affect the whole-journey score, while ETA stays physical.
do
    local slope = F.map({class = "D"})
    lib:RegisterTerrainData("retail", 902, slope, 1)
    local a, b = F.point(1, 3, 0), F.point(5, 3, 0)
    a.instanceID, b.instanceID = 902, 902
    for style, multiplier in pairs({balanced = 2.5, fastest = 1.2, roads = 4}) do
        local settings = {style = style, walkSpeed = 10}
        local state, result = F.finish(provider:CreatePathJob(a, b, settings))
        assert(state == "ready")
        F.near(result.seconds, 4 * F.cellSize / 10)
        F.near(result.weightedSeconds, result.seconds * multiplier)
        local costState, prices = F.finish(provider:CreateCostJob(a, {b}, settings))
        assert(costState == "ready")
        F.near(prices.costs[1].weightedSeconds, result.weightedSeconds)
    end
    -- Flying takes longer in real seconds than walking, but avoids the steep ground.
    local slowFlight = {origin = a, speed = 9, climbSpeed = 9, canFly = function() return true end,
        groundSpeedFor = function() return 10 end}
    local flyState, chosen = F.finish(provider:CreatePathJob(a, b, {flight = slowFlight, walkSpeed = 10}))
    assert(flyState == "ready" and chosen.path.flight and chosen.seconds > 4 * F.cellSize / 10)
    local water = F.map()
    water.grid[1] = string.rep("g", 64)
    lib:RegisterTerrainData("retail", 902, water, 2)
    for _, onWater in ipairs({false, true}) do
        local settings = {walkSpeed = 10, waterWalking = onWater, walkSpeedFor = function(_, point)
            if point.mode == "swim" then return 5, "swim" end
            return 10
        end}
        local state, result = F.finish(provider:CreatePathJob(a, b, settings))
        assert(state == "ready")
        F.near(result.seconds, 4 * F.cellSize / (onWater and 10 or 5))
    end
end

local detour = path()
assert(#detour.path == 3 and detour.path.flight.climb == 12)
assert(math.abs(detour.path[2].y - start.y) >= 50)
assert(detour.seconds < 2 + 5 * F.cellSize / 60 + 34 / 18,
    "Lateral flight is faster than climbing over the ridge from the ground")

model.airborne = true
local direct = path()
assert(#direct.path == 2 and direct.path.flight.climb == 4)
F.near(direct.seconds, 5 * F.cellSize / 60 + 4 / 18)
assert(direct.path[1].z == nil and start.z == nil, "An estimated altitude cannot become player position")

start.z = 400
local high = path()
assert(high.path.flight.referenceHeight == 400 and high.path.flight.climb == 0)
F.near(high.seconds, 400 / 60)
F.near(high.yards, math.sqrt((5 * F.cellSize)^2 + 400^2))
local vertical = path(start, F.point(1, 3, 0))
assert(vertical.path.flight and vertical.path.flight.climb == 0)
F.near(vertical.seconds, 400 / 60)
F.near(vertical.yards, 400)
start.z = nil

do
    local obstacle = F.map()
    local origin, destination = F.point(1, 3, 25), F.point(6, 3, 0)
    origin.instanceID, destination.instanceID = 901, 901
    obstacle.flightClearance = {
        x = origin.x + 2 * F.cellSize + 3, y = origin.y - 2, step = 10,
        columns = { [0] = { [0] = 60 } },
    }
    lib:RegisterTerrainData("retail", origin.instanceID, obstacle, 1)
    model.origin = origin
    local avoided = path(origin, destination)
    assert(#avoided.path == 3 and avoided.path.flight.clearanceHeight < 72,
        "A narrow collision obstacle between walking samples makes the safe lateral corridor faster")
    origin.z, destination.z = 0, 25
    model.origin = destination
    local reverse = path(destination, origin)
    assert(#reverse.path == 3 and reverse.path.flight.clearanceHeight < 72,
        "The same obstacle is checked for the return corridor")
    model.origin = start
end

local far = F.point(9, 3)
assert(path(start, far).path.flight.estimated, "Missing tiles preserve an authorized flight estimate")
local status, costs = F.finish(provider:CreateCostJob(start, {goal}, options), 1)
assert(status == "ready" and costs.costs[1].state == "ready")
F.near(costs.costs[1].seconds, direct.seconds)

goal.noFlight = true
local walk = path()
assert(not walk.path.flight and walk.seconds >= 5 * F.cellSize / 7,
    "Flight restrictions use the shared ground path and ground speed")
goal.noFlight = nil

local function itinerary(airborne)
    model.airborne = airborne
    local state, result = F.finish(lib.Engine:CreateSearch({
        start = start, goal = goal, walkingProvider = provider, flight = model,
        walkSpeed = 60, walkingGoalXY = true, walkingSpeedCeiling = 60, batchTerrainWork = true,
        canWalk = function(a, b) return a.instanceID == b.instanceID end,
        edges = {{ id = "mountain-boat", kind = "boat", from = start, to = goal, seconds = 7, copper = 0 }},
    }), 64)
    assert(state == "ready" and #result.segments == 1)
    return result.segments[1]
end
assert(itinerary(false).id == "mountain-boat", "Ground departure makes the boat competitive")
assert(itinerary(true).path.flight.climb == 4, "Airborne departure makes overflight competitive")

local unknownStart = { x = 0, y = 0, instanceID = 999, region = "synthetic-outdoors" }
local unknownGoal = { x = 600, y = 0, instanceID = 999, region = "synthetic-outdoors" }
model.origin, model.airborne = unknownStart, false
local function withoutTerrain(recallSeconds, walkingProvider)
    local state, result = F.finish(lib.Engine:CreateSearch({
        start = unknownStart, goal = unknownGoal, walkingProvider = walkingProvider, flight = model,
        walkSpeed = 60, walkingSpeedCeiling = 60,
        edges = {{ id = "recall", kind = "spell", from = unknownStart,
            to = unknownGoal, seconds = recallSeconds, sourceFree = true }},
    }), 12)
    assert(state == "ready")
    return result.segments[1]
end
assert(withoutTerrain(11, provider).id == "recall", "Even an estimated flight pays for takeoff")
local estimate = withoutTerrain(13, provider)
assert(estimate.path and estimate.path.flight.estimated and estimate.seconds == 12,
    "The winning uncovered flight keeps landing guidance")
assert(withoutTerrain(13).path.flight.estimated, "A client build without any terrain can still estimate a flight")
model.origin = start

-- Reaching this interior takes longer than flying to the goal, even if
-- the onward transport is instantaneous. Avoid computing its ground path.
local interiorEntrance = F.point(4, 3, 0)
interiorEntrance.indoors, interiorEntrance.isInstance = true, true
local createPath = provider.CreatePathJob
function provider:CreatePathJob(from, to, context)
    assert(to ~= interiorEntrance, "A ground-only detour that cannot win needs no terrain query")
    return createPath(self, from, to, context)
end
model.airborne = false
local arrivalState, arrival = F.finish(lib.Engine:CreateSearch({
    start = start, goal = goal, walkingProvider = provider, flight = model,
    walkSpeed = 60, walkingGoalXY = true, walkingSpeedCeiling = 60, batchTerrainWork = true,
    edges = {{ kind = "portal", from = interiorEntrance, to = goal, seconds = 0 }},
    canWalk = function() return true end,
}), 64)
provider.CreatePathJob = nil
assert(arrivalState == "ready" and #arrival.segments == 1 and arrival.segments[1].path.flight)
F.near(arrival.totalSeconds, detour.seconds)

local locale = LibStub:NewLibrary("AceLocale-3.0", 1)
function locale:GetLocale() return {} end
local position, airborne, flyable = start, false, true
local context = {}
APR = {
    ActiveRoute = "synthetic", settings = { profile = { enableAddon = true } },
    GAME_VERSIONS = { Forever = "forever" }, NavigationData = instance,
}
function APR:NewModule() return {} end
function APR:GetGameVersion() return "retail" end
function APR:IsStepContextCurrent(value) return value == context end
function APR:GetNavigationPlayerPosition() return position end
function IsFlyableArea() return flyable end
function IsIndoors() return false end
function IsFlying() return airborne end
function GetUnitSpeed() return 0, 7, 28 end
C_PlayerInfo = { GetGlidingInfo = function() return airborne, true end }
function CreateFrame() return { RegisterEvent = function() end, SetScript = function() end } end
function instance:IsSameAccessRegion(a, b) return a.instanceID == b.instanceID end
function instance:GetWalkingSpeed(point, travel, ground) return point.uiMapID == 901 and ground or travel end
dofile("APR-Core/features/navigation/Navigation.lua")
local nav = APR.navigation
local _, _, _, _, flight = nav:GetWalkingSpeedModel(start)
assert(flight and not flight.airborne and flight.speed == 60)
assert(not flight.canFly(start, { uiMapID = 901 }), "A known ground-only destination disables flight")
function IsMounted() return true end
C_PlayerInfo.GetGlidingInfo = function() return false, false end
local _, _, _, _, steady = nav:GetWalkingSpeedModel(start)
assert(steady and not steady.airborne and steady.speed == 28, "A mounted steady flyer can plan before takeoff")
C_PlayerInfo.GetGlidingInfo = function() return airborne, true end
function IsIndoors() return true end
start.indoors = true
local _, _, _, _, afterExit = nav:GetWalkingSpeedModel(start)
assert(afterExit and not afterExit.canFly(start, goal) and afterExit.canFly(goal, goal),
    "An indoor start may fly after a ground exit when the area allows it")
start.indoors = nil
function IsIndoors() return false end
flyable = false
local _, _, _, _, prohibited = nav:GetWalkingSpeedModel(start)
assert(not prohibited, "Native no-fly areas disable flight even with a usable mount")
airborne = true
function GetUnitSpeed() return 55, 7, 28 end
local restrictedSpeed, restrictedCeiling = nav:GetWalkingSpeedModel(start)
assert(restrictedSpeed <= 14 and restrictedCeiling <= 14, "Airborne movement cannot price a ground-only segment")
airborne = false
flyable = true

do
    local advanced, unlocked, usable = true, true, true
    function IsAdvancedFlyableArea() return advanced end
    function IsMounted() return false end
    function GetUnitSpeed() return 0, 7, 28 end
    function IsIndoors() return true end
    flyable = false
    C_PlayerInfo.GetGlidingInfo = function() return false, false end
    C_MountJournal = {
        IsDragonridingUnlocked = function() return unlocked end,
        GetCollectedDragonridingMounts = function() return { 21 } end,
        GetMountUsabilityByID = function(id, checkIndoors)
            assert(id == 21 and checkIndoors == not IsIndoors())
            return usable
        end,
    }
    -- The adapter may learn about the roof before the terrain point has
    -- been annotated. The terrain worker owns a copy of that observation.
    local _, _, speedAt, _, outside = nav:GetWalkingSpeedModel(start)
    assert(outside and not outside.airborne and not nav:CanFlyHere(true) and nav:GetThreshold() == 2000)
    assert(start.indoors == nil and not outside.canFly(start, goal) and not outside.canFly(F.point(1, 3), goal))
    assert(outside.canFly(goal, goal) and speedAt(start) == 7 and speedAt(goal) == 60,
        "A native indoor observation permits skyriding only after reaching open ground")
    advanced = false
    assert(not select(5, nav:GetWalkingSpeedModel(start)), "An indoor no-fly zone has no air leg after exit")
    advanced, unlocked = true, false
    assert(not select(5, nav:GetWalkingSpeedModel(start)), "Mount ownership does not confer the skill")
    unlocked, usable = true, false
    assert(not select(5, nav:GetWalkingSpeedModel(start)), "An unusable mount cannot be used after exit")
    usable = true
    function IsIndoors() return false end
    local skyThreshold = nav:GetThreshold()
    assert(skyThreshold == 10000 and nav:CanFlyHere() and nav:CanFlyHere(true),
        "A skyriding-only area accepts a usable unlocked mount")
    flyable = true
    unlocked = false
    assert(not select(5, nav:GetWalkingSpeedModel(start, skyThreshold)), "An old threshold cannot grant a lost ability")
    unlocked, advanced = true, false
    assert(nav:GetThreshold() == 2000 and not select(5, nav:GetWalkingSpeedModel(start)),
        "A usable ground mount in a steady-only area cannot grant skyriding")
    function IsMounted() return true end
    local _, _, _, _, conventional = nav:GetWalkingSpeedModel(start)
    assert(conventional and conventional.speed == 28 and nav:CanFlyHere(true))
    advanced = true
    assert(nav:GetThreshold() == 2000, "A currently mounted steady flyer uses the ground proximity threshold")
    advanced = false
    C_PlayerInfo.GetGlidingInfo = function() return airborne, true end
    assert(not select(5, nav:GetWalkingSpeedModel(start)), "A barred skyrider cannot reuse its speed as steady flight")
    C_MountJournal, IsAdvancedFlyableArea = nil, nil
end

local row = nav:PrepareGuidanceStep({ kind = "walk", from = start, to = goal, path = detour.path }, 1, 1, start)
nav.queue, nav.cursor, nav.state, nav.context = { row }, 1, "guiding", context
function nav:Notify() end
function nav:MarkRouteReady() self.state = "ready" end
function instance:CanWalk(a, b) return a.instanceID == b.instanceID end
assert(nav:IsItineraryValid())
position = F.point(1, 3)
position.uiMapID = 901
assert(not nav:IsItineraryValid(), "A ground-only map overrides permissive mount observations")
position.uiMapID, position.floor = nil, 1
assert(not nav:IsItineraryValid(), "A retained air leg cannot begin on a private floor")
position = start
function IsAdvancedFlyableArea() return false end
assert(not nav:IsItineraryValid(), "A retained air leg must obey a new area's current flight rules")
function IsAdvancedFlyableArea() return true end
function IsMounted() return false end
C_PlayerInfo.GetGlidingInfo = function() return false, false end
assert(not nav:IsItineraryValid(), "A retained air leg also requires live character capability")
C_PlayerInfo.GetGlidingInfo = function() return airborne, true end
assert(nav:IsItineraryValid())
assert(nav:GetGuidanceTarget() == detour.path[2])
airborne, position = true, detour.path[2]
nav:PollArrival()
assert(nav:GetGuidanceTarget() == detour.path[3])
position = goal
nav:PollArrival()
assert(nav.state == "guiding", "Overflying the goal must not complete a ground arrival")
airborne = false
nav:PollArrival()
assert(nav.state == "ready" and nav.cursor == 2, "Landing advances flight guidance without a player Z")

-- A bridge above another outdoor floor needs both an observed touchdown
-- and a verified exposed surface. A catalogue height alone is insufficient.
do
    local top = F.point(6, 3, 70)
    local observed = F.point(6, 3)
    observed.indoors = false
    local air = { estimated = true, landingHeight = 70 }
    local path = { start, top, flight = air }
    local originalHeight = provider.GetGuidanceHeight
    function provider:GetGuidanceHeight() return nil end
    nav.queue = { nav:PrepareGuidanceStep({kind = "walk", from = start, to = top, path = path}, 1, 2, start) }
    nav.cursor, nav.state, position = 1, "guiding", observed
    local function land()
        airborne = true
        nav:PollArrival()
        assert(nav.cursor == 1)
        airborne = false
        nav:PollArrival()
    end
    land()
    assert(nav.cursor == 1, "An unverified landing must stay pending")
    air.landingVerified = true
    nav:PollArrival()
    assert(nav.cursor == 1, "Standing underneath the bridge cannot confirm its upper floor")
    observed.z = 0
    land()
    assert(nav.cursor == 1, "A conflicting native altitude overrides the proposed landing")
    observed.z = nil
    land()
    assert(nav.cursor == 2 and nav.state == "ready" and observed.z == nil)
    provider.GetGuidanceHeight = originalHeight
end

-- A covered world transition has a straight ground corridor under its roof.
-- Landing at the transition XY would put the player on the wrong surface.
local tunnel = F.map()
local roof = {}
for x = 5, 7 do
    for y = 0, 7 do
        roof[#roof + 1] = F.number(x * tunnel.cells + y, 3) .. "BB" .. F.number(2100, 2) .. "AA"
    end
end
tunnel.floor[1] = F.number(#roof, 3) .. table.concat(roof) .. "AAA"
lib:RegisterTerrainData("retail", 900, tunnel, 2)
lib:RegisterTerrainData("retail", 901, F.map(), 1)
local trigger, inside, endPoint = F.point(6, 3, 0), F.point(1, 3, 0), F.point(4, 3, 0)
inside.instanceID, endPoint.instanceID = 901, 901
inside.indoors, endPoint.indoors = true, true

local function passageRoute(destination, edges)
    return F.finish(lib.Engine:CreateSearch({
        start = start, goal = destination, walkingProvider = provider, flight = model,
        walkSpeed = 60, walkingSpeedCeiling = 60, batchTerrainWork = true, previewEntryWalk = true,
        canWalk = function(a, b) return a.instanceID == b.instanceID end,
        edges = edges,
    }), 64)
end
local unchanged, ordinary = passageRoute(trigger, {})
assert(unchanged == "ready" and #ordinary.segments == 1 and not ordinary.segments[1].path.flight,
    "An arbitrary lower floor is not a flight landing")
local unknownFloor = F.point(6, 3)
local _, ambiguous = passageRoute(unknownFloor, {})
assert(not ambiguous or not ambiguous.segments[1].path.flight, "An XY objective alone cannot select the roof")
trigger.indoors = true
local roomState, room = passageRoute(trigger, {})
assert(roomState == "ready" and #room.segments == 2 and room.segments[1].path.flight
    and not room.segments[2].path.flight and room.segments[2].to == trigger,
    "An indoor objective gets a ground corridor from the outdoor landing")

dofile("APR-Core/features/navigation/NavigationPlanner.lua")
local outside, dock = F.point(1, 1, 0), F.point(3, 1, 0)
outside.instanceID, dock.instanceID = 990, 990
assert(not provider:HasMap(outside.instanceID))
local mixed = APR.NavigationPlanner:Create({
    start = outside, goal = trigger, data = instance,
    waypointLeg = { from = outside, to = dock },
    engine = lib.Engine, walkingProvider = provider, walkSpeed = 7,
    canWalk = function(a, b) return a.instanceID == b.instanceID end,
})
mixed:AdvanceWaypointLeg(64, 10)
assert(mixed.result and #mixed.result.segments == 1 and not mixed.result.segments[1].path,
    "A covered destination must not require terrain for a waypoint leg in a missing world")
F.near(mixed.result.segments[1].seconds, 2 * F.cellSize / 7)
local fixed = APR.NavigationPlanner:Create({
    waypointLeg = { from = start, to = trigger, destination = true },
    engine = lib.Engine, walkingProvider = provider, flight = model, walkSpeed = 60,
    canWalk = function(a, b) return a.instanceID == b.instanceID end,
})
for _ = 1, 1000 do
    fixed:AdvanceWaypointLeg(64, 10)
    if fixed.result then break end
end
assert(fixed.result and #fixed.result.segments == 2, "Replanning a fixed waypoint leg preserves both parts")
local airLeg, groundLeg = unpack(fixed.result.segments)
assert(airLeg.path.flight and airLeg.to == groundLeg.from and groundLeg.to == trigger and not groundLeg.path.flight)
trigger.indoors = nil

local crossing = { id = "covered-transition", kind = "passage", from = trigger, to = inside, seconds = 3 }
local state, journey = passageRoute(endPoint, { crossing })
assert(state == "ready" and #journey.segments == 4)
local approach, tunnelWalk, passage, interiorWalk = unpack(journey.segments)
assert(approach.path.flight and not approach.path.flight.groundPath and approach.to == tunnelWalk.from)
assert(approach.to.x >= 4 * F.cellSize and approach.to.x < 5 * F.cellSize and approach.to.z == 0,
    "Land on the exposed path at the mouth of the tunnel")
assert(not tunnelWalk.path.flight and tunnelWalk.to == trigger and passage.id == crossing.id)
assert(not interiorWalk.path.flight and interiorWalk.from == inside and interiorWalk.to == endPoint)
assert(journey.totalSeconds < 8 * F.cellSize / 7 + crossing.seconds)
F.near(journey.totalSeconds, approach.seconds + tunnelWalk.seconds + crossing.seconds + interiorWalk.seconds)

model.airborne, start.z = true, 120
local airborneState, airborneJourney = passageRoute(endPoint, { crossing })
assert(airborneState == "ready" and airborneJourney.segments[1].path.flight and start.z == 120,
    "Replanning in the air uses a ground projection without changing the player observation")
model.airborne, start.z = false, nil

nav.queue = { nav:PrepareGuidanceStep(approach, 1, 2, start), nav:PrepareGuidanceStep(tunnelWalk, 2, 2, start) }
nav.cursor, nav.state, position = 1, "guiding", approach.to
airborne = true
nav:PollArrival()
assert(nav.cursor == 1, "Flying over the mouth keeps flight guidance active")
airborne = false
position = { x = approach.to.x, y = approach.to.y, z = 52, instanceID = approach.to.instanceID }
nav:PollArrival()
assert(nav.cursor == 1, "Landing at the wrong height cannot start the tunnel corridor")
position = approach.to
nav:PollArrival()
assert(nav.cursor == 2 and nav:GetGuidanceTarget() == tunnelWalk.path[2],
    "Landing at the mouth starts ground guidance")

-- An exposed deck just above the tunnel approach does not join its floor.
local splitLanding = F.map()
roof = {}
for x = 4, 7 do
    for y = 0, 7 do
        local height = x == 4 and 7 or 52
        roof[#roof + 1] = F.number(x * splitLanding.cells + y, 3) .. "BB"
            .. F.number(2048 + height, 2) .. "AA"
    end
end
splitLanding.floor[1] = F.number(#roof, 3) .. table.concat(roof) .. "AAA"
lib:RegisterTerrainData("retail", 900, splitLanding, 3)
local aligned, alignedJourney = passageRoute(endPoint, { crossing })
assert(aligned == "ready" and #alignedJourney.segments == 4)
local alignedAir, alignedWalk = unpack(alignedJourney.segments)
assert(alignedAir.path.flight and alignedAir.to == alignedWalk.from
    and alignedAir.path.flight.landingHeight == alignedWalk.from.z and alignedWalk.from.x < 4 * F.cellSize,
    "The combined route must land on the same level as the walking corridor")

-- An indoor portal landing must walk under the roof before taking off.
local interior = F.map()
roof = {}
for x = 0, 1 do
    for y = 0, 7 do
        roof[#roof + 1] = F.number(x * interior.cells + y, 3) .. "BB" .. F.number(2100, 2) .. "AA"
    end
end
interior.floor[1] = F.number(#roof, 3) .. table.concat(roof) .. "AAA"
interior.class[1] = string.rep("E", 16) .. string.rep("A", 48)
lib:RegisterTerrainData("retail", 901, interior, 2)
local outdoorGoal = F.point(7, 3, 0)
outdoorGoal.instanceID = 901
local portal = { id = "indoor-landing", kind = "portal", from = start, to = inside, seconds = 5 }
local exitState, exitJourney = passageRoute(outdoorGoal, { portal })
assert(exitState == "ready" and #exitJourney.segments == 3)
local transport, exitWalk, onward = unpack(exitJourney.segments)
assert(transport.id == portal.id and exitWalk.from.indoors and not exitWalk.path.flight)
assert(exitWalk.to == onward.from and exitWalk.to.x >= 2 * F.cellSize and exitWalk.to.z == 0,
    "The takeoff must be outside the roof and on the same floor as the ground approach")
assert(onward.path.flight and not onward.path.flight.groundBefore and onward.to == outdoorGoal)
F.near(exitJourney.totalSeconds, transport.seconds + exitWalk.seconds + onward.seconds)
assert(exitJourney.totalSeconds < transport.seconds + 6 * F.cellSize / 7)

print("Retail terrain: flight pricing, ground restrictions, covered entrances and landing guidance passed")
