-- Authored marker pools follow visible slots, not every step ever displayed.
-- Bursts use the existing map animation while direct refreshes remain immediate.
local fixture = dofile("tests/lua/map_pin_performance_test.lua")
local env, profile, map = fixture.env, fixture.profile, APR.map
profile.mapshowNextStepsSize, profile.minimapshowNextStepsSize = 18, 18
profile.mapshowNextStepsColor, profile.minimapshowNextStepsColor = { 1, 1, 1 }, { 1, 1, 1 }
profile.showMiniMapLineColor, profile.showMapLineColor = { 1, 1, 1 }, { 1, 1, 1 }
profile.showMiniMapLineThickness, profile.showMapLineThickness = 2, 2
profile.showMiniMapLine, profile.showMapLine = false, false
map.pinlist, map.minimapPinlist = {}, {}
local created = 0
function map:CreatePin(...)
    created = created + 1
    return fixture.createPin(self, ...)
end
function APR:GetStepCoord(step) return step.Coord end
function APR:GetStepString(step) return "Instruction " .. step.id end
function APR:AddStepTooltipDetails() return false end
function APR:GetStepQuestIDs() return {} end
local tooltip
function APR:AddTooltipLine(frame, text)
    assert(frame ~= GameTooltip, "Map labels belong to APR's tooltip")
    tooltip = text
end
local function count(values)
    local total = 0
    for _ in pairs(values) do
        total = total + 1
    end
    return total
end
local event = map.eventFrame.scripts.OnEvent
event(nil, "QUEST_LOG_UPDATE")
assert(
    created == 7 and not map.pendingPinRefresh,
    "Before map initialization, event refreshes retain their immediate fallback"
)
for index = 4, 203 do
    APRData.player.route = index
    map:AddMapPins()
end
MAP_LIFECYCLE_PIN_ALLOCATIONS = created
assert(
    created == 7 and count(map.pinlist) == 5 and count(map.minimapPinlist) == 2,
    "Advancing 200 steps must retain only the configured five world and two minimap markers"
)
local first = fixture.worldPins()[1]
assert(first.step.id == 203 and first.stepIndex == 202 and tostring(first.text:GetText()) == "202")
-- World map task pins own Blizzard's tooltip. A late leave, even from a pin
-- that never showed a label, must not start native widget teardown.
local task = {}
GameTooltip:SetOwner(task)
GameTooltip:Show()
local nativeHides = GameTooltip.hideCount
first.scripts.OnLeave(first)
assert(GameTooltip:IsShown() and GameTooltip.hideCount == nativeHides, "The task tooltip is still visible")
first.scripts.OnEnter(first)
assert(tooltip == "202 - Instruction 203", "A reused marker tooltip observes the latest step and filtered numbering")

local private = APR.gameTooltip
assert(private ~= GameTooltip and private:GetOwner() == first and private:IsShown())
local second = fixture.worldPins()[2]
second.scripts.OnEnter(second)
first.scripts.OnLeave(first)
assert(private:IsShown() and private:GetOwner() == second, "A stale leave preserves the newer pin's tooltip")
second.scripts.OnLeave(second)
assert(not private:IsShown())
APR:HideGameTooltip()
assert(GameTooltip:GetOwner() == task and GameTooltip:IsShown() and GameTooltip.hideCount == nativeHides)

profile.mapshowNextStepsCount, profile.minimapshowNextStepsCount = 2, 1
map:ToggleMapPins()
assert(#fixture.worldPins() == 2 and #fixture.miniPins() == 1 and created == 7)
profile.mapshowNextStepsCount, profile.minimapshowNextStepsCount = 8, 4
map:ToggleMapPins()
assert(
    #fixture.worldPins() == 8 and #fixture.miniPins() == 4 and created == 12,
    "Only increasing the simultaneous display limit grows the retained marker pool"
)

local getSteps = APR.GetRouteSteps
local other = { { id = 90000, Coord = { x = 10, y = 20 } } }
APR.RouteQuestStepList.other, APRData.player.other = other, 1
function APR:GetRouteSteps(key) return key == "other" and other or getSteps(self, key) end
APR.ActiveRoute = "other"
map:AddMapPins()
assert(
    created == 12 and #fixture.worldPins() == 1 and fixture.worldPins()[1].step.id == 90000,
    "Changing routes rebinds existing slots instead of retaining another route's frames"
)
APR.ActiveRoute = "route"

function env.methods:CreateAnimationGroup() return env.widget() end
function env.methods:CreateAnimation() return env.widget() end
function env.methods:Play() self.playing = true end
function env.methods:Stop() self.playing = false end
function Minimap:GetZoom() return 0 end
function GetCVar() return "0" end
function GetMinimapShape() return "ROUND" end
local timers = {}
C_Timer = { NewTimer = function(_, callback)
    local timer = { callback = callback, Cancel = function(self) self.cancelled = true end }
    timers[#timers + 1] = timer
    return timer
end }
map:OnInit()
local addPins = map.AddMapPins
local function tick()
    local queued = timers
    timers = {}
    for _, timer in ipairs(queued) do if not timer.cancelled then timer.callback() end end
    if map.linesActive then map.stepLines.scripts.OnLoop() end
end
local rebuilds = 0
function map:AddMapPins(...)
    rebuilds = rebuilds + 1
    return addPins(self, ...)
end
for _ = 1, 100 do
    event(nil, "QUEST_LOG_UPDATE")
    map.messages.APR_MAP_UPDATE()
end
assert(rebuilds == 0 and map.pendingPinRefresh, "Quest and addon-message bursts perform no inline marker rebuild")
APRData.player.route = 450
tick()
assert(
    rebuilds == 1 and not map.pendingPinRefresh and fixture.worldPins()[1].step.id == 450,
    "One existing animation pass publishes the final route state for the whole burst"
)
tick()
assert(rebuilds == 1, "No extra marker rebuild remains when the map is unchanged")
map.messages.APR_MAP_UPDATE()
map:ToggleMapPins()
assert(rebuilds == 2 and not map.pendingPinRefresh)
tick()
assert(rebuilds == 2, "An explicit refresh consumes its pending burst without a later duplicate")
WorldMapFrame:SetWidth(WorldMapFrame:GetWidth() + 50)
WorldMapFrame.scripts.OnSizeChanged(WorldMapFrame)
tick()
assert(rebuilds == 3, "Geometry changes still rebuild immediately on the existing map cadence")
map.messages.APR_MAP_UPDATE()
profile.enableAddon = false
event(nil, "QUEST_LOG_UPDATE")
assert(not map.pendingPinRefresh and #fixture.worldPins() == 0 and #fixture.miniPins() == 0)
profile.enableAddon = true
map.messages.APR_MAP_UPDATE()
tick()
assert(rebuilds == 4 and #fixture.worldPins() == 8 and #fixture.miniPins() == 4)
assert(created == 12, "Event bursts and lifecycle changes cannot grow warmed marker pools")

local routePreview = {}
APR.navigationPreview = {
    routeCache = routePreview,
    GetPoints = function() return {} end,
    GetMapInstance = function() return 1 end,
    ProjectPoint = function() return .5, .5 end,
}
map.messages.APR_MAP_UPDATE("APR_MAP_UPDATE", "guidance")
tick()
assert(APR.navigationPreview.routeCache == routePreview, "A planner publication reuses the authored preview")
map.messages.APR_MAP_UPDATE("APR_MAP_UPDATE", "guidance")
event(nil, "QUEST_LOG_UPDATE")
map.messages.APR_MAP_UPDATE("APR_MAP_UPDATE", "guidance")
tick()
assert(not APR.navigationPreview.routeCache, "A quest change in the same frame still invalidates authored geometry")

APR.ActiveRoute = nil
profile.mapshowNextSteps, profile.minimapshowNextSteps = false, false
function env.methods:RegisterForClicks(...) self.registeredClicks = { ... } end
local waypoint = {
    kind = "map_waypoint",
    generated = true,
    Coord = {x = 800, y = 900},
    label = "Selected destination",
    instruction = "Walk to destination",
}
APR.Services = {active = {step = {_mapWaypoint = true}}, Cancel = function(self)
    self.active, waypoint = nil, nil
end}
APR.navigationPreview = {
    GetPoints = function() return waypoint and {waypoint} or {} end,
    ProjectPoint = function() return 0.8, 0.9 end,
}
map:AddMapPins()
assert(#fixture.worldPins() == 1 and #fixture.miniPins() == 1)
local waypointPin = fixture.worldPins()[1]
assert(waypointPin.registeredClicks[1] == "RightButtonUp" and waypointPin.registeredClicks[2] == "LeftButtonUp"
    and waypointPin.guidancePoint == waypoint)
for _, pin in ipairs({ waypointPin, fixture.miniPins()[1] }) do
    pin.scripts.OnEnter(pin)
    assert(private:IsShown() and tooltip == "Selected destination")
    pin.scripts.OnLeave(pin)
end
waypoint.label = nil
waypointPin.scripts.OnEnter(waypointPin)
assert(private:IsShown() and tooltip == "Walk to destination")
waypointPin.scripts.OnLeave(waypointPin)
waypoint.instruction = nil
for _, pin in ipairs({ waypointPin, fixture.miniPins()[1] }) do
    tooltip = nil
    pin.scripts.OnEnter(pin)
    assert(not private:IsShown() and tooltip == nil, "An unlabeled navigation pin has no tooltip")
    pin.scripts.OnLeave(pin)
end
assert(GameTooltip:GetOwner() == task and GameTooltip.hideCount == nativeHides, "No native widget cleanup")
waypointPin.scripts.OnClick(waypointPin, "LeftButton")
assert(waypoint, "A regular left click leaves the manual pin in place")
local destination, activeDetour = waypoint, APR.Services.active
waypointPin.scripts.OnClick(waypointPin, "RightButton")
assert(not waypoint, "Right click still cancels the detour")
waypoint, APR.Services.active = destination, activeDetour
function IsControlKeyDown() return true end
waypointPin.scripts.OnClick(waypointPin, "LeftButton")
map:AddMapPins()
assert(not waypoint and #fixture.worldPins() == 0 and #fixture.miniPins() == 0,
    "Control-click, the native removal gesture, clears the APR pin from both surfaces")

-- A single guidance slot may represent transport, then different service destinations.
profile.mapshowNextSteps, profile.minimapshowNextSteps = true, true
profile.mapshowNextStepsColor, profile.minimapshowNextStepsColor = { 0, 1, 0 }, { 0, 1, 0 }
function env.methods:SetTexture(texture) self.texture = texture end
function env.methods:SetVertexColor(r, g, b) self.r, self.g, self.b = r, g, b end
function env.methods:CreateTexture(_, layer, _, sublevel)
    local region = env.widget(self)
    region.layer, region.sublevel = layer, sublevel or 0
    return region
end
waypoint = { generated = true, kind = "taxi", Coord = destination.Coord }
map:AddMapPins()
local worldPin, miniPin = fixture.worldPins()[1], fixture.miniPins()[1]
for _, pin in ipairs({ worldPin, miniPin }) do
    assert(pin.guidanceIcon.texture == 136456 and pin.icon.g == 1 and pin.icon.r == 0)
end
waypoint = { generated = true, kind = "objective", step = { serviceType = "repair" }, Coord = destination.Coord }
map:AddMapPins()
for _, pin in ipairs({ worldPin, miniPin }) do
    assert(pin.icon.r == 0 and pin.icon.g == 1 and pin.icon.b == 0, "A reused destination recovers its green base")
    assert(pin.guidanceIcon.texture == 136465 and pin.guidanceIcon:GetPoint() == "CENTER")
    assert(pin.guidanceIcon.layer == pin.icon.layer and pin.guidanceIcon.sublevel > pin.icon.sublevel)
    assert(pin.guidanceIcon:GetWidth() < pin:GetWidth(), "The centered service glyph leaves the base visible")
end
profile.mapshowNextStepsSize = 32
function APR:ApplyTextStyle() end
map:UpdateMapIconsStyle()
assert(worldPin.guidanceIcon:GetWidth() > miniPin.guidanceIcon:GetWidth() and worldPin.guidanceIcon:GetWidth() < 32)
waypoint.step.serviceType = "mailbox"
map:AddMapPins()
assert(worldPin.guidanceIcon.texture == 136459 and miniPin.guidanceIcon.texture == 136459)
for _, example in ipairs({
    { "boat", nil, "boat" },
    { "zeppelin", nil, "zeppelin" },
    { "tram", nil, "tram" },
    { "elevator", nil, "lift" },
    { "crossing", "bridge", "bridge" },
    { "crossing", "unknown", "signpost" },
}) do
    waypoint = { generated = true, kind = example[1], passageKind = example[2], Coord = destination.Coord }
    map:AddMapPins()
    local file = "navigation-" .. example[3] .. ".tga"
    assert(worldPin.guidanceIcon.texture:sub(-#file) == file
        and miniPin.guidanceIcon.texture == worldPin.guidanceIcon.texture)
end
waypoint = { generated = true, kind = "walk", Coord = destination.Coord }
map:AddMapPins()
assert(worldPin.guidanceIcon.texture == nil and miniPin.guidanceIcon.texture == nil,
    "An intermediate point reusing the destination slot clears its service glyph on both maps")
print(
    "Map pins: bounded pools across 200 steps, live tooltips/numbering, one burst rebuild, resize, disable and immediate refresh passed"
)
