local env = dofile("tests/lua/route_ui_test_env.lua")
WorldMapFrame, Minimap = env.widget(), env.widget()
function WorldMapFrame:GetCanvas() return self end
function WorldMapFrame:GetMapID() return 1 end
local worldPins, miniPins = {}, {}
local worldAdds, worldRemovals = 0, 0
local pins = {
    RemoveAllWorldMapIcons = function() worldRemovals = worldRemovals + 1; worldPins = {} end,
    RemoveAllMinimapIcons = function() miniPins = {} end,
    AddWorldMapIconMap = function(_, _, pin, _, x)
        worldAdds = worldAdds + 1
        pin.worldX = x
        worldPins[#worldPins + 1] = pin
    end,
    AddMinimapIconMap = function(_, _, pin, _, x)
        pin.miniX = x
        miniPins[#miniPins + 1] = pin
    end,
}
local originalLibStub = LibStub
function LibStub(name, ...)
    if name == "HereBeDragons-Pins-2.0" then return pins end
    return originalLibStub(name, ...)
end
function APR:NewModule()
    return { messages = {}, RegisterMessage = function(self, message, callback) self.messages[message] = callback end }
end
C_Map = { GetBestMapForUnit = function() return 1 end, GetPlayerMapPosition = function() return {} end }
local steps = {}
for i = 1, 10000 do
    steps[i] = { Coord = { x = i, y = i }, id = i }
end
APR.ActiveRoute, APR.PlayerID = "route", "player"
APRData = { player = { route = 4 } }
APR.RouteQuestStepList = { route = steps }
local profile = APR.settings.profile
profile.enableAddon, profile.mapshowNextSteps, profile.minimapshowNextSteps = true, true, true
profile.mapshowNextStepsCount, profile.minimapshowNextStepsCount = 5, 2
function APR:CheckIsInRouteZone() return true end
function APR:GetPlayerParentMapID() return 1 end
function APR:GetRouteSteps() return steps end
function APR:GetPlayerMapPos() return 0.5, 0.5 end
local filters, coords = 0, 0
function APR:StepFilterQoL(step)
    filters = filters + 1
    return step.id ~= 2
end
function APR:GetStepCoord(step)
    coords = coords + 1
    assert(step.id >= 4 and step.id <= 9, "Resolve coordinates only in the visible window")
    return step.Coord
end
dofile("APR-Core/features/navigation/Map.lua")
local createPin = APR.map.CreatePin
function APR.map:CreatePin()
    return { text = { SetText = function() end }, Hide = function() end, ClearAllPoints = function() end }
end
APR.map:AddMapPins()
assert(filters == 9 and coords == 6, "A 10,000-step route must not trigger 10,000 coordinate/filter evaluations")
assert(#worldPins == 5 and #miniPins == 2)
assert(worldPins[1].stepIndex == 3 and worldPins[1].step.id == 4, "Filtered numbering stays ordered")
local adds, removals = worldAdds, worldRemovals
for _ = 1, 100 do APR.map:AddMapPins() end
assert(worldAdds == adds and worldRemovals == removals,
    "Repeated guidance updates never touch the shared world pin provider for unchanged positions")
assert(#worldPins == 5 and #miniPins == 2, "Refreshing retains the correct displayed counts")
WorldMapFrame:Hide()
APR.map:AddMapPins()
assert(#worldPins == 0 and #miniPins == 2)
adds, removals = worldAdds, worldRemovals
local beforeCoords = coords
local progressX, nativeProjection = 0, APR.GetPlayerMapPos
function APR:GetPlayerMapPos() return progressX, .5 end
for i = 1, 100 do
    progressX = i / 125
    APR.map:AddMapPins()
end
assert(worldAdds == adds and worldRemovals == removals and coords - beforeCoords <= 300 and miniPins[1].miniX == .8,
    "With the map closed, only the minimap window is resolved and no world provider is called")
profile.minimapshowNextSteps = false
beforeCoords = coords
APR.map:AddMapPins()
assert(coords == beforeCoords and #miniPins == 0, "Hidden world-only markers need no route scan")
WorldMapFrame:Show()
profile.minimapshowNextSteps = true
APR.map:AddMapPins()
assert(#worldPins == 5 and #miniPins == 2 and worldPins[1].worldX == .8, "Opening the map publishes the latest markers")
APR.GetPlayerMapPos = nativeProjection
print("Map pins: bounded coordinate work, ordered filtered numbering and display limits passed")
return {
    env = env,
    profile = profile,
    createPin = createPin,
    worldPins = function() return worldPins end,
    miniPins = function() return miniPins end,
}
