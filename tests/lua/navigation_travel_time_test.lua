-- Exercise APR's dispatch as well as the engine: an access-only route can look
-- valid while ignoring a personal shortcut to its distant departure point.
local fixture = dofile("tests/lua/navigation_fixture.lua")
local function point(world, map, x)
    return { instanceID = world, uiMapID = map, x = x, y = 0 }
end
for _, map in ipairs({ 101, 102, 201, 301, 401, 501, 502, 601 }) do
    fixture.maps[map] = { mapID = map, mapType = 3, parentMapID = (map == 101 or map == 102) and 12 or 13 }
end
fixture.currentMap, fixture.spells[10] = 101, true
local landing, departure, arrival, goal = point(1, 102, 5800), point(1, 102, 6000), point(2, 201, 0), point(2, 201, 600)
local data = fixture:Load({
    config = { actionLoadingSeconds = 5 },
    connections = {
        { id = "city-crossing", kind = "portal", from = departure, to = arrival, seconds = 5 },
        {
            id = "personal-city",
            kind = "spell",
            from = { dynamic = "player" },
            to = landing,
            actions = { { type = "spell", id = 10 } },
        },
        {
            id = "personal-item",
            kind = "item",
            from = { dynamic = "player" },
            to = point(1, 102, 5990),
            actions = { { type = "item", id = 20, consumable = true } },
        },
        {
            id = "inn-recall", kind = "item", routeAction = "UseHS",
            from = { dynamic = "player" }, to = { dynamic = "bind" },
            actions = { { type = "item", id = 21 } },
        },
        { id = "island-ferry", kind = "boat", from = point(4, 401, 6000), to = arrival, seconds = 100 },
        { id = "island-capital", kind = "portal", from = point(4, 401, 40), to = point(3, 301, 0), seconds = 5 },
        { id = "capital-destination", kind = "portal", from = point(3, 301, 70), to = arrival, seconds = 5 },
        {
            id = "outpost-recall", kind = "item",
            from = { dynamic = "player" }, to = point(2, 201, 590),
            actions = { { type = "item", id = 23 } },
        },
        { id = "local-portal", kind = "portal", from = point(5, 501, 600), to = point(5, 502, 2880),
            seconds = 10, requirements = { quest = 71 } },
        {
            id = "personal-retreat", kind = "item", from = { dynamic = "player" }, to = point(6, 601, 100),
            actions = { { type = "item", id = 24 } },
        },
        { id = "retreat-exit", kind = "portal", from = point(6, 601, 110), to = point(5, 502, 2900), seconds = 5 },
        { id = "unrelated-arrival", kind = "portal", from = point(6, 601, 500), to = point(5, 502, 2800),
            seconds = 5 },
    },
})
local nativeAdapter = APR.NavigationAdapter
data.env.getActionCastSeconds = function(kind) return kind == "spell" and 3 or 1 end

local function noop() end
local timers, start, speed = {}, point(1, 101, 0), 10
C_Timer = {
    NewTimer = function(_, callback)
        local timer = { callback = callback, Cancel = function(self) self.cancelled = true end }
        timers[#timers + 1] = timer
        return timer
    end,
}
function UnitIsDeadOrGhost() return false end
function UnitOnTaxi() return false end
function GetMoney() return 0 end
APR.PlayerID, APR.ActiveRoute, APR.RouteQuestStepList = "fixture-player", "fixture-route", {}
APR.settings = { profile = { enableAddon = true } }
APR.currentStep = { AddQuestSteps = noop, AddQuestDivider = noop, AddStepButton = noop }
APR.Arrow, APR.event, APR.SendMessage = { SetCoord = noop }, { QueueStepRefresh = noop }, noop
APR.GAME_VERSIONS = { Forever = "forever" }
function APR:NewModule() return {} end
function APR:GetGameVersion() return "retail" end
local step = { Zone = 201, Coord = { x = 0, y = goal.x, mapID = 201, instanceID = 2 } }
APRData = { [APR.PlayerID] = { [APR.ActiveRoute] = 1 } }
function APR:GetCurrentStep() return step, 1, { step } end
function APR:GetCurrentRouteMapIDsAndName() return { 201 }, 201 end
function APR:GetStepCoord(current) return current.Coord, current.Zone end
function APR:GetPreferredStepZone(current) return current.Zone end
function APR:CheckNavigationZoneReady() return false end
function APR:GetNavigationPlayerPosition() return data:NormalizeLocation(start) end
APR.NavigationAdapter = {
    CreatePreparation = function()
        return { Step = function() return "ready" end }
    end,
}
APR.taxiData = { BuildEdges = function() return {} end }
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/features/navigation/NavigationPlanner.lua")
dofile("APR-Core/features/navigation/Navigation.lua")
local nav = APR.navigation
function nav:GetMovementSpeed() return speed end

local function finishPlan(inspect)
    local slices = 0
    while nav.search do
        if inspect then inspect(nav:GetActiveStep(), nav.search) end
        local timer = table.remove(timers, 1)
        assert(timer, "Planning must remain scheduled")
        if not timer.cancelled then timer.callback() end
        slices = slices + 1
        assert(slices < 200, "The small comparison graph must finish with bounded work")
    end
    assert(nav:IsNavigating())
    return nav:GetActiveStep(), nav.totalSeconds
end
local function plan(inspect)
    nav:Cancel("cleared")
    nav:ForceRefresh()
    nav:Update()
    return finishPlan(inspect)
end
local active, seconds = plan()
assert(
    active.kind == "spell" and active.action.data == 10 and seconds == 93,
    "The complete journey must prefer an 8-second teleport over a 600-second approach"
)

-- The same physical route wins near its departure; no blanket teleport bias.
start = point(1, 102, 5950)
active, seconds = plan()
assert(
    active.kind == "walk" and seconds == 70,
    "Nearby travel beats a teleport after charging cast, loading and both walking legs"
)

-- Faster movement changes the boundary without changing action weights.
start, speed = point(1, 101, 0), 1000
active, seconds = plan()
assert(active.kind == "walk" and math.abs(seconds - 11.6) < 0.000001)
speed = 10
fixture.spells[10] = nil
active, seconds = plan()
assert(active.kind == "walk" and seconds == 665, "An unavailable spell cannot replace valid physical travel")

fixture.spells[10], fixture.items[20] = true, 1
active, seconds = plan()
assert(
    active.kind == "item" and active.action.data == 20 and seconds == 72,
    "An owned usable item competes by complete duration with both walking and spells"
)
fixture.items[20] = nil
active, seconds = plan()
assert(active.kind == "spell" and seconds == 93, "Removing an item restores the best available spell")
assert(APRData[APR.PlayerID][APR.ActiveRoute] == 1, "Travel choices cannot advance the authored guide")

fixture.spells[10], fixture.items[21] = nil, 1
local character = nativeAdapter:GetCharacterSettings()
character.bindLocation = { name = GetBindLocation(), location = departure }
start = point(1, 102, 5500)
active, seconds = plan()
assert(active.kind == "walk" and seconds == 115, "At 500 yards from the inn, walk to the onward transport")
start.x = 5499
active, seconds = plan()
assert(active.hearthstone and active.action.data == 21 and seconds == 71, "A distant recall can still shorten the complete journey")
assert(active.canStart(start, true), "The published recall is valid at its original departure")
assert(not active.canStart(point(1, 102, 5500), true), "Moving closer invalidates the published recall")
start = point(9, 102, 6000)
active = plan()
assert(active.hearthstone, "Identical coordinates in another world cannot suppress a recall")

local travelStep = step
character.bindLocation.location = point(1, 101, 550)
start = point(1, 101, 0)
step = { Zone = 101, Coord = { x = 0, y = 500, mapID = 101, instanceID = 1 } }
active, seconds = plan()
assert(active.kind == "walk" and seconds == 50, "Suppress the recall for a nearby objective even with a more distant inn")
step.Coord.y = 501
active = plan()
assert(active.hearthstone, "An objective outside the proximity limit still compares total travel time")

start.indoors, step.Coord.y = true, 500
active, seconds = plan()
assert(active.hearthstone and seconds == 11,
    "An indoor start compares the complete recall even inside the proximity limit")
start.indoors = nil

step, fixture.items[21], fixture.spells[10], character.bindLocation = travelStep, nil, true, nil

-- A direct ferry uses fewer transfers but has a much longer approach. Its
-- first leg must not guide an intercontinental trip while shortcuts are priced.
do
    local originalProvider = data.GetWalkingProvider
    local route = APR.ActiveRoute
    local waypoint = { _service = true, _mapWaypoint = true, target = data:NormalizeLocation(goal) }
    APR.ActiveRoute = nil
    APR.Services = {
        GetStep = function() return waypoint end,
        GetLabel = function() return "Selected destination" end,
        CaptureContext = function() return { service = waypoint } end,
        IsContextCurrent = function(_, context) return context.service == waypoint end,
    }
    local terrain = { proveCandidatePaths = true }
    function terrain:HasWalkingCoverage() return true end
    function terrain:RequiresWalkingProof() return true end
    function terrain:CreatePathJob(from, to)
        return { Step = function()
            if self.refuseCapital and from.instanceID == 4 and to.x == 40 then return "no_path" end
            return "ready", { path = { from, to }, seconds = math.abs(from.x - to.x) / 10 }
        end }
    end
    function data:GetWalkingProvider() return terrain end
    start, fixture.currentMap = point(4, 401, 0), 401
    fixture.spells[10] = nil
    for _, outcome in ipairs({ "personal", "capital", "ferry" }) do
        fixture.items[23] = outcome == "personal" and 1 or nil
        terrain.refuseCapital = outcome == "ferry"
        local sawEarly
        local row, total = plan(function(early, job)
            if not early then return end
            sawEarly = true
            assert(job.completePreview or nav.travelPrefix or nav.walkingPrefix,
                "Only a verified departure may guide an intercontinental trip early")
            if outcome == "personal" then
                assert(early.kind == "item" and early.action.data == 23)
            else
                assert(outcome == "capital" and early.kind == "walk" and early.to.x == 40,
                    "The early approach goes to the nearer capital portal")
            end
        end)
        if outcome == "personal" then
            assert(sawEarly and row.kind == "item" and row.action.data == 23 and total == 7)
        elseif outcome == "capital" then
            assert(sawEarly and row.kind == "walk" and row.to.x == 40 and total == 81)
        else
            assert(not sawEarly and row.kind == "walk" and row.to.x == 6000 and total == 760,
                "If the shorter approach cannot be proved, the full search can still choose the ferry")
        end
    end
    -- A refresh after changing indoor cells must retry the walking
    -- departure even though the old item is still usable.
    local originalIndoors, cast = IsIndoors, data.env.getActionCastSeconds
    function IsIndoors() return true end
    function terrain:IsSameWalkingCell(a, b) return math.floor(a.x / 5) == math.floor(b.x / 5) end
    start.indoors, fixture.items[23] = true, 1
    data.env.getActionCastSeconds = function() return 100 end
    local previous = plan()
    assert(previous.kind == "item" and previous.sourceFree and not previous.from.z)
    local settings = APRNavigationCharacterSettings
    APRNavigationCharacterSettings = {waypoint = {target = nav.destination}}
    nav:SaveWaypointJourney(true)
    local saved = assert(APRNavigationCharacterSettings.waypoint.itinerary)
    APRNavigationCharacterSettings = settings
    terrain.refuseCapital, start.x = false, 10
    nav:ForceRefresh("QUEST_LOG_UPDATE")
    nav:Update()
    assert(nav.search and nav.search.request.previewAccess and nav.search.request.previewBuildingExit)
    local function verifyDeparture(current)
        assert(not current or current.kind == "walk", "Do not retain a stale recall while checking the new exit")
    end
    local walking, duration = finishPlan(verifyDeparture)
    assert(walking.to.x == 40 and duration == 80)
    start.x, start.z, waypoint.waypointResume = 0, 3, saved
    local restored = plan(verifyDeparture)
    assert(restored.to.x == 40 and nav.totalSeconds == 81, "A fresh floor also supersedes a saved recall")
    -- An old save made right after a portal can still contain the
    -- artwork's world. Restoring it should reprice the local journey.
    local projection = data.env.mapToWorld
    data.config.SharedPhaseMaps = { [401] = 201, [201] = 201 }
    data.env.mapToWorld = function(map, x, y) return map == 401 and 4 or 2, x, y end
    IsIndoors = originalIndoors
    start, waypoint.waypointResume = point(2, 401, 0), saved
    saved.segments[1].from.indoors = false
    restored = plan(verifyDeparture)
    assert(restored.kind == "walk" and restored.to.x == 600 and nav.totalSeconds == 60)
    data.config.SharedPhaseMaps, data.env.mapToWorld = nil, projection
    data:InvalidatePositionCache()
    IsIndoors, data.env.getActionCastSeconds = originalIndoors, cast
    data.GetWalkingProvider = originalProvider
    fixture.spells[10], fixture.items[23] = true, nil
    APR.ActiveRoute, APR.Services = route, nil
end

-- The first turn can arrive before an expensive crossing is ready. Both
-- preview and queue must follow the same measured exit without rewinding.
do
    local origin, inside, outside = point(7, 701, 0), point(7, 701, 2), point(7, 701, 140)
    origin.indoors, inside.indoors, outside.indoors = true, true, false
    local bend, dock, remote = point(7, 701, 40), point(7, 701, 600), point(8, 801, 10)
    local path = {origin, inside, bend, outside, surveyIndex = 2}
    local door = {id = "exit", kind = "walk", from = inside, to = outside, mandatory = true,
        measureWalkingCost = true, seconds = 20}
    local arrival = point(8, 801, 0)
    local crossing = {id = "crossing", kind = "portal", from = dock, to = arrival, mandatory = true, seconds = 4}
    local terrain = {proveCandidatePaths = true}
    function terrain:RequiresWalkingProof() return true end
    function terrain:CreateExitJob()
        return {Step = function() return "ready", {path = path, seconds = 21, exterior = true} end}
    end
    function terrain:CreatePathJob(from, to)
        local delay = from == outside and 5 or 0
        return {Step = function()
            if delay > 0 then delay = delay - 1; return "planning" end
            return "ready", {path = {from, to}, seconds = from == origin and 1 or from == inside and 20 or 50}
        end}
    end
    terrain.CreatePassageJob = terrain.CreatePathJob
    local job = APR.NavigationPlanner:Create({
        start = origin, goal = remote, engine = APR.NavigationEngine, walkingProvider = terrain,
        data = {profile = "retail", BuildEdges = function() return {door, crossing} end},
        taxiData = APR.taxiData, previewBuildingExit = true, previewAccess = true, compareTravelPreview = true,
        walkSpeed = 7, batchTerrainWork = true, walkingSpeedCeiling = 7, allowIncumbent = true,
        prepareSegment = function(segment) return segment end,
        canWalk = function(a,b)
            return a == origin and b == inside or a == outside and b == dock or a == arrival and b == remote
        end,
    })
    local sawPreview, state, result
    repeat
        state, result = job:Step(32, 1)
        assert(job.slices < 200)
        if job.entryWalkPreview and not job.completePreview then
            assert(job.entryWalkPreview[1].path == path and path[3] == bend)
            sawPreview = true
        end
    until state ~= "planning"
    assert(sawPreview and state == "ready" and #result.queue == 4)
    assert(result.queue[1].path == path and result.queue[1].seconds == 21 and result.queue[2].from == outside)
end

-- A player already on a narrow stair cannot retrace the missing grid
-- links back to the entrance. A recall can reach that entrance by going
-- through another world, but the measured remainder beats that detour.
do
    local inside, origin, bend, outside = point(7, 701, -2), point(7, 701, 0), point(7, 701, 15), point(7, 701, 20)
    inside.indoors, origin.indoors, outside.indoors = true, true, false
    local dock, arrival, remote = point(7, 701, 60), point(8, 801, 0), point(8, 801, 70)
    local retreat = point(9, 901, 0)
    local path = {origin, bend, outside}
    local edges = {
        {id = "stair", kind = "walk", from = inside, to = outside, mandatory = true,
            measureWalkingCost = true, seconds = 2},
        {id = "crossing", kind = "portal", from = dock, to = arrival, mandatory = true, seconds = 5},
        {id = "recall", kind = "item", sourceFree = true, from = origin, to = retreat, seconds = 8},
        {id = "return", kind = "portal", from = retreat, to = inside, mandatory = true, seconds = 6},
    }
    local terrain = {proveCandidatePaths = true}
    function terrain:RequiresWalkingProof() return true end
    function terrain:CreateExitJob()
        return {Step = function(job)
            if not job.walkingPreview then
                job.walkingPreview = { {path = path, departure = true, indoorExit = true} }
                return "planning"
            end
            return "ready", {path = path, seconds = 12, weightedSeconds = 13, exterior = true, resumeExit = true}
        end}
    end
    function terrain:CreatePathJob(from, to)
        assert(from ~= origin or to ~= outside, "The measured stair must not be sent back to the grid")
        return {Step = function()
            if from == origin and to == inside then return "no_path" end
            local seconds = from == inside and 30 or from == outside and 4 or 7
            return "ready", {path = {from, to}, seconds = seconds}
        end}
    end
    terrain.CreatePassageJob = terrain.CreatePathJob
    local function journey()
        local job = APR.NavigationPlanner:Create({
            start = origin, goal = remote, engine = APR.NavigationEngine, walkingProvider = terrain,
            data = {profile = "retail", BuildEdges = function() return edges end},
            taxiData = APR.taxiData, previewBuildingExit = true, previewAccess = true, compareTravelPreview = true,
            walkSpeed = 10, batchTerrainWork = true, walkingSpeedCeiling = 10, allowIncumbent = true,
            prepareSegment = function(segment) return segment end,
            canWalk = function(a,b)
                return a == origin and b == inside or a == outside and b == dock or a == arrival and b == remote
            end,
        })
        local state, result, early, proved
        repeat
            state, result = job:Step(32, 1)
            assert(job.slices < 200)
            if job.phase == "building_exit" and job.localDeparturePreview then
                local first = job.localDeparturePreview[1]
                early = first.indoorExit and first.path[2] == bend
            end
            if job.completePreview and not proved then proved = job.completePreview end
        until state ~= "planning"
        assert(early and state == "ready" and proved)
        return result, proved
    end
    local result, proved = journey()
    assert(proved.segments[1].path == path and proved.segments[3].id == "crossing")
    assert(result.queue[1].path == path and result.queue[1].indoorExit and result.queue[2].from == outside)
    assert(result.queue[3].id == "crossing" and result.queue[4].to == remote)
    assert(result.totalSeconds == 28 and result.scoredSeconds == 29)

    edges[3].to = remote
    local faster = journey()
    assert(faster.queue[1].id == "recall" and faster.totalSeconds == 8,
        "A direct item still wins when it saves time")
end

-- The first timed candidate has a declared exit beside its indoor landing.
-- Terrain proof should follow that exit before testing an optimistic direct leg.
do
    local origin = point(7, 701, 0)
    local departure = point(7, 701, 2)
    departure.noAutoconnect = true
    local indoors = point(8, 801, 0)
    indoors.indoors = true
    local outdoors, destination = point(8, 802, 20), point(8, 802, 500)
    outdoors.indoors = false
    local passage = { id = "departure-corridor", kind = "passage", mandatory = true,
        from = origin, to = departure, seconds = 2 }
    local portal = { id = "interior-arrival", kind = "portal", mandatory = true,
        from = departure, to = indoors, seconds = 5 }
    local exit = { id = "interior-exit", kind = "walk", mandatory = true, measureWalkingCost = true,
        from = indoors, to = outdoors, seconds = 3 }
    local terrain = { proveCandidatePaths = true }
    function terrain:RequiresWalkingProof() return true end
    local directProofs = 0
    function terrain:CreatePathJob(from, to)
        if from == indoors and to == destination then
            directProofs = directProofs + 1
            return { Step = function() return "no_path" end }
        end
        local seconds = from == indoors and 3 or 5
        return { Step = function() return "ready", { path = { from, to }, seconds = seconds } end }
    end
    terrain.CreatePassageJob = terrain.CreatePathJob
    local job = APR.NavigationPlanner:Create({
        start = origin, goal = destination, engine = APR.NavigationEngine, walkingProvider = terrain,
        data = { profile = "retail", BuildEdges = function() return { passage, portal, exit } end },
        taxiData = APR.taxiData, previewAccess = true, compareTravelPreview = true,
        allowIncumbent = true, prepareSegment = function(segment) return segment end,
        batchTerrainWork = true, walkingSpeedCeiling = 100, walkSpeed = 100,
        walkSpeedAt = function(location) return location.indoors and 5 or 100 end,
        canWalk = function(from, to) return from.instanceID == to.instanceID end,
    })
    local departureWasReady
    while not job.completePreview do
        assert(job:Step(32, 1) == "planning" and job.slices < 40)
        if job.travelPreview and not job.completePreview then
            assert(#job.travelPreview == 2 and job.travelPreview[2].id == portal.id)
            departureWasReady = true
        end
    end
    local preview = job.completePreview
    assert(departureWasReady, "Publish the reachable portal while proving its onward journey")
    assert(directProofs == 0 and preview.totalSeconds == 15 and #preview.segments == 4)
    assert(preview.segments[2].id == portal.id and preview.segments[3].id == exit.id)
    assert(preview.segments[3].path[2] == outdoors and preview.segments[4].path[2] == destination)
    -- A slow optional comparison must release the complete candidate. The
    -- early departure alone would have lost the remaining ground corridor.
    while job.phase ~= "search" do
        assert(job:Step(32, 1) == "planning" and job.slices < 60)
    end
    local cancelled, polls = false, 0
    job.active = {
        Step = function() polls = polls + 1; return "planning" end,
        Cancel = function() cancelled = true end,
    }
    local state, completed
    repeat
        state, completed = job:Step(32, 1)
        assert(job.slices < 250, "A complete itinerary must bound optional comparisons")
    until state ~= "planning"
    assert(cancelled and polls > 0 and state == "ready" and completed.totalSeconds == 15)
    assert(#completed.queue == 4 and completed.queue[2].id == portal.id and completed.queue[4].to == destination)

    -- A client with no matching terrain pack can publish the catalogue route
    -- while the optional provider prepares a faster trip.
    local ferry = { id = "alternate-ferry", kind = "boat", from = origin, to = destination, seconds = 9 }
    local taxiBuilds = 0
    job = APR.NavigationPlanner:Create({
        start = origin, goal = destination, engine = APR.NavigationEngine,
        data = { BuildEdges = function() return { passage, portal, exit } end },
        taxiData = { BuildEdges = function()
            taxiBuilds = taxiBuilds + 1
            return { ferry }
        end },
        previewAccess = true, compareTravelPreview = true, walkSpeed = 100,
        walkSpeedAt = function(location) return location.indoors and 5 or 100 end,
        canWalk = function(from, to) return from.instanceID == to.instanceID end,
        prepareSegment = function(segment) return segment end,
    })
    while not job.completePreview do
        assert(job:Step(32, 1) == "planning" and job.slices < 40)
    end
    assert(taxiBuilds == 0 and job.completePreview.segments[2].id == portal.id)
    local status, result
    repeat
        status, result = job:Step(32, 1)
        assert(job.slices < 40)
    until status ~= "planning"
    assert(status == "ready" and taxiBuilds == 1 and result.totalSeconds == 9)
    assert(#result.queue == 1 and result.queue[1].id == ferry.id)
end

-- Compare a direct flight, a physical portal and an item followed by another
-- portal. An expensive direct proof must not run ahead of the cheaper item.
do
    local originalProvider, originalSpeed = data.GetWalkingProvider, nav.GetWalkingSpeedModel
    local originalQuest = C_QuestLog.IsQuestFlaggedCompleted
    local route = APR.ActiveRoute
    local waypoint = { _service = true, _mapWaypoint = true, target = data:NormalizeLocation(point(5, 502, 3000)) }
    APR.ActiveRoute = nil
    APR.Services = {
        GetStep = function() return waypoint end,
        GetLabel = function() return "Selected destination" end,
        CaptureContext = function() return { service = waypoint } end,
        IsContextCurrent = function(_, context) return context.service == waypoint end,
    }
    local terrain = { proveCandidatePaths = true }
    local directProofs, portalAvailable = 0, true
    function terrain:HasWalkingCoverage() return true end
    function terrain:RequiresWalkingProof() return true end
    function terrain:CreatePathJob(from, to)
        local seconds = math.abs(from.x - to.x) / 10
        if from.x == 0 and to.x == 3000 then
            directProofs = directProofs + 1
            seconds = seconds + 25
        end
        return { Step = function()
            return "ready", { path = { from, to }, seconds = seconds }
        end }
    end
    function data:GetWalkingProvider() return terrain end
    function nav:GetWalkingSpeedModel()
        return 10, 10, nil, nil, { canFly = function() return true end }
    end
    C_QuestLog.IsQuestFlaggedCompleted = function(id) return id == 71 and portalAvailable end
    local previousStart, previousMap = start, fixture.currentMap
    start, fixture.currentMap, fixture.items[24] = point(5, 501, 0), 501, 1
    local row, total = plan()
    assert(row.kind == "item" and row.action.data == 24 and total == 22 and directProofs == 0)
    fixture.items[24] = nil
    row, total = plan()
    assert(row.kind == "walk" and row.to.x == 600 and total == 82 and directProofs == 0)
    portalAvailable = false
    row, total = plan()
    assert(row.kind == "walk" and row.to.x == 3000 and total == 325 and directProofs == 1)

    start, fixture.currentMap = previousStart, previousMap
    C_QuestLog.IsQuestFlaggedCompleted = originalQuest
    data.GetWalkingProvider, nav.GetWalkingSpeedModel = originalProvider, originalSpeed
    APR.ActiveRoute, APR.Services = route, nil
end

-- Use the real adapter event handler and real access-region checks too. Generic
-- inventory/log updates after a native world event cannot erase its signal.
start, fixture.currentMap = point(1, 101, 0), 101
plan()
local cached, builds = nav.queue, 0
local createBuild = data.CreateEdgeBuild
function data:CreateEdgeBuild(context)
    builds = builds + 1
    return createBuild(self, context)
end
nav:GetActiveStep().actionCommittedUntil = fixture.time + 30
start = point(1, 101, 5800)
nativeAdapter.frame.OnEvent(nativeAdapter.frame, "PLAYER_ENTERING_WORLD")
nativeAdapter.frame.OnEvent(nativeAdapter.frame, "QUEST_LOG_UPDATE")
nav:Update()
assert(
    nav.queue == cached and builds == 0 and not nav.search,
    "The native adapter preserves a casting/loading itinerary"
)
start, fixture.currentMap = point(1, 102, 5800), 102
nativeAdapter.frame.OnEvent(nativeAdapter.frame, "BAG_UPDATE_DELAYED")
nav:Update()
assert(
    nav.queue == cached
        and nav:GetActiveStep().kind == "walk"
        and builds == 0
        and not nav.search
        and nav.lastContinuation.status == "reused",
    "Native adapter events and real geography resume the cached trip"
)
local discarded = false
nav.search = { Cancel = function() discarded = true end }
nativeAdapter.frame.OnEvent(nativeAdapter.frame, "PLAYER_HOUSE_LIST_UPDATED", {})
assert(
    nav.queue == cached and nav:GetActiveStep().kind == "walk" and discarded and not nav.search,
    "A house-list refresh discards a candidate without deleting published travel that does not use housing"
)

-- A returning client can expose the destination continent before its city.
-- Use real geography and native adapter notifications, without live catalog IDs.
local function fromSeparateWorld()
    start, fixture.currentMap = point(9, 101, 0), 101
    plan()
    builds = 0
    return nav.queue
end
cached = fromSeparateWorld()
local expectedSteps = #cached
nav:BeginWorldLoading("PLAYER_LEAVING_WORLD")
nav:BeginWorldLoading("LOADING_SCREEN_ENABLED")
start, fixture.currentMap = point(1, 12, 5800.04), 12
nav:EndWorldLoading("PLAYER_ENTERING_WORLD")
nav:EndWorldLoading("LOADING_SCREEN_DISABLED")
nativeAdapter.frame.OnEvent(nativeAdapter.frame, "QUEST_LOG_UPDATE")
nav:Update()
assert(
    nav.queue == cached
        and #nav.queue == expectedSteps
        and nav.cursor == 2
        and nav:GetActiveStep().kind == "walk"
        and builds == 0
        and not nav.search,
    "A matching world/position and proven outdoor access must resume despite a continent-only map"
)
assert(nav.lastContinuation.reason == "parent_map_arrival")
local resumedCursor = nav.cursor
APR.navigationGeometryRevision = (APR.navigationGeometryRevision or 0) + 1
start, fixture.currentMap = point(1, 102, 5800.04), 102
nativeAdapter.frame.OnEvent(nativeAdapter.frame, "QUEST_LOG_UPDATE")
nativeAdapter.frame.OnEvent(nativeAdapter.frame, "BAG_UPDATE_DELAYED")
nav:Update()
assert(
    nav.queue == cached
        and nav.cursor == resumedCursor
        and builds == 0
        and not nav.search
        and nav._routeInputs.position.uiMapID == 102,
    "Refining the continent to the city rebases observations without replanning or skipping the next leg"
)

fixture.maps[103] = { mapID = 103, mapType = 3, parentMapID = 12 }
for _, mismatch in ipairs({ "continent", "sibling", "world", "distance", "floor", "access" }) do
    fromSeparateWorld()
    start, fixture.currentMap = point(1, 12, 5800.04), 12
    if mismatch == "continent" then start.uiMapID = 13 end
    if mismatch == "sibling" then start.uiMapID = 103 end
    if mismatch == "world" then start.instanceID = 2 end
    if mismatch == "distance" then start.x = 6800 end
    if mismatch == "floor" then start.floor = "lower" end
    if mismatch == "access" then start.accessKey = "private" end
    fixture.currentMap = start.uiMapID
    nav:ForceRefresh("world_transition")
    nav:Update()
    assert(nav.search or builds > 0, "Coarse arrival cannot conceal a different " .. mismatch)
end

-- A parent map alone cannot prove entry into an isolated child/interior.
data.config.IsolatedAreas = { [102] = "sealed" }
data:InvalidatePositionCache()
cached = fromSeparateWorld()
start, fixture.currentMap = point(1, 12, 5800.04), 12
nav:ForceRefresh("world_transition")
nav:Update()
assert(
    nav.queue == cached and nav.cursor == 1 and nav:GetActiveStep().kind == "spell" and builds == 0,
    "Matching XY on a parent continent is insufficient evidence for a restricted interior"
)
start, fixture.currentMap = point(1, 102, 5800.04), 102
nav:Update()
assert(
    nav.queue == cached and nav:GetActiveStep().kind == "walk" and builds == 0,
    "A precise native interior arrival supplies the missing access evidence"
)

-- Exiting housing is a native local action, not a world-graph comparison.
-- Unknown return coordinates do not prevent displaying its secure button.
data.config.HousingMaps = { [102] = true }
data:InvalidatePositionCache()
local canReturn = true
C_HousingNeighborhood = { CanReturnAfterVisitingHouse = function() return canReturn end }
nativeAdapter:GetCharacterSettings().housingExitLocation = nil
start, fixture.currentMap, builds = point(5, 102, 200), 102, 0
active = plan()
assert(
    active.kind == "housing_return"
        and active.action.type == "housing_return"
        and active.exitHousing
        and active.to == nil
        and builds == 0
        and not nav.search,
    "A usable native housing return is shown immediately without inventing its destination"
)
cached = nav.queue
for _ = 1, 20 do
    APR.navigationGeometryRevision = (APR.navigationGeometryRevision or 0) + 1
    nativeAdapter.frame.OnEvent(nativeAdapter.frame, "NEIGHBORHOOD_MAP_DATA_UPDATED")
    nav:Update()
    nav:PollArrival()
end
assert(
    nav.queue == cached and builds == 0 and not nav.search,
    "Neighborhood data bursts cannot trigger world searches while the direct exit is offered"
)
canReturn = nil
nav:ForceRefresh("housing_availability_changed")
nav:Update()
do
    local slices = 0
    while nav.search do
        local timer = table.remove(timers, 1)
        assert(timer)
        if not timer.cancelled then timer.callback() end
        slices = slices + 1
        assert(slices < 200)
    end
end
assert(
    nav:GetActiveStep().kind ~= "housing_return" and builds > 0,
    "An unconfirmed escape prefix cannot beat a usable complete trip with an invented zero cost"
)
canReturn = true

-- A housing objective stays local; merely owning unrelated housing quests
-- cannot change the outside objective used by this controlled route.
step.Zone, step.Coord.mapID, step.Coord.instanceID, step.Coord.y = 102, 102, 5, 500
builds = 0
active = plan()
assert(active.kind == "walk" and builds > 0, "An objective in housing must not be sent outside")
step.Zone, step.Coord.mapID, step.Coord.instanceID, step.Coord.y = 201, 201, 2, 600
for _, availability in ipairs({ false, "unknown" }) do
    canReturn = false
    if availability == "unknown" then canReturn = nil end
    builds = 0
    active = plan()
    assert(
        active.kind ~= "housing_return" and builds > 0,
        "An unavailable native return falls back to the ordinary usable transports"
    )
end
canReturn, builds = true, 0
active = plan()
assert(active.exitHousing and builds == 0)
-- A continent-only map inside the same housing world is not an exit.
start, fixture.currentMap = point(5, 12, 200), 12
nav:PollArrival()
assert(nav:GetActiveStep() == active, "A coarse map observation cannot complete housing departure")
start, fixture.currentMap = point(1, 101, 300), 101
nav:PollArrival()
assert(
    not nav:GetActiveStep() and nav.dirty and APRData[APR.PlayerID][APR.ActiveRoute] == 1,
    "Actual housing departure requests the outside journey without completing the authored objective"
)
print(
    "Housing exit: immediate native return, no invented destination, no neighborhood-triggered global builds and local-goal/unavailable fallbacks passed"
)
print(
    "Parent-map arrivals: proven outdoor continuation, city refinement, wrong maps/worlds/access and isolated-child evidence passed"
)
print(
    "APR travel time: distant and nearby approaches, cast/loading/arrival costs, movement speed and unavailable/owned actions passed"
)

-- The authored action runs before publishing its row or secure button.
APR.stepHandlers = {}
local getStepCoord = APR.GetStepCoord
dofile("APR-Core/utils/StepUtils.lua")
APR.GetStepCoord = getStepCoord
dofile("APR-Core/features/questing/StepTravelHandlers.lua")
local hearthStep = { UseHS = 22, Coord = { x = 0, y = 0 } }
function APR:GetRouteSteps() return { hearthStep, step } end
function APR:StepFilterQoL(candidate)
    return not candidate.OnlyInZones or candidate.OnlyInZones[1] == start.uiMapID
end
function APR:GetHearthstoneStepText() return "Recall" end
function APR:GetHearthstoneItemID() return 21 end
local advances, buttons = 0, 0
function APR:UpdateNextStep() advances = advances + 1 end
function APR.currentStep:AddStepButton() buttons = buttons + 1 end
C_QuestLog.IsQuestFlaggedCompleted = function() return false end
start = point(1, 101, 0)
character.bindLocation = { name = GetBindLocation(), location = point(1, 101, 550) }
step = { Zone = 101, Coord = { x = 0, y = 500, mapID = 101, instanceID = 1 } }
assert(APR.stepHandlers.UseHS(hearthStep, true, 1) and advances == 1 and buttons == 0,
    "The authored recall auto-advances when its next destination is already close")
step.Coord.y = 501
APR.stepHandlers.UseHS(hearthStep, true, 1)
assert(advances == 1 and buttons == 1, "The authored cast location is not a proximity target")
start.x, step.Coord.y = 50, 2000
assert(APR.stepHandlers.UseHS(hearthStep, false, 1) and advances == 2 and buttons == 1,
    "A nearby inn also advances an authored recall when details are hidden")
step.OnlyInZones = { 102 }
APR.stepHandlers.UseHS(hearthStep, true, 1)
assert(advances == 2 and buttons == 2, "Preserve a recall when the next step requires entering another zone")
start = nil
APR.stepHandlers.UseHS(hearthStep, true, 1)
assert(advances == 2 and buttons == 3, "Missing position does not advance the route")
