local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local root = "APR-Core/libs/LibAPRNavigation-1.0/"

for _, profile in ipairs({ "forever", "retail" }) do
    LibStub = nil
    local lib = F.load()
    dofile(root .. "Geography.lua")
    if profile == "retail" then
        function GetBuildInfo() return "99.0.0", "1", nil, 990000 end
        assert(lib:MatchesGeneratedTerrain("retail", "99.0.0.1"))
    end
    local maps = {
        [100] = { mapType = 3, parentMapID = 101 },
        [101] = { mapType = 2, parentMapID = 0 },
        [102] = { mapType = 5, parentMapID = 100 },
        [103] = { mapType = 5, parentMapID = 102 },
    }
    local owner = setmetatable({
        profile = profile,
        config = { IsolatedAreas = { [102] = "floor:102" } },
        env = { getMapInfo = function(id) return maps[id] end },
    }, lib.Instance)
    local function point(x, y, uiMapID, indoors, z)
        local position = F.point(x, y, z)
        position.uiMapID, position.indoors = uiMapID, indoors
        return owner:NormalizeLocation(position)
    end
    local function building(closed)
        local map = F.map({ wall = true, disconnected = closed })
        map.class = { string.rep("E", 32) .. string.rep("A", 32) }
        return map
    end
    local start = point(2, 5, 103, true)
    local goal = point(5, 5, 100, false, 0)
    local room = point(1, 5, 102, true)
    lib:RegisterTerrainData(profile, 900, building(false), 1)
    local provider = assert(owner:GetWalkingProvider())
    assert(not owner:CanWalk(start, goal), "The general access graph still sees a floor boundary")
    assert(not provider:CreateExitJob(goal, start), "Outdoor starts do not schedule an exit")
    assert(F.finish(provider:CreateExitJob(start, room), 1) == "no_path", "An indoor target keeps its local route")

    APR = {}
    dofile("APR-Core/features/navigation/NavigationPlanner.lua")
    local request = {
        start = start, goal = goal, previewBuildingExit = true, walkingProvider = provider, data = owner,
    }
    local job = APR.NavigationPlanner:Create(request)
    local status, result
    repeat status, result = job:Step(1, 10) until status ~= "planning"
    assert(status == "ready" and result.exitPrefix and #result.segments == 1)
    local route = result.segments[1]
    assert(route.kind == "walk" and route.indoorExit and route.to.uiMapID == 100 and not route.to.indoors)
    assert(route.from.z == 0 and start.z == nil)
    F.near(route.to.x, F.point(4, 7).x)
    F.near(route.to.y, F.point(4, 7).y)
    for i = 2, #route.path do
        assert(provider:CanFollowWalkingSegment(route.path[i - 1], route.path[i]))
    end

    -- A proved building exit is a fallback for journeys with a potentially
    -- faster portal inside the room, including destinations in the same world.
    dofile(root .. "Search.lua")
    local remote = { instanceID = 901, uiMapID = 104, x = 10, y = 10 }
    local distant = { instanceID = route.from.instanceID, uiMapID = 105, x = 6000, y = 6000, indoors = false }
    for _, destination in ipairs({ remote, distant }) do
        local portal = { id = "room-portal", kind = "portal", from = route.from, to = destination, seconds = 4 }
        for _, available in ipairs({ true, false }) do
            local journey = APR.NavigationPlanner:Create({
                start = route.from, goal = destination, previewBuildingExit = true, walkingProvider = provider,
                compareTravelPreview = destination == distant,
                engine = lib.Engine, canWalk = function(a, b) return owner:CanWalk(a, b) end,
                data = { BuildEdges = function() return available and { portal } or {} end },
                taxiData = { BuildEdges = function() return {} end },
                prepareSegment = function(segment) return segment end,
            })
            local counted = 0
            repeat
                status, result = journey:Step(512, 10)
                counted = counted + 1
                assert(counted < 1000)
            until status ~= "planning"
            assert(status == "ready")
            if available then
                assert(result.totalSeconds == 4 and result.segments[1].id == "room-portal")
            else
                assert(result.exitPrefix and result.segments[1].indoorExit)
            end
        end
    end

    local locale = LibStub:NewLibrary("AceLocale-3.0", 1)
    function locale:GetLocale() return {} end
    local position, context = start, {}
    local function noop() end
    function CreateFrame() return { RegisterEvent = noop, SetScript = noop } end
    function IsIndoors() return position.indoors end
    APR.ActiveRoute, APR.NavigationData = "fixture", owner
    APR.settings = { profile = { enableAddon = true } }
    APR.GAME_VERSIONS = { Forever = "forever" }
    function APR:GetGameVersion() return profile end
    function APR:NewModule() return {} end
    function APR:IsStepContextCurrent(value) return value == context end
    function APR:GetNavigationPlayerPosition() return position end
    function APR:GetCurrentStep() return nil end
    dofile("APR-Core/features/navigation/Navigation.lua")
    dofile("APR-Core/features/navigation/Preview.lua")
    local nav = APR.navigation
    nav.context, nav.search, nav.start, nav.destination = context, job, start, goal
    nav.Notify, nav.Render = noop, noop
    function nav:HasPlanningInputsChanged() return false end
    function nav:RequestUpdate() self.replans = (self.replans or 0) + 1 end
    nav:RunPlanningSearch({
        context = context, generation = nav.generation, data = owner, start = start, goal = goal,
        step = {}, walkingProvider = provider, updateStartedAt = 0,
    })
    assert(nav.travelPrefix == nav:GetActiveStep() and nav:IsItineraryValid() and not nav.search)
    position = point(4, 7, 100, false)
    nav:PollArrival()
    assert(nav.replans == 1 and not nav.travelPrefix, "Outdoor observation replans to the original objective")

    lib:RegisterTerrainData(profile, 900, building(true), 2)
    assert(F.finish(provider:CreateExitJob(start, goal), 1) == "no_path", "A sealed wall cannot create an exit")

    local stacked = building(false)
    stacked.floor[1] = "AAB" .. F.number(2 * 8 + 5, 3) .. "BB" .. F.number(2068, 2) .. "AAAAA"
    stacked.class[1] = stacked.class[1] .. "E"
    lib:RegisterTerrainData(profile, 900, stacked, 3)
    local waiting, unresolved = F.finish(provider:CreateExitJob(start, goal), 1)
    assert(waiting == "waiting_data" and not unresolved.path and #unresolved.exitPreview > 2,
        "An exit on only one plausible floor cannot justify guessing an altitude")
    position = start
    job = APR.NavigationPlanner:Create(request)
    repeat status = job:Step(1, 10) until status ~= "planning"
    assert(status == "waiting_data" and job.exitPreview)
    nav.context, nav.search, nav.start, nav.destination, nav.waitingData = context, job, start, goal, true
    nav:SearchFailed()
    local waitingPoints = APR.navigationPreview:GetPoints()
    assert(not nav:GetActiveStep() and waitingPoints[1].breakBefore and waitingPoints[#waitingPoints].estimated,
        "With no shared chord, the whole exit remains visible as a detached estimate")
    assert(F.finish(provider:CreateExitJob(point(2, 5, 103, true, 0), goal), 1) == "ready",
        "A fresh altitude observation can resume the same request")

    local smallCells = F.map()
    local cells, layers = 32, {}
    for column = 14, 15 do
        layers[#layers + 1] = F.number(column * cells + 14, 3) .. "BB"
            .. F.number(2068, 2) .. F.number(column == 14 and 1 or 2, 2)
    end
    smallCells.cells = cells
    smallCells.grid = { string.rep("Q", cells ^ 2) }
    smallCells.height = { string.rep("X", cells ^ 2) }
    smallCells.class = { string.rep("E", 16 * cells) .. string.rep("A", 16 * cells) .. "EE" }
    smallCells.floor = { "AAC" .. table.concat(layers) .. "AAA" }
    lib:RegisterTerrainData(profile, 900, smallCells, 4)
    local ambiguous = owner:NormalizeLocation({
        x = 14.5 * F.cellSize / 4, y = 14.5 * F.cellSize / 4, instanceID = 900, uiMapID = 103, indoors = true,
    })
    local sharedState, shared = F.finish(provider:CreateExitJob(ambiguous, goal), 1)
    assert(sharedState == "ready" and not shared.exterior and shared.path[2].sharedFloorChord)
    assert(shared.exitPreview[#shared.exitPreview].indoors == false)
    F.near(shared.path[2].x, 15.5 * F.cellSize / 4)
    assert(provider:CanFollowWalkingSegment(ambiguous, shared.path[2]),
        "The first arrow is safe on both floors even though they do not share an exit")
    local observed = owner:NormalizeLocation(ambiguous)
    observed.z = 0
    assert(provider:GetWalkingObservationHeight(shared.path[2], observed) == 0,
        "A movement chord can carry a prior floor observation without guessing")

    position, request.start = ambiguous, ambiguous
    job = APR.NavigationPlanner:Create(request)
    repeat status = job:Step(1, 10) until status ~= "planning"
    nav.context, nav.search, nav.start, nav.destination = context, job, ambiguous, goal
    nav:RunPlanningSearch({
        context = context, generation = nav.generation, data = owner, start = ambiguous, goal = goal,
        step = {}, walkingProvider = provider, updateStartedAt = 0,
    })
    local active, points = nav:GetActiveStep(), APR.navigationPreview:GetPoints()
    assert(#nav.queue == 1 and #active.path == 2 and nav:GetGuidanceTarget() == active.path[2])
    assert(#points == 1 + #active.exitPreview.path and not points[1].estimated
        and points[2].breakBefore and points[#points].uiMapID == ambiguous.uiMapID,
        "The map shows the entire candidate while the arrow uses only the verified chord")
    for i = 2, #points do
        assert(points[i].estimated and points[i].exitPreview and points[i].terrainBend)
    end

    -- A real transport arrival can distinguish this floor even when the
    -- whole itinerary starts and ends in the same world and Z is absent.
    local landing = owner:NormalizeLocation(ambiguous)
    landing.z = 0
    local follow = { kind = "walk", from = landing, to = goal }
    local crossing = { kind = "portal", from = remote, to = landing, departureSeen = true }
    nav.travelPrefix, nav.waypointJourney = nil, false
    nav.queue, nav.cursor, nav.state = { crossing, follow }, 1, "guiding"
    nav:PollArrival()
    assert(nav:GetActiveStep() == follow and ambiguous.z == nil)
    local observedLanding = nav:ObserveWalkingPosition(ambiguous, provider)
    assert(observedLanding.z == landing.z, "Keep the confirmed floor across a replan")
    local landedState, landedExit = F.finish(provider:CreateExitJob(observedLanding, goal), 1)
    assert(landedState == "ready" and landedExit.exterior, "Leave the building from the proven arrival floor")
    nav:BeginWorldLoading("PLAYER_LEAVING_WORLD")
    assert(nav:ObserveWalkingPosition(ambiguous, provider).z == nil, "World loading invalidates floor continuity")
end

print("Building exits: connected door, sealed wall, stacked floor, and planner prefix passed on both profiles")
