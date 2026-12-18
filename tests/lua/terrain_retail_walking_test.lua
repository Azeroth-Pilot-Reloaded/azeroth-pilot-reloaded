-- Synthetic format-3 terrain: two indoor storeys under an outdoor terrace.
local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local lib = F.load()
function GetBuildInfo() return "99.0.0", "1", nil, 990000 end
assert(lib:MatchesGeneratedTerrain("retail", "99.0.0.1"))
local map = F.map({class = "F"})
map.format, map.heightDigits = 3, 3
local function floorRecord(z, mask)
    return "B" .. F.number(131072 + z, 3) .. F.number(mask, 2)
end
-- Only the upper indoor layer has an eastward link. The lower layer is
-- isolated and the terrace has no links into either room.
map.floor[1] = F.number(2, 3)
    .. F.number(9, 3) .. "C" .. floorRecord(-40, 0) .. floorRecord(-20, 1)
    .. F.number(17, 3) .. "B" .. floorRecord(-20, 2) .. "AAA"
map.class[1] = map.class[1] .. "EEE"
lib:RegisterTerrainData("retail", 900, map, 1)
local instance = setmetatable({ profile = "retail", env = {} }, lib.Instance)
local provider = assert(instance:GetWalkingProvider())
local function point(x, y, z, indoors)
    local p = F.point(x, y, z)
    p.uiMapID, p.indoors = 99, indoors
    return p
end
local start, door = point(1, 1, nil, true), point(2, 1, -20, true)
local function route(a, b)
    return F.finish(provider:CreatePathJob(a, b, {walkSpeed = 7}), 2)
end
local refused, detail = route(start, point(5, 5, 0, false))
assert(refused ~= "ready" and not (detail and detail.independentFrom),
    "A failed pair cannot exclude other exits from a stacked departure")
local status, result = route(start, door)
assert(status == "ready" and result.path.baseGrid and #result.path == 2)
assert(result.path[1].z == -20 and result.path[2].z == -20)
assert(start.z == nil and provider:GetGuidanceHeight(start) == nil,
    "The chosen walking floor is not a permanent observation")
assert(provider:GetWalkingCorridorHeight(start, {kind = "walk", path = result.path}) == -20)
assert(provider:GetGuidanceHeight(point(1, 1, nil, false)) == 0)
instance.config = { MapHeightBounds = { [99] = {900, -35, -10} } }
assert(provider:GetWalkingObservationHeight(start) == -20)
instance.config.MapHeightBounds[99] = {900, -50, -30}
assert(provider:GetWalkingObservationHeight(start) == -40)
assert(route(start, door) ~= "ready", "A different map floor cannot reuse a cached route above it")
instance.config.MapHeightBounds[99] = {900, -40, -21}
assert(provider:GetWalkingObservationHeight(start) == nil, "Keep ties within the terrain height precision")
instance.config.MapHeightBounds[99] = {901, -50, -30}
assert(provider:GetWalkingObservationHeight(start) == nil, "Another world's bounds cannot identify a floor")
instance.config = nil
assert(route(point(1, 1, -40, true), door) ~= "ready", "A supplied floor takes precedence")
assert(route(point(1, 1, nil, false), door) ~= "ready", "An outdoor start cannot seed the indoor path")
local terrace = point(5, 1, 0, false)
local flight = {speed = 50, climbSpeed = 12, groundSpeedFor = function() return 7 end,
    canFly = function(a,b) return not a.indoors and not b.indoors end}
local air, trip = F.finish(provider:CreatePathJob(point(3, 1, 0, false), terrace, {flight = flight}))
assert(air == "ready" and trip.path.flight and not trip.path.flight.estimated,
    "An exposed city surface permits a verified flight")

-- A declared narrow stair survives the coarse grid's missing links. Its
-- ordered turns apply in both directions, only at the declared terminals.
local bend = point(2, 3, -15, true)
local link = { kind = "walk", bidirectional = true, from = door, to = terrace,
    groundPath = { {bend.x, bend.y, bend.z}, {terrace.x, bend.y, 0} } }
instance.surveyedPassages = { [99] = {link} }
local outbound, stairs = F.finish(provider:CreatePathJob(door, terrace, {flight = flight}))
assert(outbound == "ready" and #stairs.path == 4 and not stairs.path.flight and stairs.path[4].mandatory)
assert(provider:CanFollowWalkingSegment(door, stairs.path[2]))
assert(not provider:CanFollowWalkingSegment(door, stairs.path[3], true))
assert(not provider:CanFollowWalkingSegment(point(2, 3, 0, false), stairs.path[2], true))
local step = {kind = "walk", path = stairs.path}
assert(provider:GetWalkingCorridorHeight(point(2, 2, nil, true), step) == -17.5)
assert(provider:GetWalkingCorridorHeight(point(4, 4, nil, true), step) == nil)
local inbound, back = route(terrace, door)
assert(inbound == "ready" and back.path[3].x == bend.x and back.path[3].y == bend.y)
link.bidirectional = false
assert(route(terrace, door) ~= "ready")
assert(route(point(2, 1, -40, true), terrace) ~= "ready")

-- A reload at an intermediate bend should lead onwards, not return to
-- the building entrance. The next observed floor still overrides the plan.
function instance:GetExteriorWalkingMap() return 99 end
function instance:ResolvePosition(p) return p end
function instance:CanWalk() return true end
function instance:RequiresJourneyCrossing() return false end
local here = point(3, 3, nil, true)
local exit = provider:CreateExitJob(here, terrace, {walkSpeed = 7})
local onward, resumed = F.finish(exit, 1)
assert(onward == "ready" and resumed.resumeExit and #resumed.path == 3)
assert(resumed.path[1].z == -10 and resumed.path[2].x == terrace.x and resumed.path[2].y == bend.y)
assert(exit.walkingPreview[1].indoorExit and exit.walkingPreview[1].path == resumed.path)
F.near(resumed.seconds, (math.sqrt((2 * F.cellSize)^2 + 10^2) + 2 * F.cellSize) / 7)
assert(here.z == nil)

-- A declared staircase connects two access regions. Losing altitude during
-- that crossing may recover its current leg, never a different room.
function instance:GetLocationAccessKey(p)
    if p.z and p.z <= -12 then return "cellar" end
end
door.accessKey = "cellar"
local crossed, crossing = F.finish(provider:CreatePassageJob(door, terrace, {}))
assert(crossed == "ready" and crossing.path[2].accessKey == "cellar" and not crossing.path[3].accessKey)
local ascent = {from = door, to = terrace, path = crossing.path, pathCursor = 2}
local unknown = point(2, 2, nil, true)
assert(provider:GetStairHeight(unknown, ascent) == -17.5)
assert(provider:GetStairHeight(point(2, 2, 10, true), ascent) == nil)
unknown.accessKey = "other"
assert(provider:GetStairHeight(unknown, ascent) == nil)
unknown.uiMapID, unknown.accessKey = 100, nil
assert(provider:GetStairHeight(unknown, ascent) == nil)
assert(F.finish(provider:CreatePassageJob(terrace, door, {})) ~= "ready")
