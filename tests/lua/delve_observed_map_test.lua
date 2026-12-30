local f = dofile("tests/lua/navigation_fixture.lua")
f.profile = "retail"
local data = f:Load({ entrances = {
    { id = "door", kind = "delve", reviewStatus = "confirmed", instanceID = 900,
        interiorMapIDs = { 301, 302 }, exterior = { uiMapID = 2395, instanceID = 0, x = 100, y = 200 } },
    { id = "second-door", kind = "delve", reviewStatus = "confirmed", instanceID = 900,
        interiorMapIDs = { 301, 302 }, exterior = { uiMapID = 2395, instanceID = 0, x = 130, y = 240 } },
    { id = "other", kind = "delve", reviewStatus = "confirmed", instanceID = 901,
        interiorMapIDs = { 303 }, exterior = { uiMapID = 2395, instanceID = 0, x = 110, y = 200 } },
} })
dofile("APR-Core/features/questing/DelveRoutes.lua")
dofile("APR-Core/utils/StepUtils.lua")

local function point()
    return { Waypoint = 1, Coord = { x = 14, y = 27 }, Zone = 2395, InstanceQuest = true }
end
local waypoint, objective, preview, different = point(), point(), point(), point()
objective.Waypoint, objective.Scenario = nil, { scenarioID = 41 }
local steps = { objective, waypoint }
local active = { delve = {}, mapID = 301, scenarios = {
    { scenarioID = 41, steps = steps }, { scenarioID = 42, steps = { different } },
} }
APR.ActiveRoute = "active"
APR.RouteQuestStepList = {
    active = active,
    preview = { delve = {}, mapID = 301, scenarios = { { scenarioID = 41, steps = { preview } } } },
}
function APR:GetRouteData(key) return self.RouteQuestStepList[key] end
function APR:GetRouteSteps() return steps end
function APR:FindDelveRoutesForContext() error("Coordinate reads must not discover other guides") end
local observed = { isInstance = true, instanceID = 900, mapSource = "native", uiMapID = 301 }
local scenario, reads = 41, 0
function APR:GetNavigationPlayerContext() return observed end
C_ScenarioInfo = { GetScenarioInfo = function()
    reads = reads + 1
    return { scenarioID = scenario }
end }
local function resolve(step) return APR:GetObservedScenarioMap(step, step.Zone) end
local runtime = assert(APR:GetStep(2))
assert(runtime ~= waypoint and resolve(runtime) == 301 and resolve(objective) == 301)
observed.uiMapID = 302
assert(resolve(runtime) == 302 and resolve(waypoint) == 302)
assert(runtime.Zone == 2395 and waypoint.Zone == 2395 and not runtime.Coord.mapID)
local previous = reads
for _ = 1, 50 do assert(not resolve(preview)) end
assert(reads == previous and not resolve(different))
scenario = 42
assert(not resolve(runtime) and resolve(different) == 302)
scenario = nil
assert(not resolve(different), "Retained identity is insufficient during a transition")
scenario = 41
objective.Scenario.scenarioID = 42
assert(not resolve(objective))
objective.Scenario.scenarioID = 41
function APR:CanAccessValue(value) return value ~= 41 end
assert(not resolve(objective))
APR.CanAccessValue = nil
for _, action in ipairs({ "EnterScenario", "LeaveScenario", "EnterInstance", "LeaveInstance" }) do
    runtime[action] = { mapID = 301 }
    assert(not resolve(runtime))
    runtime[action] = nil
end
assert(not APR:GetObservedDelveMap(runtime, 301), "An explicit interior floor stays authoritative")
observed.uiMapID = 2395
assert(not resolve(waypoint))
observed.uiMapID = 302
observed.instanceID = 901
assert(not resolve(waypoint))
observed.uiMapID = 303
assert(not resolve(waypoint), "A different delve cannot borrow the same scenario")
observed.uiMapID, observed.instanceID = 302, 900
observed.mapSource = "catalogue"
assert(not resolve(waypoint))
observed.mapSource, observed.isInstance = "native", false
assert(not resolve(waypoint))
observed.isInstance = true
local entrances = data:GetEntranceDefinitionsForMap(302)
for _, entrance in ipairs(entrances) do entrance.reviewStatus = "candidate" end
assert(not resolve(waypoint))
for _, entrance in ipairs(entrances) do entrance.reviewStatus = "confirmed" end
assert(resolve(waypoint) == 302)
active.mapID = 0
assert(resolve(waypoint) == 302, "A live matched scenario can identify a guide without a declared map")
active.mapID = 301
steps[2] = point()
assert(not resolve(runtime) and resolve(steps[2]) == 302, "Same-size edits invalidate cached membership")
data.profile = "forever"
assert(not resolve(steps[2]))

-- A campaign may keep its outside zone across a scenario and its floors.
data.profile, APR.ActiveRoute = "retail", "campaign"
APR.RouteQuestStepList.campaign = { steps = {} }
dofile("APR-Core/features/navigation/adapter/NavigationEntrances.lua")
function APR:GetContinent() return 13 end
function APR:GetPlayerParentMapID() return f.currentMap end
function APR:Contains(list, value)
    for _, candidate in ipairs(list) do if candidate == value then return true end end
    return false
end
local campaign = { DoScenario = { mapID = 301, questID = 44 }, InstanceQuest = true,
    Zone = 2395, Coord = { x = 17, y = 28 } }
f.currentMap, observed.uiMapID = 302, 302
assert(resolve(campaign) == 302 and not resolve(waypoint))
local coord, map = APR:GetStepCoord(campaign, 2395)
assert(coord == campaign.Coord and map == 302 and campaign.Zone == 2395)
observed.instanceID = 901
assert(not resolve(campaign))
observed.instanceID = 900
campaign.Zone = 301
assert(not resolve(campaign), "The declared interior floor wins")
campaign.Zone = 2395
campaign.Coord = { x = 240, y = 130 }
assert(not resolve(campaign), "A secondary exterior entrance must not be interpreted on a dungeon floor")
campaign.Coord = { x = 17, y = 28 }
f.currentMap, observed.uiMapID, observed.isInstance = 2395, 2395, false
coord, map = APR:GetStepCoord(campaign, 2395)
assert(map == 2395 and coord ~= campaign.Coord and coord.instanceID == 0,
    "Leaving restores exterior entrance guidance")
local baseline = reads
for _ = 1, 50 do assert(not resolve(waypoint)) end
assert(reads == baseline, "Ordinary steps avoid scenario queries")
