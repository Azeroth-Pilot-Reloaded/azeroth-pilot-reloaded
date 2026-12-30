-- A guide can cross disconnected zones without annotating every world point.
for _, profile in ipairs({ "retail", "forever" }) do
local fixture = dofile("tests/lua/navigation_fixture.lua")
fixture.profile = profile
fixture.currentMap = 101
fixture.maps[101] = { mapID = 101, mapType = 3, parentMapID = 13 }
fixture.maps[102] = { mapID = 102, mapType = 3, parentMapID = 13 }
fixture.maps[103] = { mapID = 103, mapType = 4, parentMapID = 13 }
fixture.maps[110] = { mapID = 110, mapType = 4, parentMapID = 13 }
fixture.maps[111] = { mapID = 111, mapType = 6, parentMapID = 12 }
fixture.maps[112] = { mapID = 112, mapType = 4, parentMapID = 13 }
fixture.maps[113] = { mapID = 113, mapType = 3, parentMapID = 13 }
fixture.player = { x = 50, y = 50, instanceID = 7 }
local available, reads = true, 0
local origins = { [102] = 1000, [104] = 1000, [107] = 1000, [110] = 2000, [111] = 1000, [112] = 3000, [113] = 4000 }
local detected
C_Map.GetWorldPosFromMapPos = function(map, p)
    local world = (map == 104 or map == 107 or map == 113 or map == 116) and 8 or 7
    return world, { x = (origins[map] or 0) + p.x * 100, y = p.y * 100 }
end
C_Map.GetMapPosFromWorldPos = function(instance, p, hint)
    reads = reads + 1
    if not available or instance ~= 7 then return nil end
    local map = hint or detected or (p.x >= 1000 and 102 or 101)
    return map, { x = (p.x - (origins[map] or 0)) / 100, y = p.y / 100 }
end
local data = fixture:Load({ config = {
    IsolatedContinents = { [13] = true },
    MapTypeOverrides = { [110] = { mapType = 3 } },
    AccessMapAliases = { [111] = 102 },
} })
function APR:NewModule() return {} end
function APR:IsTransportStep() return false end
function APR:GetScenarioStepTarget() end
function APR:GetPlayerParentMapID() return fixture.currentMap end
function APR:GetContinent() return 13 end
function APR:Contains(list, value)
    for _, candidate in ipairs(list) do if candidate == value then return true end end
    return false
end
local routeMap = 101
function APR:GetCurrentRouteMapIDsAndName() return { routeMap }, routeMap end
dofile("APR-Core/utils/StepUtils.lua")
dofile("APR-Core/features/navigation/Navigation.lua")
local nav = APR.navigation
local step = { Done = { 1 }, Coord = { x = 50, y = 1050 } }
local coord, map = APR:GetStepCoord(step, 101)
assert(coord == step.Coord and map == 102, "World coordinates outside the guide map resolve to their actual zone")
local goal = assert(nav:GetDestination(step))
assert(goal.uiMapID == 102 and goal.x == 1050 and goal.y == 50 and goal.instanceID == 7)
assert(APR:GetStepZoneList(step, 101)[1] == 102, "Zone checks and navigation share the inferred destination")
assert(not data:CanWalk(data:NormalizeLocation({ x = 50, y = 50, instanceID = 7, uiMapID = 101 }), goal),
    "Inferring the target must not allow walking between disconnected islands")
assert(step.Zone == nil and step.Coord.mapID == nil, "Resolution never rewrites the guide")
local before = reads
for _ = 1, 100 do APR:GetStepCoord(step, 101) end
assert(reads == before, "An unchanged objective does not repeat map projections")
fixture.currentMap = 102
assert(select(2, APR:GetStepCoord(step, 101)) == 102, "The target is independent of the player's current zone")
assert(select(2, APR:GetStepCoord({ Coord = step.Coord, Zone = 101 }, 101)) == 101,
    "Explicit step zones remain authoritative even for overlapping or extended coordinates")
assert(select(2, APR:GetStepCoord({ Coord = { x = 50, y = 1050, mapID = 101 } }, 102)) == 101)
assert(select(2, APR:GetStepCoord({ Coord = { x = 50, y = 1050 } }, 103)) == 103,
    "Interior identities cannot be replaced by an overlapping outdoor projection")
assert(select(2, APR:GetStepCoord({ Coord = { x = 50, y = 50 } }, 101)) == 101)
available = false
local pending = { Coord = { x = 60, y = 1060 } }
assert(select(2, APR:GetStepCoord(pending, 101)) == 101, "Missing projection data retains the existing fallback")
available = true
assert(select(2, APR:GetStepCoord(pending, 101)) == 102, "Unavailable data is retried when it becomes readable")
local previousReads = reads
APR.navigationGeometryRevision = 1
assert(select(2, APR:GetStepCoord(pending, 101)) == 102 and reads > previousReads,
    "A geometry revision discards the cached inference")
local project = data.env.worldToMap
data.env.worldToMap = nil
local unsupported = { Coord = { x = 70, y = 1070 } }
assert(select(2, APR:GetStepCoord(unsupported, 101)) == 101, "Clients without projection support keep the fallback")
data.env.worldToMap = project
assert(select(2, APR:GetStepCoord(unsupported, 101)) == 102)
local secret = {}
function issecretvalue(value) return value == secret end
local beforeSecret = reads
assert(select(2, APR:GetStepCoord({ Coord = { x = secret, y = 1050 } }, 101)) == 101 and reads == beforeSecret,
    "Unreadable coordinates never reach native projection APIs")
issecretvalue = nil
step.Coord.y = 50
assert(select(2, APR:GetStepCoord(step, 101)) == 101, "A changed coordinate invalidates its inferred map")

-- A multi-zone guide starts at an outdoor hub with native dungeon artwork.
-- The client can expose the next island under an alternate continent.
do
    routeMap, fixture.currentMap = 110, 110
    local abroad = { Qpart = { [3] = { 1 } }, Coord = { x = 40, y = 1040 } }
    available = false
    assert(select(2, APR:GetStepCoord(abroad, routeMap)) == 110, "No unverified projection on loading")
    available = true
    local destination = assert(nav:GetDestination(abroad))
    assert(destination.uiMapID == (profile == "retail" and 102 or 110),
        "Only Retail reinterprets an outdoor hub and retries the unavailable projection")
    assert(destination.instanceID == 7 and destination.x == 1040 and destination.y == 40)
    assert(abroad.Zone == nil and abroad.Coord.mapID == nil)

    detected = 111
    local onward = { Waypoint = 3, Coord = { x = 35, y = 1035 } }
    assert(select(2, APR:GetStepCoord(onward, 101)) == (profile == "retail" and 102 or 101),
        "Only Retail resolves orphan artwork to its canonical outdoor zone")
    assert(select(2, APR:GetStepCoord(onward, routeMap)) == (profile == "retail" and 102 or 110))
    onward.Zone = 111
    assert(select(2, APR:GetStepCoord(onward, routeMap)) == 111, "An authored alternate map stays explicit")
    onward.Zone, onward.Coord.mapID = nil, 110
    assert(select(2, APR:GetStepCoord(onward, routeMap)) == 110, "An explicit coordinate overrides cached inference")

    detected, fixture.currentMap = 110, 102
    local back = { Done = { 3 }, Coord = { x = 25, y = 2025 } }
    assert(select(2, APR:GetStepCoord(back, 102)) == (profile == "retail" and 110 or 102),
        "An outdoor hub can also be the destination of a return journey")
    detected = 112
    assert(select(2, APR:GetStepCoord({ Coord = { x = 25, y = 3025 } }, 101)) == 101,
        "A genuine interior cannot become an inferred outdoor destination")
    detected = 113
    assert(select(2, APR:GetStepCoord({ Coord = { x = 25, y = 4025 } }, 101)) == 101,
        "A projected point cannot switch worlds even if its coordinates fit")
    detected, routeMap = nil, 101
end

-- A world point can project onto a floor or cave inside the destination
-- zone. Its artwork extends one side beyond the outdoor parent's bounds.
do
    fixture.currentMap = 101
    for _, child in ipairs({ 114, 115 }) do
        fixture.maps[child] = { mapID = child, mapType = child == 114 and 4 or 5, parentMapID = 102 }
        origins[child], detected = 1050, child
        local edge = { Coord = { x = 25, y = 1100 } }
        assert(select(2, APR:GetStepCoord(edge, 101)) == (profile == "retail" and 102 or 101),
            "Retail can infer the outdoor parent at its inclusive boundary")
        edge.Zone = child
        assert(select(2, APR:GetStepCoord(edge, 101)) == child, "An authored submap wins over the inferred parent")
        assert(select(2, APR:GetStepCoord({ Coord = { x = 25, y = 1101 } }, 101)) == 101,
            "A point inside the child but outside the parent cannot identify the destination")
    end
    fixture.maps[116] = { mapID = 116, mapType = 4, parentMapID = 102 }
    origins[116], detected = 1050, 116
    assert(select(2, APR:GetStepCoord({ Coord = { x = 25, y = 1075 } }, 101)) == 101,
        "Another world's interior cannot select the outdoor parent even where both projections fit")
    fixture.currentMap, detected = 102, nil
end

-- A starting guide uses its parent zone for selection. Its instance can
-- overlap an unrelated outdoor zone in the parent's coordinate system.
fixture.maps[104] = { mapID = 104, mapType = 6, parentMapID = 101 }
fixture.maps[107] = { mapID = 107, mapType = 4, parentMapID = 101 }
data:GetConfig().MapRemaps = {
    [101] = {
        { instanceID = 8, mapID = 104, minX = 1020, maxX = 1060, minY = 30, maxY = 60 },
        { instanceID = 8, mapID = 105, minX = 1040, maxX = 1060, minY = 30, maxY = 60 },
        { instanceID = 8, mapID = 106, minX = 2000, maxX = 2100, minY = 30, maxY = 60 },
        { instanceID = 8, mapID = 107, minX = 1070, maxX = 1090, minY = 30, maxY = 60, observedOnly = true },
    },
}
local observed
function APR:GetNavigationPlayerContext() return observed end
local objective = { PickUp = { 2 }, Coord = { x = 30, y = 1060 } }
assert(select(2, APR:GetStepCoord(objective, 101)) == 102)
observed = { instanceID = 8, uiMapID = 104 }
if profile == "retail" then
    local destination = assert(nav:GetDestination(objective))
    assert(destination.uiMapID == 104 and destination.instanceID == 8,
        "A known instance takes precedence over a cached outdoor projection")
    assert(destination.x == 1060 and destination.y == 30 and objective.Coord.mapID == nil)
    local otherZone = { Zone = 102, Coord = objective.Coord }
    assert(select(2, APR:GetStepCoord(otherZone, 101)) == 102,
        "A guide-level instance remap cannot override a different authored zone")
    local alternatives = { Zones = { 101, 102 }, Coord = objective.Coord }
    local zones = APR:GetStepZoneList(alternatives, 101)
    assert(#zones == 2 and zones[1] == 101 and zones[2] == 102, "An instance cannot collapse explicit alternatives")
    objective.Zone = 101
    observed.uiMapID = 101
    assert(APR:GetStepZoneList(objective, 101)[1] == 104 and objective.Zone == 101,
        "The parent can still be displayed on entry")
    observed.uiMapID = 105
    assert(APR:GetStepZoneList(objective, 101)[1] == 105, "The native floor wins when artwork overlaps")
    observed.uiMapID = 106
    assert(APR:GetStepZoneList(objective, 101)[1] == 104, "The next floor remains in the instance during transition")
    observed.uiMapID = 101
    objective.Coord.y = 1061
    assert(select(2, APR:GetStepCoord(objective, 101)) == 101, "Outside the verified footprint")
    objective.Coord.y = 1060
    objective.Coord.instanceID = 7
    assert(nav:GetDestination(objective).instanceID == 7, "An explicit world wins")
    objective.Coord.instanceID, objective.Coord.mapID = nil, 102
    assert(select(2, APR:GetStepCoord(objective, 101)) == 102, "An explicit coordinate map wins")
    objective.Coord.mapID, observed.uiMapID = nil, 103
    assert(select(2, APR:GetStepCoord(objective, 101)) == 101, "An unrelated interior cannot select the phase")
    observed.uiMapID, observed.instanceID = 104, 7
    assert(nav:GetDestination(objective).instanceID == 7, "Leaving the instance restores the outdoor world immediately")
    assert(select(2, APR:GetStepCoord(objective, 101)) == 101,
        "A matching footprint without its instance cannot replace the authored zone")
    objective.Zone = nil
end
assert(select(2, APR:GetStepCoord(objective, 101)) == 102, "No phase leaks into other worlds or clients")

if profile == "retail" then
    local stacked = { Zone = 101, Coord = { x = 40, y = 1080 } }
    observed = { instanceID = 8, uiMapID = 101 }
    assert(APR:GetStepZoneList(stacked, 101)[1] == 101, "A parent alone cannot prove an observed-only floor")
    assert(data:GetFallbackMapForInstance(8, 1080, 40) == nil, "A missing native map cannot prove that floor either")
    observed.uiMapID = 107
    assert(APR:GetStepZoneList(stacked, 101)[1] == 107, "The native map confirms an observed-only floor")
    observed.uiMapID = 104
    assert(APR:GetStepZoneList(stacked, 101)[1] == 101, "Observing a sibling revokes the previous floor")
end
end
print("Implicit destinations: cross-zone guides, explicit boundaries, caching and missing-data recovery passed")
