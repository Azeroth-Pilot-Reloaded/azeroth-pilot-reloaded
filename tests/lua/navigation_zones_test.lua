local fixture = dofile("tests/lua/navigation_fixture.lua")
fixture:Load()
dofile("APR-Core/utils/Utils.lua")
APR.Debug = function() end
dofile("APR-Core/utils/NavigationZones.lua")
local function point(map, x) return { uiMapID = map, instanceID = 0, x = x or 100, y = 200 } end
fixture.currentMap = 2395
local ready, reason = APR:CheckNavigationZoneReady(point(2393, 101), { playerPosition = point(2395) })
assert(ready and reason == "nearby_connected", "Nested cities connect symmetrically without a transport")
fixture.currentMap = 2393
APR:InvalidatePlayerZoneCache()
assert(APR:CheckNavigationZoneReady(point(2395), { playerPosition = point(2393) }))
fixture.currentMap = 2395
APR:InvalidatePlayerZoneCache()
ready, reason = APR:CheckNavigationZoneReady(point(2413, 101), { playerPosition = point(2395) })
assert(not ready and reason == "required_crossing", "Harandar isolation precedes geography and proximity")
local config = APR.NavigationData:GetConfig()
config.IsolatedAreas[2395] = "parent-access"
config.IsolatedAreas[2393] = "child-access"
ready, reason = APR:CheckNavigationZoneReady(point(2393, 101), { playerPosition = point(2395) })
assert(not ready and reason == "required_crossing", "Matching parent ancestry cannot bypass a child restriction")
config.IsolatedAreas[2395], config.IsolatedAreas[2393] = nil, nil
fixture.maps[8001] = { mapID = 8001, parentMapID = 2395, mapType = 5 }
fixture.currentMap = 8001
APR:InvalidatePlayerZoneCache()
assert(
    APR:CheckNavigationZoneReady(point(2395), { playerPosition = point(8001) }),
    "Child caves/buildings share their accessible parent"
)
fixture.currentMap = 2395
APR:InvalidatePlayerZoneCache()
fixture.maps[8002] = { mapID = 8002, parentMapID = 13, mapType = 3 }
assert(APR:CheckNavigationZoneReady(point(8002, 2099), { playerPosition = point(2395), threshold = 2000 }))
assert(not APR:CheckNavigationZoneReady(point(8002, 2100), { playerPosition = point(2395), threshold = 2000 }))
local other = point(2395)
other.instanceID = 1
ready, reason = APR:CheckNavigationZoneReady(other, { playerPosition = point(2395) })
assert(not ready and reason == "different_instance")
fixture.maps[9001] = { mapID = 9001, parentMapID = 9001, mapType = 3 }
assert(APR.NavigationData:GetPositionRegion(point(9001)) == nil, "Cyclic map parents fail closed")
assert(
    APR:GetPlayerParentMapID() == 2395 and APR:GetContinent(2393) == 13,
    "Geographic helper contracts remain usable by prefabs, previews and corpse navigation"
)
fixture.time = fixture.time + 1
assert(APR:GetZoneDetectionReport().playerCurrent == 2395)

-- A localized area observation can resolve overlapping UI maps when the
-- client has no altitude. Missing names or a known height keep the native map.
config.ObservedAreaMaps = { [8002] = { [70001] = 2395 } }
fixture.currentMap = 8002
fixture.player = point(8002)
local zone, subzone
function GetZoneText() return zone end
function GetSubZoneText() return subzone end
assert(APR:GetNavigationPlayerPosition().uiMapID == 8002)
subzone = C_Map.GetAreaInfo(70001)
assert(APR:GetNavigationPlayerPosition().uiMapID == 2395)
zone, subzone = subzone, ""
assert(APR:GetNavigationPlayerPosition().uiMapID == 2395)
fixture.player.z = 20
assert(APR:GetNavigationPlayerPosition().uiMapID == 8002)

-- A dedicated minimap must be a child of the observed map, project into
-- the same world, and agree with the live position during a transition.
fixture.player.z, zone, subzone = nil, nil, nil
local mini, title = 8003, nil
fixture.maps[8003] = {mapID = 8003, parentMapID = 8002, mapType = 5}
C_Minimap = {GetUiMapID = function() return mini end}
function GetMinimapZoneText() return title end
local projected = {x = .01, y = .02}
function C_Map.GetPlayerMapPosition() return projected end
local child = APR:GetNavigationPlayerPosition()
assert(child.uiMapID == 8003 and child.z == nil, "A minimap ID alone is not an altitude")
projected.x = .011
assert(APR:GetNavigationPlayerPosition().uiMapID == 8002)
projected.x = .01
fixture.player.instanceID = 1
assert(APR:GetNavigationPlayerPosition().uiMapID == 8002)
fixture.player.instanceID = 0
mini = 8001
assert(APR:GetNavigationPlayerPosition().uiMapID == 8002)
mini = 8002
title = C_Map.GetAreaInfo(70001)
assert(APR:GetNavigationPlayerPosition().uiMapID == 2395)
local report = APR:GetZoneDetectionReport()
assert(report.minimapMapID == 8002 and report.minimapZone == title)
subzone, title = "Other room", C_Map.GetAreaInfo(70002)
config.ObservedAreaFloors = { [8002] = { {
    instanceID = 0, areaID = 70002, useMinimap = true, z = -12, indoors = true,
    minX = 95, maxX = 105, minY = 195, maxY = 205,
} } }
assert(APR:GetNavigationPlayerPosition().z == nil, "The same location on the roof is outdoors")
function IsIndoors() return true end
assert(APR:GetNavigationPlayerPosition().z == -12)
fixture.player.x = 106
assert(APR:GetNavigationPlayerPosition().z == nil)
fixture.player.x, fixture.player.z = 100, 25
assert(APR:GetNavigationPlayerPosition().z == 25)
fixture.player.z = nil
local access = APR.CanAccessValue
mini = 8003
function APR:CanAccessValue(value) return value ~= title and value ~= mini end
assert(APR:GetNavigationPlayerPosition().z == nil)
report = APR:GetZoneDetectionReport()
assert(report.minimapZone == nil and report.minimapMapID == nil)
APR.CanAccessValue = access

print(
    "Navigation zones: hierarchy, exact thresholds, world identity, restrictions-first semantics, cycles and geographic compatibility passed"
)
