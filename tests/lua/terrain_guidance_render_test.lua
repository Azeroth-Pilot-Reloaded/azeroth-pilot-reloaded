-- Real arrow and both map renderers consume the same remaining terrain bends.
local env = dofile("tests/lua/route_ui_test_env.lua")
dofile("tests/lua/localization_test_env.lua")
local px, py, now = 0, 0, 10
function UnitPosition() return py, px, 0, 0 end
function GetPlayerFacing() return 0 end
function GetTime() return now end
function UnitIsDeadOrGhost() return false end
function UnitOnTaxi() return false end
function GetMoney() return 0 end
function GetCVar() return "0" end
function GetMinimapShape() return "ROUND" end
function IsIndoors() return false end
C_Map = {GetBestMapForUnit = function() return 1 end,
    GetPlayerMapPosition = function() return {x=px/1000,y=py/1000} end}
C_Minimap = {GetViewRadius = function() return 1000 end}
local authored = {PickUp = {101}, Range = 3, Zone = 1, Coord = {x = 0, y = 10, instanceID = 0}}
APR.ActiveRoute, APR.PlayerID = "r", "p"
APR.RouteQuestStepList, APRData = {r = {steps = {authored}, mapID = 1}}, {p = {r = 1}}
function APR:GetGameVersion() return "forever" end
function APR:GetCurrentStep() return authored, 1, self.RouteQuestStepList.r.steps end
function APR:GetRouteSteps() return {authored} end
function APR:GetStepCoord(step) return step.Coord, 1 end
function APR:GetPlayerParentMapID() return 1 end
function APR:GetCurrentRouteMapIDsAndName() return {1}, 1 end
function APR:GetPlayerMapPos(_, y, x) return x/1000, y/1000 end
function APR:IsPetBattleActive() return false end
function APR:IsInstanceWithUI() return true end
function APR:IsStepContextCurrent() return true end
APR.NavigationData = {GetMapWorldInstanceID = function() return 0 end,
    CanWalk = function() return true end, IsSameAccessRegion = function() return true end}
APR.currentStep = {AddQuestSteps = function() end}
local createFrame, navigationFrame = CreateFrame
function CreateFrame(...)
    navigationFrame = createFrame(...)
    return navigationFrame
end
dofile("APR-Core/features/navigation/Navigation.lua")
CreateFrame = createFrame
dofile("APR-Core/features/navigation/Preview.lua")
dofile("APR-Core/features/navigation/Arrow.lua")
local nav = APR.navigation
local path = {{x=0,y=0,z=0,instanceID=0,uiMapID=1}, {x=0,y=40,z=0,instanceID=0,uiMapID=1},
    {x=10,y=40,z=0,instanceID=0,uiMapID=1}, {x=10,y=0,z=0,instanceID=0,uiMapID=1}}
local final = path[#path]
local advances = 0
function APR:NextQuestStep() advances = advances + 1 end
APR.NavigationData.GetWalkingProvider = function() return {HasMap=function() return true end} end
nav.state, nav.start, nav.destination = "planning", path[1], final
APR.IsInRouteZone = true
authored.Waypoint, authored.Range = 1, 20
local profile = APR.settings.profile
profile.enableAddon, profile.showArrow, profile.arrowFPS = true, true, 60
APR.Arrow:SetCoord()
APR.Arrow:UpdatePosition()
assert(not APR.Arrow.Active and advances == 0, "Pending terrain planning must not let a nearby authored waypoint advance through the arrow")
nav._routedStepContext = {}
nav._routeInputs = nav:CapturePlanningInputs(authored, path[1], nav._routedStepContext)
for _, state in ipairs({"planning", "waiting_data", "no_path"}) do
    nav.state = state
    APR.Arrow.lastTextureCell = nil
    nav:Notify()
    assert(APR.Arrow.Active and APR.ArrowFrame:IsShown() and APR.Arrow.provisionalTarget
        and APR.Arrow.x == final.y and APR.Arrow.y == final.x and advances == 0
        and APR.Arrow.lastTextureCell, "Paint the bearing immediately, without an arrow tick or quest advancement")
end
-- A replan can outlive a retained bend. Either the arrow itself or a map
-- consumer can be the first to discover that the old proof is gone.
do
    local originalProvider, originalPosition = APR.NavigationData.GetWalkingProvider, APR.GetNavigationPlayerPosition
    local valid, walking = true, {}
    function walking:CanFollowWalkingSegment() return valid end
    function APR.NavigationData:GetWalkingProvider() return walking end
    function APR:GetNavigationPlayerPosition() return path[1] end
    nav.state = "planning"
    for _, mapFirst in ipairs({false, true}) do
        valid = true
        nav.retainedArrow = {walkPoint=path[2], Coord={x=40,y=0}, instanceID=0,
            context=nav._routedStepContext, inputs=nav._routeInputs}
        nav:Notify()
        for _ = 1, 64 do
            now = now + .025
            APR.Arrow:UpdatePosition()
            assert(APR.Arrow.Active and APR.ArrowFrame:IsShown() and APR.Arrow.x == 40 and not APR.Arrow.provisionalTarget)
        end
        valid = false
        APR.navigationGeometryRevision = (APR.navigationGeometryRevision or 0) + 1
        if mapFirst then assert(not nav:GetRetainedArrow()) end
        APR.Arrow.lastTextureCell = nil
        APR.Arrow:UpdatePosition()
        assert(APR.Arrow.Active and APR.ArrowFrame:IsShown() and APR.Arrow.provisionalTarget
            and APR.Arrow.x == final.y and APR.Arrow.y == final.x and APR.Arrow.lastTextureCell and advances == 0,
            "The same update must draw the replacement bearing without advancing the quest")
    end
    APR.NavigationData.GetWalkingProvider, APR.GetNavigationPlayerPosition = originalProvider, originalPosition
end
nav.start.isInstance = true
APR.Arrow:SetCoord()
assert(not APR.Arrow.Active, "An instance needs a known local approach")
nav.start.floor, final.floor = 2, 2
APR.Arrow:SetCoord()
assert(APR.Arrow.Active and APR.Arrow.provisionalTarget, "A known shared instance floor can show the objective")
nav.start.floor, final.floor = nil, nil
nav.start.isInstance, nav._routeInputs, nav._routedStepContext, nav.state = nil, nil, nil, "planning"
assert(#APR.navigationPreview:GetPoints() == 0, "Pending terrain planning must not draw an unverified direct map chord")
authored.Waypoint, authored.Range = nil, 3
nav.queue = {nav:PrepareGuidanceStep({kind="walk", from=path[1], to=final, path=path}, 1, 1, path[1])}
nav.state, nav.cursor, nav.context = "guiding", 1, {}
local render = nav.Render
local warnings = {}
local warningKey = nav.NavigationStepKey .. "-hostile"
local warningUI = {questsList = {}, pendingRemoval = {}}
function warningUI:AddQuestSteps(key, text)
    self.questsList[key] = {text = text}
    if key == warningKey then warnings[#warnings + 1] = text end
end
function warningUI:AddQuestDivider(key) self.questsList[key] = {} end
function warningUI:FlushPendingContainers()
    for key in pairs(self.pendingRemoval) do self.questsList[key] = nil end
    self.pendingRemoval = {}
end
APR.currentStep = warningUI
FACTION_CONTROLLED_TERRITORY = "%s territory"
FACTION_HORDE = "Synthetic rival"
path.lastHostileIndex = 2
path[2].terrainFaction = "Alliance"
render(nav)
assert(warnings[1] == "Synthetic rival territory" and warningUI.questsList[warningKey])
nav.queue[1].pathCursor = 3
render(nav)
assert(not warningUI.questsList[warningKey] and #warnings == 1)
nav.queue[1].pathCursor = 2
path.lastHostileIndex = nil

local approach = nav:GetActiveStep()
local guidanceKey = nav.NavigationStepKey
local departure = { x = final.x, y = final.y, z = final.z, instanceID = final.instanceID, uiMapID = final.uiMapID }
local landing = { x = 50, y = 60, instanceID = 8, uiMapID = 2 }
local portal = nav:PrepareGuidanceStep({
    kind = "portal", from = departure, to = landing, instruction = "Use the portal to Test Harbor",
}, 2, 1, path[1])
nav.queue[2] = portal
render(nav)
assert(warningUI.questsList[guidanceKey].text == portal.label, "The approach names the portal at its endpoint")
assert(nav:GetActiveStep() == approach and nav:GetGuidanceTarget() == path[2],
    "Showing the transport instruction preserves the guiding leg and its first bend")
approach.pathArrowUnavailable = true
render(nav)
assert(warningUI.questsList[guidanceKey].text == portal.label and nav:GetGuidanceTarget() == nil,
    "The transport instruction is still visible when the approach cannot provide a bearing")
approach.pathArrowUnavailable = nil

for _, kind in ipairs({ "boat", "zeppelin", "tram", "elevator", "taxi", "verify_taxi", "passage" }) do
    local instruction = "Synthetic " .. kind .. " instruction"
    nav.queue[2] = nav:PrepareGuidanceStep({
        kind = kind, from = departure, to = landing, instruction = instruction,
    }, 2, 1, path[1])
    render(nav)
    assert(warningUI.questsList[guidanceKey].text == instruction)
end

nav.queue[2] = portal
departure.z = final.z + 20
render(nav)
assert(not warningUI.questsList[guidanceKey], "A portal on a different floor is not this waypoint")
departure.z = final.z
portal.sourceFree = true
render(nav)
assert(not warningUI.questsList[guidanceKey], "A personal teleport has no required departure")
nav.queue[2] = nil
render(nav)
assert(not warningUI.questsList[guidanceKey] and not warningUI.questsList[nav.NavigationDividerStepKey],
    "An ordinary walk leaves the authored pickup as the instruction")

local crossing = nav:PrepareGuidanceStep({kind="walk", mandatory=true, from=final, to=path[3]}, 2, 1, final)
nav.queue[2] = crossing
render(nav)
assert(warningUI.questsList[guidanceKey].text == approach.label, "The approach to a required crossing has a waypoint")
nav.cursor = 2
render(nav)
assert(warningUI.questsList[guidanceKey].text == crossing.label, "The crossing itself retains its instruction")
nav.queue[2], nav.cursor = nil, 1
render(nav)

path[3].mandatory = true
nav:AdvanceWalkingPath(approach, path[2], {})
assert(approach.pathCursor == 3 and warningUI.questsList[guidanceKey].text == approach.label,
    "Reaching a bend refreshes the frame when the next point is mandatory")
nav:AdvanceWalkingPath(approach, path[3], {})
assert(approach.pathCursor == 4 and not warningUI.questsList[guidanceKey]
    and not warningUI.questsList[nav.NavigationDividerStepKey], "Passing the checkpoint clears its row and divider")
path[3].mandatory, approach.pathCursor = nil, 2

function nav:Render() end
APR.Arrow:SetCoord()
assert(APR.Arrow.x == 40 and APR.Arrow.y == 0, "The real arrow targets the first bend, not the final objective")
APR.Arrow:UpdatePosition()
assert(APR.Arrow.Distance == 90 and APR.ArrowFrame.distance:GetText():match("^90 "), "Arrow text displays remaining path yards")
px, py, now = 20, 0, 11
APR.Arrow:UpdatePosition()
assert(APR.Arrow.Distance == 70, "Movement only changes the current edge of the remaining path")
assert(APRData.p.r == 1 and authored.Range == 3, "Arrow updates cannot complete the authored interaction")

WorldMapFrame, Minimap = env.widget(), env.widget()
WorldMapFrame:SetSize(1000, 800)
Minimap:SetSize(200, 200)
function WorldMapFrame:GetCanvas() return self end
function WorldMapFrame:GetMapID() return 1 end
function Minimap:GetZoom() return 0 end
function env.methods:CreateAnimationGroup() return env.widget() end
function env.methods:CreateAnimation() return env.widget() end
function env.methods:Play() end
local mapUpdate
function APR:NewModule()
    return {RegisterMessage = function(_, message, callback)
        if message == "APR_MAP_UPDATE" then mapUpdate = callback end
    end}
end
local pinCount = 0
local pins = {RemoveAllWorldMapIcons = function() end, RemoveAllMinimapIcons = function() end,
    AddWorldMapIconMap = function() pinCount = pinCount + 1 end, AddMinimapIconMap = function() pinCount = pinCount + 1 end}
local originalLibStub = LibStub
function LibStub(name, ...)
    if name == "HereBeDragons-Pins-2.0" then return pins end
    return originalLibStub(name, ...)
end
profile.showMiniMapLine, profile.showMapLine = true, true
profile.showMiniMapLineColor, profile.showMapLineColor = {1,0,0}, {1,0,0}
profile.showMiniMapLineThickness, profile.showMapLineThickness = 2, 2
profile.mapshowNextSteps, profile.minimapshowNextSteps = true, true
profile.mapshowNextStepsCount, profile.minimapshowNextStepsCount = 0, 0
dofile("APR-Core/features/navigation/Map.lua")
APR.map:OnInit()
local tick = APR.map.stepLines.scripts.OnLoop
function APR:SendMessage(message)
    if message == "APR_MAP_UPDATE" then mapUpdate() end
end
function debugprofilestop() return now * 1000 end
nav:BeginGuidanceMeasurement("guide")
nav.generation = nav.generation + 1
now = now + 0.125
nav:Notify()
local sample = nav.guidanceMeasurement
assert(sample.Published == 125 and sample.Arrow == 125 and sample.Minimap == 125 and sample.WorldMap == 125,
    "Publication renders both visible line pools and the facing texture in the same notification")
assert(#APR.map.worldSegments == 3 and #APR.map.minimapSegments == 3, "Both map lines follow all three remaining edges")
assert(pinCount == 0, "Dense terrain bends do not allocate map pins")
local frames = env.frames()
for _ = 1, 100 do tick() end
assert(env.frames() == frames, "Stationary path refreshes reuse pooled geometry")
px, py, now = 40, 0, 12
nav:PollArrival()
assert(nav.cursor == 1 and nav.queue[1].pathCursor == 3)
assert(APR.Arrow.x == 40 and APR.Arrow.y == 10, "Reaching a bend immediately updates the arrow")
APR.Arrow:UpdatePosition()
tick()
assert(APR.Arrow.Distance == 50 and APRData.p.r == 1)
assert(not APR.map.worldSegments[3].line:IsShown() and not APR.map.minimapSegments[3].line:IsShown(),
    "Passed terrain edges disappear from both map renderers")

-- The next transport keeps its authored boarding endpoint and discontinuity.
local boat = {kind="boat", from=final, to={x=100,y=100,instanceID=8,uiMapID=2}, action={type="spell",data=888}}
local entry = nav:PrepareGuidanceStep(boat, 2, 1, path[1])
assert(entry.Coord.x == 0 and entry.Coord.y == 10 and entry.action == boat.action and not entry.path)
nav.queue[2] = entry
APR.navigationPreview.routeCache = nil
local points = nav:GetPreview()
local arrival
for _, point in ipairs(points) do if point.arrival then arrival = point end end
assert(arrival and arrival.instanceID == 8 and arrival.breakBefore, "Transport world boundaries remain disconnected")

-- Poll again only after passing two closely spaced bends. The notification
-- must update the arrow and both cached line sets in the same guidance leg.
local near={x=3,y=40,z=0,instanceID=0,uiMapID=1}
local missed={path[1],path[2],near,{x=35,y=40,z=0,instanceID=0,uiMapID=1},final}
local terrain={CanFollowWalkingSegment=function() return true end}
APR.NavigationData.GetWalkingProvider=function() return terrain end
nav.queue={nav:PrepareGuidanceStep({kind="walk",from=missed[1],to=final,path=missed},1,1,missed[1])}
APR.Arrow:SetCoord()
tick()
assert(APR.Arrow.x==40 and APR.Arrow.y==0)
px,py,now=40,15,13
nav:PollArrival()
tick()
assert(nav.queue[1].pathCursor==4 and APR.Arrow.x==40 and APR.Arrow.y==35)
assert(APR.map.worldSegments[2].line:IsShown() and APR.map.minimapSegments[2].line:IsShown())
assert(not APR.map.worldSegments[3].line:IsShown() and not APR.map.minimapSegments[3].line:IsShown())
local project = APR.navigationPreview.ProjectPoint
local projectionReadyAt = now + 0.2
function APR.navigationPreview:ProjectPoint(...)
    if now < projectionReadyAt then return nil, nil, projectionReadyAt end
    return project(self, ...)
end
APR.navigationPreview:InvalidateProjectionCache()
tick()
assert(not APR.map.worldSegments[1].line:IsShown() and not APR.map.minimapSegments[1].line:IsShown())
now = projectionReadyAt
tick()
assert(APR.map.worldSegments[1].line:IsShown() and APR.map.minimapSegments[1].line:IsShown(),
    "A stationary player gets the first visible corridor when transient map data becomes available")
do
    nav:Cancel("step_changed")
    profile.mapshowNextSteps, profile.minimapshowNextSteps = false, false
    local straight = {}
    for x = 0, 140, 10 do straight[#straight + 1] = {x=x,y=0,z=12,instanceID=0,uiMapID=1} end
    local walking = {kind="walk",from=straight[1],to=straight[#straight],path=straight}
    local leg = nav:PrepareGuidanceStep(walking, 1, nav.generation, walking.from)
    local height
    function APR:GetNavigationPlayerPosition() return {x=py,y=px,z=height,instanceID=0,uiMapID=1} end
    px, py = 6, 55
    nav.state, nav.context, nav.queue, nav.cursor = "guiding", {}, {leg}, 1
    nav:Notify()
    nav:RefreshActivity()
    local poll = navigationFrame.scripts.OnUpdate
    assert(APR.Arrow.Active and APR.Arrow.y == 10)
    poll(navigationFrame, 0.5)
    assert(not APR.Arrow.Active and not APR.ArrowFrame:IsShown() and leg.pathCursor == 2,
        "Unknown ground after passing bends suspends the visible bearing")
    px, py, height = 2, 57, 12
    poll(navigationFrame, 0.25)
    assert(APR.Arrow.Active and APR.Arrow.y == 127 and APRData.p.r == 1,
        "The extra walking poll restores a verified forward bearing without advancing the guide")

    local behind = {x=-2,y=0,z=12,instanceID=0,uiMapID=1}
    local nextVertex = {x=4,y=0,z=12,instanceID=0,uiMapID=1}
    local closeGoal = {x=38,y=0,z=12,instanceID=0,uiMapID=1}
    local tightPath = {straight[1], behind, nextVertex, closeGoal}
    local shortProvider = {}
    function shortProvider:CanFollowWalkingSegment(from, to)
        if from == behind or from == nextVertex then return true end
        return to == behind or (to.x >= from.x and to.x <= from.x + 1)
    end
    APR.NavigationData.GetWalkingProvider = function() return shortProvider end
    nav.queue[1] = nav:PrepareGuidanceStep({kind="walk",from=tightPath[1],to=closeGoal,path=tightPath},
        1, nav.generation, tightPath[1])
    px, py = 0, 0
    nav:PollArrival()
    assert(APR.Arrow.y == 1)
    local heading = APR.Arrow.lastTextureCell
    px = 0.08
    APR.Arrow:UpdatePosition()
    assert(APR.Arrow.lastTextureCell == heading, "A small lateral change near a short aim keeps the same heading")
    local originalFacing = GetPlayerFacing
    GetPlayerFacing = function() return 0.2 end
    APR.Arrow:UpdatePosition()
    assert(APR.Arrow.lastTextureCell ~= heading, "Turning the player still changes the arrow immediately")
    GetPlayerFacing = originalFacing
    px = 0.75
    APR.Arrow:UpdatePosition()
    assert(APR.Arrow.lastTextureCell ~= heading, "A substantial change of course is visible immediately")
    px = 0
    APR.Arrow:UpdatePosition()
    py = 2
    APR.Arrow:UpdatePosition()
    assert(APR.Arrow.lastTextureCell == heading, "Crossing a close target between polls cannot flip the arrow")
    nav:PollArrival()
    assert(APR.Arrow.y == 3 and APR.Arrow.lastTextureCell == heading, "A fresh sample replaces the close bearing")
    APR.NavigationData.GetWalkingProvider = function() return terrain end
    APR.GetNavigationPlayerPosition = nil
    profile.mapshowNextSteps, profile.minimapshowNextSteps = true, true
end
do
    local outside = {x=200,y=20,z=0,instanceID=0,uiMapID=1}
    local provider = {HasMap=function() return true end}
    function provider:RequiresWalkingProof(from, to) return from.x < 100 and to.x < 100 end
    APR.NavigationData.GetWalkingProvider = function() return provider end
    local segments = {{kind="walk",from=path[1],to=outside},{kind="walk",from=outside,to=final}}
    local function assertNoLine()
        for _, pool in ipairs({APR.map.worldSegments, APR.map.minimapSegments}) do
            for _, segment in ipairs(pool) do assert(not segment.line:IsShown()) end
        end
    end
    nav:Cancel("step_changed")
    nav:Notify()
    assertNoLine()
    nav.start, nav.destination, nav.state, nav.context = path[1], final, "planning", {}
    nav:Notify()
    assertNoLine()
    nav:Publish({segments=segments}, nav.context, nav.generation)
    assert(nav.state == "waiting_data" and nav.reason == "terrain_coverage" and not nav:GetActiveStep())
    assertNoLine()
    tick()
    assertNoLine()
    assert(not nav:CanReuseServiceItinerary({segments=segments}, path[1], final, provider))
    nav.state, nav.queue = "guiding", {}
    for i, segment in ipairs(segments) do nav.queue[i] = nav:PrepareGuidanceStep(segment, i, nav.generation, path[1]) end
    assert(#nav:GetPreview() == 0, "An existing estimated queue cannot reintroduce a line from the preview")
    nav:Cancel("service_cancelled")
    nav:Notify()
    assertNoLine()
    local portal = {kind="portal",from=path[1],to=outside}
    profile.mapshowNextSteps, profile.minimapshowNextSteps = false, false
    nav.context = {}
    nav:Publish({segments={portal}}, nav.context, nav.generation)
    assert(nav:IsNavigating() and nav:GetActiveStep().kind == "portal",
        "A declared transport remains publishable on the edge of coverage")
end
do
    local pin = {x=14,y=0,instanceID=0,uiMapID=1}
    local manual = {_service=true, _mapWaypoint=true, Coord=pin, target=pin, Zone=1}
    local service = manual
    APR.Services = {GetStep=function() return service end, GetLabel=function() return "Pin" end,
        IsContextCurrent=function() return true end, Cancel=function() error("Partial path closed the pin") end}
    APR.NavigationData.GetWalkingProvider = function() return terrain end
    APR.NavigationData.IsServiceArrival = function(_, p, q, range)
        return (p.x-q.x)^2+(p.y-q.y)^2 <= (range or 5)^2
    end
    nav:Cancel("service_started")
    px, py = 0, 0
    local context, job = {service=true}, {Cancel=function() end}
    local function dispatch()
        nav.context, nav._routedStepContext, nav.search = context, context, job
        nav.start, nav.destination, nav.state = path[1], pin, "planning"
        nav._routeInputs = nav:CapturePlanningInputs(service, path[1], context)
    end
    local partial = {path=path, seconds=10, partial=true, remainingHeight=3}
    local function publish()
        return nav:PublishLocalPath(partial, context, nav.generation, job, nav._routeInputs, false, true)
    end
    dispatch()
    assert(not publish() and not nav:GetActiveStep(),
        "A manual pin cannot draw an approach that lacks geometry verification")
    partial.geometryVerified = true
    manual._mapWaypoint = false
    assert(not publish(), "A ranked service cannot accept a partial arrival")
    manual._mapWaypoint = true
    assert(publish() and nav:GetActiveStep().approachOnly)
    assert(nav.destination == pin and nav:GetActiveStep().to == final and nav.waypointApproach.residualYards == 4)
    local points = nav:GetPreview()
    local marker = points[#points]
    assert(marker.kind == "map_waypoint" and marker.breakBefore and marker.Coord.x == 14)
    assert(APR.Arrow.x == 40 and APR.Arrow.y == 0)
    for _, pool in ipairs({APR.map.worldSegments, APR.map.minimapSegments}) do
        assert(pool[3].line:IsShown() and (not pool[4] or not pool[4].line:IsShown()))
    end
    -- A physically complete transit to the pin supersedes even a cheaper approach.
    px, py = 40, 0
    nav:Publish({segments={{kind="portal",from=path[1],to=pin,seconds=500}}}, context, nav.generation)
    assert(nav:GetActiveStep().kind == "portal" and not nav.waypointApproach)
    px, py = 0, 0
    dispatch()
    assert(publish())
    nav:SearchFailed()
    assert(nav:GetActiveStep().approachOnly, "A failed comparison must retain walkable progress")
    for i = 2, #path do
        px, py = path[i].y, path[i].x
        nav:PollArrival()
    end
    assert(nav.state == "no_path" and nav.waypointApproach.reached and nav.reason == "waypoint_approach")
    assert(nav.destination == pin and advances == 0 and not nav:GetActiveStep())
    local markerOnly = nav:GetPreview()
    assert(#markerOnly == 1 and markerOnly[1].kind == "map_waypoint" and markerOnly[1].breakBefore)
    assert(APR.Arrow.Active and APR.Arrow.provisionalTarget and APR.Arrow.x == pin.y and APR.Arrow.y == pin.x,
        "The remaining pin bearing cannot complete the service or create a walking segment")
    for _, pool in ipairs({APR.map.worldSegments, APR.map.minimapSegments}) do
        for _, segment in ipairs(pool) do assert(not segment.line:IsShown()) end
    end
    nav:MarkRouteReady()
    local generation, inputs = nav.generation, nav._routeInputs
    nav:Cancel("service_cancelled")
    service = nil
    nav:Notify()
    assert(not nav.waypointApproach and not nav:PublishLocalPath(partial, context, generation, job, inputs, false, true))
end
do
    APR.Services = nil
    APR.NavigationData.GetWalkingProvider = function()
        return {CanFollowWalkingSegment = function(_, _, to, joining)
            return joining == "outdoor" and to.x == 65
        end}
    end
    local road = {}
    for x = 5, 105, 10 do road[#road + 1] = {x=x,y=0,z=0,instanceID=0,uiMapID=1} end
    local leg = nav:PrepareGuidanceStep({kind="walk",from=road[1],to=road[#road],path=road}, 1, 1, road[1])
    nav.queue, nav.cursor, nav.context, nav.state = {leg}, 1, {}, "guiding"
    px, py = 28, 38
    local event, refreshes = APR.event, 0
    APR.event = {QueueStepRefresh = function() refreshes = refreshes + 1 end}
    nav:PollArrival()
    APR.event = event
    assert(leg.pathCursor == 5 and leg.pathAimIndex == 7)
    assert(APR.Arrow.y == 65 and APR.Arrow.x == 0, "The arrow uses the proven aim ahead of the player's projection")
    assert(refreshes == 0, "Steering to a new point on the same walk leaves the quest rows alone")
    local first = nav:GetPreview()[1]
    assert(first.Coord.y == 65 and first.Coord.x == 0, "Map lines start with the same forward aim as the arrow")
end
do
    nav:Cancel("step_changed")
    nav.Render = render
    APR.NavigationData.profile = "forever"
    local function vertex(x, y)
        return {x=x, y=y, z=0, instanceID=0, uiMapID=1, geometryVerified=true}
    end
    local road = {vertex(0,0), vertex(40,0), vertex(70,20), vertex(78,20), vertex(130,20)}
    local goal = vertex(160,20)
    road[3].mandatory, road[4].mandatory, road[4].discrete = true, true, true
    road[3].passages = {{x=67, y=18, z=0, name="Synthetic crossing"}}
    local provider = {}
    function provider:CanFollowWalkingSegment(from, to)
        if from.x == 10 then return to == road[2] end
        if from.x == 50 then return to.x > 51 and to.x < 60 and to.y < from.y end
        return from.x == 70 and to == road[3]
    end
    local function walk(path, instruction)
        return {kind="walk", path=path, from=path[1], to=path[#path], instruction=instruction}
    end
    APR.NavigationData.GetWalkingProvider = function() return provider end
    local leg = nav:PrepareGuidanceStep(walk(road, "Follow the verified approach"), 1, nav.generation, road[1])
    local context, queue = {}, {leg}
    local fragments = {{path=road}, passages={}}
    nav.queue, nav.cursor, nav.state = queue, 1, "guiding"
    nav.walkingPrefix, nav.walkingPreview = leg, fragments
    nav.start, nav.destination, nav.context, nav._routedStepContext = road[1], goal, context, context
    nav._routeInputs = nav:CapturePlanningInputs(authored, road[1], context)
    px, py = 0, 10
    nav:Notify()
    assert(APR.Arrow.Active and APR.Arrow.y == 40)

    -- Move between polls, then reject a result whose start can no longer be joined.
    local requestUpdate = nav.RequestUpdate
    local retries = 0
    function nav:RequestUpdate() retries = retries + 1 end
    px, py = 12, 50
    nav:Publish({segments={walk({vertex(-90,-60), vertex(-40,-60), goal})}}, context, nav.generation)
    assert(retries == 1 and nav.queue == queue and nav.walkingPreview == fragments and nav.state == "guiding",
        "An unusable replacement keeps the verified walking publication while requesting a new search")
    assert(leg.pathCursor == 3 and APR.Arrow.Active and APR.Arrow.y > 51 and APR.Arrow.y < 60,
        "A short safe join beyond the skipped bend keeps the arrow visible")
    local remaining = nav:GetPreview()
    assert(remaining[1].Coord.x == APR.Arrow.x and remaining[1].Coord.y == APR.Arrow.y)
    assert(remaining[2].kind == "crossing" and remaining[2].label == "Synthetic crossing",
        "The remaining passage stays visible ahead of the short aim")
    assert(APR.map.minimapSegments[1].line:IsShown() and APR.map.worldSegments[1].line:IsShown())
    assert(warningUI.questsList[guidanceKey].text == leg.label)

    local retired = {Cancel=function(self) self.cancelled = true end}
    nav.search, leg.pathTerrainJob = retired, {}
    nav:RefreshStalePlanningInputs()
    assert(retired.cancelled and retries == 2 and nav.walkingPreview == fragments and nav.queue == queue)
    assert(APR.Arrow.Active and warningUI.questsList[guidanceKey].text == leg.label,
        "Discarding a stale search during a local terrain restore keeps all published guidance")
    leg.pathTerrainJob = nil

    -- A new reference to the old corridor cannot overwrite that publication mid-search.
    local candidate = {phase="transport", request={}, walkingPreview={{path=road}}}
    function candidate:Step()
        if not self.ready then return "planning" end
        return "ready", {segments={walk({road[3], goal}, "Follow the replacement")}, totalSeconds=20}
    end
    local pending, originalTimer = nil, C_Timer
    C_Timer = {NewTimer=function(_, callback) pending = callback; return {Cancel=function() end} end}
    nav.search = candidate
    nav:RunPlanningSearch({context=context, generation=nav.generation, data=APR.NavigationData, start=road[1],
        goal=goal, step=authored, walkingProvider=provider, keepPath=true})
    assert(pending and nav.search == candidate and nav.queue == queue and nav.walkingPreview == fragments)
    assert(APR.Arrow.Active and APR.map.minimapSegments[1].line:IsShown()
        and warningUI.questsList[guidanceKey].text == leg.label)
    local finishCandidate = pending

    px, py = 20, 70
    nav:PollArrival()
    assert(leg.pathCursor == 4 and APR.Arrow.Active and APR.Arrow.y == 78,
        "The mandatory departure releases its discrete crossing once reached, without claiming the landing")
    candidate.ready = true
    finishCandidate()
    assert(not nav.search and nav.queue ~= queue and nav.state == "guiding" and APR.Arrow.Active)
    assert(APR.Arrow.y == goal.x and APR.map.minimapSegments[1].line:IsShown()
        and warningUI.questsList[guidanceKey].text == "Follow the replacement" and APRData.p.r == 1,
        "An accepted replacement updates the arrow, minimap and instruction without advancing the guide")
    C_Timer, nav.RequestUpdate = originalTimer, requestUpdate
    nav.Render = function() end
    APR.NavigationData.GetWalkingProvider = function() return terrain end
end
do
    local oldPath = {path[1], {x=0,y=20,z=0,instanceID=0,uiMapID=1}, path[2], path[3], path[4]}
    local required = {x=0,y=20,z=0,instanceID=0,uiMapID=1,mandatory=true}
    local newPath = {oldPath[1], required, oldPath[3], oldPath[4], oldPath[5]}
    local leg = nav:PrepareGuidanceStep({kind="walk", path=oldPath, from=oldPath[1], to=oldPath[5]},
        1, nav.generation, oldPath[1])
    leg.pathCursor = 4
    nav.queue, nav.cursor, nav.walkingPrefix, nav.state = {leg}, 1, leg, "guiding"
    px, py = 40, 4
    nav:UpdateWalkingPreview({{path=newPath}})
    assert(nav.walkingPrefix ~= leg and nav:GetGuidanceTarget() == required,
        "A replacement with the same active edge must still visit its newly mandatory vertex")
end
do
    px, py = 0, 0
    local exit = {
        path[1],
        { x = 25, y = 40, instanceID = 0, uiMapID = 1 },
        { x = 25, y = 80, instanceID = 0, uiMapID = 2 },
    }
    local fragment = {
        kind = "walk", path = exit, pathCursor = 1, exitPrefix = true, estimated = true, breakBefore = true,
    }
    local leg = nav:PrepareGuidanceStep({
        kind = "walk", from = path[1], to = path[2], path = { path[1], path[2] },
        exitPrefix = true, exitPreview = fragment,
    }, 1, 1, path[1])
    nav.queue, nav.cursor, nav.travelPrefix = { leg }, 1, leg
    nav:Notify()
    local points = APR.navigationPreview:GetPoints()
    assert(points[2].breakBefore and points[4].uiMapID == 1 and points[4].estimated)
    assert(APR.Arrow.x == path[2].y and APR.Arrow.y == path[2].x)
    for _, pool in ipairs({ APR.map.worldSegments, APR.map.minimapSegments }) do
        assert(pool[1].line:IsShown() and not pool[1].guideContinuation)
        assert(pool[2].line:IsShown() and pool[2].guideContinuation)
        assert(pool[3].line:IsShown() and pool[3].guideContinuation)
    end
    assert(not APR.map.worldSegments[2].cap:IsShown(), "The optional exit is dashed")
    nav:Cancel("step_changed")
    nav:Notify()
    assert(not APR.map.worldSegments[2].line:IsShown() and not APR.map.minimapSegments[2].line:IsShown(),
        "Cancelling the objective clears its exit preview on both maps")
end
print("Terrain guidance render: shared polylines, pin retention, partial arrival, cancellation and exact transit passed")
