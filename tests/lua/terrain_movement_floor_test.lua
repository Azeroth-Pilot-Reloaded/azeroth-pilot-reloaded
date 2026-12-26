local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local root = "APR-Core/libs/LibAPRNavigation-1.0/"
strmatch = string.match
dofile("APR-Core/libs/HereBeDragons/LibStub/LibStub.lua")
dofile(root .. "Core.lua")
dofile("tests/lua/manifest_fixture.lua")(root .. "Terrain/Runtime.xml")
for _, name in ipairs({ "ForeverBaseData", "ForeverBaseDetail", "WalkingBase", "ForeverProvider" }) do
    dofile(root .. "Terrain/" .. name .. ".lua")
end
dofile(root .. "Terrain.lua")
local lib = LibStub("LibAPRNavigation-1.0")
lib.datasets.forever = {}
local reader = lib.ForeverNavigation.Data
local owner = setmetatable({ profile = "forever", env = {} }, lib.Instance)
local provider = assert(owner:GetWalkingProvider())
local time, taxi, vehicle, live = 0, false, false
local function noop() end
local function point(x, z)
    return { instanceID = 0, uiMapID = 501, x = x, y = 4, z = z, indoors = true }
end
local context = { route = "synthetic", index = 1 }
local step = { PickUp = { 101 }, Coord = point(20, 12), Range = 5 }
local locale = LibStub:NewLibrary("AceLocale-3.0", 1)
function locale:GetLocale() return {} end
function CreateFrame() return { SetScript = noop, RegisterEvent = noop } end
function GetTime() return time end
function UnitOnTaxi() return taxi end
function UnitInVehicle() return vehicle end
function IsIndoors() return true end
APR = { navigationGeometryRevision = 1, ActiveRoute = context.route, NavigationData = owner,
    settings = { profile = { enableAddon = true } }, GAME_VERSIONS = { Forever = "forever" } }
function APR:NewModule() return {} end
function APR:GetGameVersion() return "forever" end
function APR:GetNavigationPlayerPosition() return live end
function APR:IsStepContextCurrent(value) return value == context end
function APR:GetCurrentStep() return step end
function APR:GetStepCoord() return step.Coord, 501 end
function APR:GetCurrentRouteMapIDsAndName() return { 501 }, 501 end
function owner:CanWalk() return true end
function owner:IsSameAccessRegion() return true end
dofile("APR-Core/features/navigation/Navigation.lua")
local nav = APR.navigation
nav.Notify = noop

local function col(n)
    if n < 32 then return F.number(n, 1) end
    return F.number(32 + n % 32, 1) .. col(math.floor(n / 32))
end
-- Three columns at x = 7, 12 and 17. Only the first crossing discriminates
-- between the two indoor floors, so remembering just the last XY won't do.
local function floors(lowerBlocked, upperBlocked)
    local data = F.map()
    data.format, data.ready, data.cells = "base", true, 64
    local count = data.cells ^ 2
    data.grid[1] = (lowerBlocked and "R" or "Q") .. string.rep("Q", count - 1)
    data.height[1] = string.rep("X", count)
    data.class[1] = string.rep("E", count + 3)
    data.floor[1] = col(3) .. col(0) .. col(63) .. col(63) .. "BBBBBB" .. col(24) .. col(0) .. col(0)
        .. F.number(upperBlocked and 0 or 1, 2) .. F.number(upperBlocked and 1 or 3, 2) .. F.number(2, 2) .. col(0)
    APRForeverNavigationData = { [0] = data }
    nav.walkingObservation = nil
    return reader.State(0)
end
local function observe(p, landing)
    time = time + 0.5
    live = p
    local result, inferred = nav:ObserveWalkingPosition(p, provider, landing)
    if inferred then assert(p.z == nil and result ~= p) end
    return result.z, inferred
end
local function begin()
    nav.walkingObservation = nil
    assert(observe(point(7)) == nil)
    assert(observe(point(12)) == nil, "A single crossing is not enough")
end

local st = floors(false, false)
assert(reader.Grid(st, 0, noop))
begin()
assert(observe(point(17)) == nil, "Two possible floors must stay unresolved")
st = floors(false, true)
assert(reader.Grid(st, 0, noop))
begin()
assert(observe(point(17)) == 0)
st = floors(true, false)
begin()
assert(observe(point(17)) == nil and not next(st.grids), "Observation must never decode a cold page")
assert(reader.Grid(st, 0, noop))
st.data.astraSurfaces = { [511 * 1024 + 511] = "cold" }
begin()
assert(observe(point(17)) == nil and not next(st.details), "Unknown fine geometry cannot reject a floor")
st.data.astraSurfaces = nil
begin()
assert(observe(point(17)) == 12)
assert(observe(point(17)) == 12, "A synchronous replan can reuse the hint")
assert(observe(point(17), point(17, 0)) == 0, "A confirmed landing overrides the inferred floor")
assert(observe(point(17)) == 0)
begin()
assert(observe(point(17, 0)) == 0, "A native height overrides a movement hint")
begin()
assert(observe(point(17)) == 12)
for _ = 1, 21 do observe(point(17)) end
assert(observe(point(17)) == nil, "Stationary polls cannot renew a movement hint")

for _, field in ipairs({ "uiMapID", "instanceID", "floor", "accessKey", "terrainPhase", "region" }) do
    begin()
    local changed = point(17)
    changed[field] = 1
    assert(observe(changed) == nil, field)
end
begin()
APR.navigationGeometryRevision = APR.navigationGeometryRevision + 1
assert(observe(point(17)) == nil)
begin()
st.grids[0] = nil
assert(observe(point(17)) == nil and not next(st.grids))
local tile = assert(reader.Grid(st, 0, noop))
assert(observe(point(17)) == nil, "Reloading a page must not revive discarded evidence")
begin()
time = time + 1.1
assert(observe(point(17)) == nil)
begin()
assert(observe(point(22)) == nil, "A displacement over eight yards breaks continuity")
begin()
taxi = true
assert(observe(point(17)) == nil)
taxi = false
assert(observe(point(17)) == nil)
begin()
vehicle = true
assert(observe(point(17)) == nil)
vehicle = false
begin()
nav.queue = { { kind = "elevator" } }
assert(observe(point(17)) == nil)
nav.queue = {}
assert(observe(point(17)) == nil)
begin()
nav.worldLoading = true
assert(observe(point(17)) == nil)
nav.worldLoading = nil
assert(observe(point(17)) == nil)
begin()
local outside = point(17)
outside.indoors = false
local _, inferred = observe(outside)
assert(not inferred and observe(point(17)) ~= 12, "A bridge cannot inherit an indoor movement hint")

-- A directed exit from the upper room cannot be taken in reverse.
tile.steps[4097] = 1
begin()
assert(observe(point(17)) == 12)
nav.walkingObservation = nil
assert(observe(point(17)) == nil and observe(point(12)) == nil and observe(point(7)) == nil)
-- A legal one-way connection on the ground keeps both floors possible.
tile.outgoing[0] = { 64, 5 }
begin()
assert(observe(point(17)) == nil)
tile.outgoing[0] = nil
tile.z[4097], tile.z[4098] = 14, 16
begin()
assert(observe(point(17)) == 16, "Connected stairs can change the altitude of the candidate")
tile.z[4097], tile.z[4098] = 12, 12

-- Recheck a waiting plan at unchanged native XY. Only planning may use
-- the inferred height, even though the pickup is within its normal range.
local checked, requested
function APR:CheckNavigationZoneReady(_, options)
    checked = options.playerPosition
    return true
end
APR.NavigationPlanner = { Create = function(_, request)
    requested = request
    return { request = request, Cancel = noop }
end }
nav.RunPlanningSearch = noop
begin()
assert(observe(point(17)) == 12)
nav.context, nav._routedStepContext = context, context
nav._routeInputs = nav:CapturePlanningInputs(step, live, context)
nav.state, nav.reason, nav.dirty = "waiting_data", "terrain_origin", false
nav:Update(context)
assert(checked and checked.z == nil and live.z == nil)
assert(requested and requested.walkingOrigin.z == 12 and nav.state == "planning")
assert(requested.goal.z == 12 and step.Range == 5)

-- An active path with no independent corridor witness must still wait
-- for a real floor confirmation. Never advance on the previous hint.
local path = { point(17, 12), point(20, 12), foreverBase = true }
local walk = { kind = "walk", from = path[1], to = path[2], path = path, pathCursor = 2 }
nav.queue, nav.cursor, nav.state, nav.search = { walk }, 1, "guiding", nil
function nav:MarkRouteReady() self.state = "ready" end
assert(provider:GetWalkingCorridorHeight(live, walk) == 12, "The inferred plan supplies a steering height")
nav:PollArrival()
nav:PollArrival()
assert(nav.state == "guiding" and nav:GetGuidanceTarget() == path[2])
live.z = 12
nav:PollArrival()
assert(nav.state == "ready")
print("Indoor movement: directed levels, invalidation, bounded warm reads, planning and arrival passed")
