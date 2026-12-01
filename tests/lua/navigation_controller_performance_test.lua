-- Count live observations around a deliberately long, synthetic planning job.
-- The controller is real; controlled slices isolate its scheduling overhead.
local function fixture(profile, waypoint)
    local s = {
        now = 10,
        positionReads = 0,
        coordinateReads = 0,
        valueReads = 0,
        frames = 0,
        timers = {},
        position = { x = 0, y = 0, instanceID = 1, uiMapID = 101 },
    }
    local noop = function() end
    local step = { Zone = 102, Coord = { x = 0, y = 3000, instanceID = 1 } }
    if waypoint then step._mapWaypoint = true end
    local steps = { step, {} }
    function LibStub()
        return { GetLocale = function() return {} end }
    end
    function CreateFrame() return { SetScript = noop, RegisterEvent = noop } end
    function GetTime() return s.now end
    debugprofilestop = waypoint and function() return s.now * 1000 end or nil
    function UnitIsDeadOrGhost() return s.dead end
    function IsIndoors() return false end
    function IsFlyableArea() return false end
    function IsFlying() return false end
    function GetUnitSpeed() return 0, 7, 0 end
    C_Map, C_PlayerInfo, C_MountJournal = nil, nil, nil
    C_Timer = {
        NewTimer = function(delay, callback)
            local timer = {
                callback = callback,
                due = s.now + delay,
                Cancel = function(self) self.cancelled = true end,
            }
            s.timers[#s.timers + 1] = timer
            return timer
        end,
    }
    APR = {
        PlayerID = "synthetic-player",
        ActiveRoute = "synthetic-route",
        RouteQuestStepList = { ["synthetic-route"] = steps },
        settings = { profile = { enableAddon = true } },
        GAME_VERSIONS = { Forever = "forever" },
        NewModule = function() return {} end,
    }
    APRData = { [APR.PlayerID] = { [APR.ActiveRoute] = 1 } }
    function APR:GetGameVersion() return profile end
    function APR:GetCurrentStep() return step, 1, steps end
    function APR:PeekCurrentStep() return step end
    function APR:GetCurrentRouteMapIDsAndName() return { 102 }, 102 end
    function APR:GetStepCoord(value)
        s.coordinateReads = s.coordinateReads + 1
        return s.override or value.Coord, value.Zone
    end
    function APR:GetNavigationPlayerPosition()
        s.positionReads = s.positionReads + 1
        return not s.missingPosition and s.position or nil
    end
    function APR:CanAccessValue(value)
        s.valueReads = s.valueReads + 1
        return s.opaque == nil or not rawequal(value, s.opaque)
    end
    function APR:CheckNavigationZoneReady() return false end
    APR.NavigationData = { profile = profile, CanWalk = function() return true end }
    if waypoint then
        function APR.NavigationData:GetWalkingProvider()
            return { RequiresWalkingProof = function() return true end }
        end
    end
    APR.NavigationPlanner = {
        Create = function(_, request)
            local job = { request = request, slices = 0 }
            function job:Step(_, milliseconds)
                if not waypoint then
                    assert(milliseconds <= 1, "The search keeps its one-millisecond work allowance")
                end
                self.budget = milliseconds
                self.slices = self.slices + 1
                self.lastSliceMilliseconds = 0.5
                if s.onStep then s.onStep() end
                return s.resultState or "planning", s.result
            end
            function job:Cancel() self.cancelled = true end
            return job
        end,
    }
    dofile("APR-Core/features/questing/StepTransitions.lua")
    dofile("APR-Core/features/navigation/Navigation.lua")
    s.nav, s.step = APR.navigation, step
    s.nav:Update()
    assert(s.nav.search and s.nav.state == "planning")
    s.job = s.nav.search
    function s:frame(delta)
        self.now, self.frames = self.now + delta, self.frames + 1
        local pending = self.timers
        self.timers = {}
        for _, timer in ipairs(pending) do
            if not timer.cancelled then
                if timer.due <= self.now + 0.0000001 then
                    timer.callback()
                else
                    self.timers[#self.timers + 1] = timer
                end
            end
        end
    end
    return s
end

for _, profile in ipairs({ "retail", "forever" }) do
    local s = fixture(profile)
    local positions, coordinates, values, slices = s.positionReads, s.coordinateReads, s.valueReads, s.job.slices
    for _ = 1, 120 do
        s:frame(1 / 60)
    end
    local observedPositions, observedCoordinates, observedValues =
        s.positionReads - positions, s.coordinateReads - coordinates, s.valueReads - values
    assert(s.job.slices - slices == 120, "Normal 60 FPS planning still advances every frame")
    assert(
        observedPositions <= 120 and observedCoordinates <= 120,
        string.format(
            "120 pending frames must not repeat observations: %d positions, %d objectives",
            observedPositions,
            observedCoordinates
        )
    )
    assert(
        observedValues <= 4000,
        "Repeated authored/resolved coordinates must share one validation: " .. observedValues
    )
    print(
        string.format(
            "Controller %s / 120 pending slices: %d position reads, %d objective resolutions, %d value checks",
            profile,
            observedPositions,
            observedCoordinates,
            observedValues
        )
    )
    s.nav:Cancel("test_end")

    s = fixture(profile)
    slices = s.job.slices
    for _ = 1, 400 do
        s:frame(1 / 400)
    end
    assert(
        s.job.slices - slices >= 50 and s.job.slices - slices <= 100,
        "High FPS must not multiply background work; planning still makes steady progress"
    )
    assert(#s.timers == 1, "Only one continuation timer may remain pending")
    s.nav:Cancel("test_end")

    -- Mutable observations and unavailable data must still be noticed before
    -- the very next slice, despite the lower observation count.
    for _, change in ipairs({ "player", "objective", "override", "missing", "geometry", "secret" }) do
        s = fixture(profile)
        slices = s.job.slices
        if change == "player" then
            s.position.floor = 2
        elseif change == "objective" then
            s.step.Coord.y = 4000
        elseif change == "override" then
            s.override = { x = 2, y = 5, instanceID = 1 }
        elseif change == "missing" then
            s.missingPosition = true
        elseif change == "geometry" then
            APR.navigationGeometryRevision = 1
        else
            s.opaque = setmetatable({}, { __eq = function() error("Opaque comparison") end })
            s.step.Coord.floor = s.opaque
        end
        s.nav._searchTimer.callback()
        assert(
            s.job.cancelled and s.job.slices == slices and not s.nav.search and s.nav._stepCheckTimer,
            "Changed " .. change .. " retires the old candidate before advancing it"
        )
        s.nav:Cancel("test_end")
    end

    -- Sharing a snapshot is only valid when both live sources are identical.
    s = fixture(profile)
    s.override = { x = 0, y = 3000, instanceID = 1 }
    s.nav:ForceRefresh()
    s.nav:Update()
    local inputs = s.nav._routeInputs
    s.step.Coord.floor = 3
    assert(not s.nav:IsObjectiveCurrent(inputs), "A distinct authored coordinate is still validated")
    s.step.Coord.floor, s.override.floor = nil, 4
    assert(not s.nav:IsObjectiveCurrent(inputs), "A distinct resolved coordinate is still validated")
    s.nav:Cancel("test_end")

    for _, state in ipairs({ "ready", "no_path" }) do
        for _, boundary in ipairs({ "provider", "telemetry" }) do
            s = fixture(profile)
            s.resultState, s.result = state, { queue = {} }
            local function mutate() s.step.Coord.y = 4500 end
            if boundary == "provider" then
                s.onStep = mutate
            else
                APR.RecordPerformanceDuration = mutate
            end
            s.nav._searchTimer.callback()
            assert(
                s.job.cancelled and not s.nav.search and s.nav.state == "planning" and s.nav._stepCheckTimer,
                "A " .. state .. " result changed by " .. boundary .. " must replan before publication"
            )
            assert(APRData[APR.PlayerID][APR.ActiveRoute] == 1, "Cancellation cannot advance authored progress")
            s.nav:Cancel("test_end")
        end
    end

    s = fixture(profile)
    s.onStep = function() s.step.Coord.y = 4600 end
    s.nav._searchTimer.callback()
    slices = s.job.slices
    assert(not s.nav:IsNavigating(), "Unfinished work cannot publish a changed objective")
    s.nav._searchTimer.callback()
    assert(
        s.job.cancelled and s.job.slices == slices and s.nav._stepCheckTimer,
        "A mutation during unfinished work is rejected before the next slice"
    )
    s.nav:Cancel("test_end")

    s = fixture(profile)
    local oldTimer = s.nav._searchTimer
    s.onStep = function()
        s.onStep = nil
        s.nav:ForceRefresh()
        s.nav:Update()
    end
    oldTimer.callback()
    local replacement = s.nav.search
    assert(s.job.cancelled and replacement and replacement ~= s.job)
    local pending = s.nav._searchTimer
    oldTimer.callback()
    assert(
        s.nav.search == replacement and s.nav._searchTimer == pending,
        "A reentrant replacement keeps its timer and is immune to old callbacks"
    )
    s.nav:Cancel("test_end")

    s = fixture(profile)
    s.resultState = "ready"
    s.result = {
        queue = {
            {
                kind = "portal",
                from = s.position,
                to = { x = 3000, y = 0, instanceID = 1, uiMapID = 102 },
                seconds = 3,
            },
        },
        totalSeconds = 3,
    }
    s.nav._searchTimer.callback()
    assert(
        s.nav:IsNavigating() and not s.nav.search and s.nav.totalSeconds == 3,
        "An unchanged completed job still publishes its usable itinerary"
    )
    s.nav:Cancel("test_end")
end

do
    local s = fixture("forever", true)
    assert(s.job.request.previewSameWorldTransit)
    s.job.phase, s.nav.state = "search", "guiding"
    s.nav.travelPrefix = { kind = "passage" }
    -- Represent the published transit prefix while the whole trip is compared.
    s:frame(1 / 60)
    local cap = APR.NavigationConstants.Navigation.MAP_WAYPOINT_SEARCH_MAX_MS
    assert(s.job.slices == 2 and s.job.budget == cap and s.nav._searchTimer.due == s.now)
    s:frame(1 / 400)
    assert(s.job.slices == 3 and s.job.budget > 1 and s.job.budget < cap)

    s.job.phase = "probe"
    s:frame(1 / 60)
    assert(s.job.slices == 4 and s.job.budget == 1 and s.nav._searchTimer.due > s.now)
    s.nav:Cancel("test_end")
    debugprofilestop = nil
end
-- A remote pin crosses a mandatory bridge. Repricing its three walks must
-- give the controller a complete corridor while the search is still running.
do
    local s = fixture("forever", true)
    s.nav:Cancel("test_end")
    local data = APR.NavigationData
    s.step._service = true
    s.step.target = { x = 3000, y = 0, instanceID = 1, uiMapID = 102 }
    local context = { service = 1 }
    APR.Services = {
        GetStep = function() return s.step end,
        GetLabel = function() return "Destination" end,
        CaptureContext = function() return context end,
        IsContextCurrent = function(_, value) return value == context end,
    }
    local entrance = { x = 900, y = 0, instanceID = 1, uiMapID = 101 }
    local exit = { x = 1100, y = 0, instanceID = 1, uiMapID = 102 }
    function data:CanWalkJourney(a, b) return a.uiMapID == b.uiMapID end
    function data:RequiresJourneyCrossing(a, b) return not self:CanWalkJourney(a, b) end
    function data:BuildEdges()
        return { { id = "bridge", kind = "walk", from = entrance, to = exit, mandatory = true, seconds = 30 } }, {}
    end
    local provider = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
    local bend = { x = 25, y = 10, instanceID = 1, uiMapID = 101 }
    local approachJobs = 0
    local firstTurn = { x = 10, y = 8, instanceID = 1, uiMapID = 101 }
    function provider:CreateDepartureJob(from)
        local frames = 0
        return { Step = function()
            frames = frames + 1
            if frames < 5 then return "planning" end
            return "ready", { from, firstTurn }
        end }
    end
    function provider:CreatePathJob(from, to, options)
        if from.x == 0 and to.x == entrance.x then approachJobs = approachJobs + 1 end
        return { Step = function(job)
            if options.previewDeparture and not job.walkingPreview then
                job.walkingPreview = { { path = { from, bend }, departure = true } }
                return "planning"
            end
            return "ready", { path = { from, to }, seconds = math.abs(to.x - from.x) / 5 }
        end }
    end
    provider.CreatePassageJob = provider.CreatePathJob
    function data:GetWalkingProvider() return provider end
    APR.taxiData = { BuildEdges = function() return {}, {} end }
    APR.NavigationEngine = dofile("tests/lua/navigation_engine_fixture.lua").Engine
    dofile("APR-Core/features/navigation/NavigationPlanner.lua")
    -- One graph operation per frame makes the publication boundary observable.
    APR.NavigationConstants.Navigation.TIMED_OPERATION_LIMIT = 1
    s.nav:ForceRefresh()
    local requestedAt = s.now
    s.nav:Update()
    for _ = 1, 15 do
        if s.nav:IsNavigating() then break end
        s:frame(1 / 60)
    end
    assert(s.now - requestedAt <= 0.250 and s.nav:GetGuidanceTarget() == firstTurn and approachJobs == 0,
        "A traversable local bend guides within 250 ms while the mandatory crossing is still unpriced")
    for _ = 1, 2000 do
        if s.nav:GetGuidanceTarget() == bend or not s.nav.search then break end
        s:frame(1 / 60)
    end
    assert(s.nav.walkingPrefix and s.nav:GetGuidanceTarget() == bend and not s.nav.search.completePreview,
        "A verified departure can guide before the full bridge approach is priced")
    for _ = 1, 2000 do
        if not s.nav.search or s.nav.search.completePreview then break end
        s:frame(1 / 60)
    end
    assert(s.nav.search and s.nav.search.status == "planning" and s.nav.search.completePreview
        and s.nav:IsNavigating(), "A verified Forever crossing guides before optimization finishes")
    assert(approachJobs == 1, "The complete crossing reuses its measured departure")
    local queue = s.nav.queue
    assert(#queue == 3 and queue[1].to.x == entrance.x and queue[2].connectionID == "bridge"
        and queue[2].to.x == exit.x and queue[3].to.x == 3000)
    for _, step in ipairs(queue) do assert(step.path and #step.path >= 2) end
    for _ = 1, 2000 do
        if not s.nav.search then break end
        s:frame(1 / 60)
    end
    assert(not s.nav.search and s.nav:IsNavigating() and s.nav.queue[2].connectionID == "bridge",
        "Finishing the comparison keeps the mandatory crossing available")
    s.nav:Cancel("test_end")

    local cancelled
    function provider:CreateDepartureJob()
        return {
            Step = function() return "planning" end,
            Cancel = function() cancelled = true end,
        }
    end
    local slow = APR.NavigationPlanner:Create({ previewLocalDeparture = true, walkingProvider = provider })
    for _ = 1, 60 do
        if slow.phase == "prepare" then break end
        slow:Step(1, 1)
    end
    assert(cancelled and slow.phase == "prepare" and not slow.localDeparturePreview,
        "An unresolved local floor yields to ordinary routing without publishing a direction")
end
print(
    "Controller overhead: bounded observations, high-FPS scheduling, live mutations, reentrancy and publication passed"
)
