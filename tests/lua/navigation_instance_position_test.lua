-- World-only interiors and coordinate-restricted instances are different
-- observations. Neither can borrow coordinates from the guide or an entrance.
local noop = function() end
for _, profile in ipairs({ "retail", "forever" }) do
    local f = dofile("tests/lua/navigation_fixture.lua")
    f.profile = profile
    local nativeMap, observedID, observedKind = nil, 73, "none"
    local instanceName = "Invented interior"
    function GetInstanceInfo()
        return instanceName, observedKind, 0, "", 5, 0, false, observedID
    end
    C_Map.GetBestMapForUnit = function() return nativeMap end
    local mapToWorld, worldToMap = C_Map.GetWorldPosFromMapPos, C_Map.GetMapPosFromWorldPos
    C_Map.GetWorldPosFromMapPos = function(id, point)
        if id == 83002 then return 74, { x = point.x * 1000, y = point.y * 1000 } end
        return mapToWorld(id, point)
    end
    C_Map.GetMapPosFromWorldPos = function(id, point, hint)
        if id == 0 then return worldToMap(id, point, hint) end
    end
    f.maps[83002] = { mapID = 83002, mapType = 4, parentMapID = 0, name = "Invented dungeon map" }
    local cityMap, cityArea, delveMap = 83003, 83004, 83005
    f.maps[delveMap] = { mapID = delveMap, mapType = 4, parentMapID = 0, name = "Invented delve" }
    f.translations = setmetatable(
        { LEAVE_INSTANCE = "Leave the instance: %s", ENTER_IN = "Enter the %s: %s", DUNGEON = "dungeon" },
        { __index = function(_, key) return key end }
    )
    local data = f:Load({
        config = {
            UnmappedInstances = { [73] = true, [75] = true, [77] = true },
            MapRemaps = { [2395] = {
                { instanceID = 77, mapID = 83006, minX = 300, maxX = 400, minY = 30, maxY = 50 },
            } },
            IndoorMapAreas = profile == "forever" and { [cityMap] = cityArea } or nil,
            ObservedAreaFloors = profile == "forever" and {
                [cityMap] = { {
                    areaID = cityArea, instanceID = 0, z = -22, indoors = true,
                    minX = 510, maxX = 518, minY = 600, maxY = 606,
                } },
            } or nil,
        },
        entrances = {
            {
                id = "invented-dungeon",
                kind = "dungeon",
                reviewStatus = "confirmed",
                instanceID = 74,
                interiorMapIDs = { 83002 },
                exterior = { instanceID = 0, uiMapID = 2395, x = 500, y = 600 },
            },
            {
                id = "invented-delve", kind = "delve", reviewStatus = "confirmed", instanceID = 76,
                interiorMapIDs = { delveMap },
                exterior = { instanceID = 0, uiMapID = 2395, x = 515, y = 605, z = -12 },
                approach = {
                    { instanceID = 0, uiMapID = 2395, x = 492, y = 610, z = 0 },
                    { instanceID = 0, uiMapID = 2395, x = 515, y = 605, z = -12 },
                },
                interiorExit = { space = "world", instanceID = 76, uiMapID = delveMap, x = 80, y = 40, z = 4 },
            },
        },
        connections = {
            {
                id = "invented-world-only-exit",
                kind = "passage",
                seconds = 5,
                from = { instanceID = 73, x = 130, y = 40 },
                to = { instanceID = 0, uiMapID = 2395, x = 500, y = 600 },
            },
        },
    })
    -- This fixture exercises instance observations with invented coordinates.
    data.useTerrainNavigation = false
    f.player = { x = 30, y = 40, z = -5, instanceID = 73 }
    APR.Debug = noop
    dofile("APR-Core/utils/Utils.lua")
    dofile("APR-Core/utils/NavigationZones.lua")
    dofile("APR-Core/utils/StepUtils.lua")
    local position = APR:GetNavigationPlayerPosition()
    assert(position and position.uiMapID == nil and position.instanceID == 73 and position.x == 30 and position.y == 40)
    assert(APR:GetPlayerMapID() == nil, "A world identity is never a fabricated UI map ID")
    local localGoal = data:NormalizeLocation({ instanceID = 73, x = 200, y = 40 })
    assert(localGoal.uiMapID == nil and data:CanWalk(position, localGoal))
    local parentGoal = data:NormalizeLocation({ instanceID = 73, uiMapID = 2395, x = 200, y = 40 })
    assert(parentGoal.uiMapID == 2395)
    assert(not data:CanWalk(parentGoal, { instanceID = 0, uiMapID = 2395, x = 200, y = 40 }))
    assert(not data:CanWalk(parentGoal, { instanceID = 73, x = 200, y = 40, floor = 1 }))
    assert(not data:CanWalk(parentGoal, { instanceID = 73, x = 200, y = 40, region = "separate" }))
    if profile == "retail" then
        assert(data:CanWalk(position, parentGoal) and data:CanWalk(parentGoal, localGoal),
            "A scenario retaining outdoor artwork is reachable from its world-only position")
        local vault = data:NormalizeLocation({ instanceID = 77, uiMapID = 2395, x = 200, y = 40 })
        assert(data:CanWalk(vault, { instanceID = 77, x = 200, y = 40 }))
        f.maps[83006] = { mapID = 83006, mapType = 4, parentMapID = 2395 }
        local room = data:NormalizeLocation({ instanceID = 77, uiMapID = 2395, x = 300, y = 40 })
        assert(room.uiMapID == 83006 and not data:CanWalk(vault, room),
            "A mapped interior stays separate from the unmapped part of the same instance")
        assert(data:CanWalk(room, { instanceID = 77, x = 350, y = 40 }))
    else
        assert(not data:CanWalk(position, parentGoal), "A native Classic map keeps its own region")
    end
    assert(not data:CanWalk(position, { instanceID = 75, x = 200, y = 40 }))
    assert(not data:CanWalk(position, { instanceID = 0, uiMapID = 2395, x = 200, y = 40 }))
    assert(not data:CanWalk(position, { instanceID = 73, x = 200, y = 40, accessKey = "locked" }))
    local report = APR:GetZoneDetectionReport()
    assert(
        report.worldInstanceID == 73
            and report.instanceName == instanceName
            and report.mapSource == "unavailable"
            and report.coordinatesAvailable == true
    )

    local step = { PickUp = { 930011 }, Zone = 2395, Coord = { x = 600, y = 500 } }
    local steps, timers, rows = { step }, {}, {}
    APR.PlayerID, APR.ActiveRoute = "player", "invented-guide"
    APR.RouteQuestStepList = { [APR.ActiveRoute] = steps }
    APR.settings = { profile = { enableAddon = true } }
    APR.GAME_VERSIONS = { Forever = "forever" }
    APRData = { player = { [APR.ActiveRoute] = 1 } }
    function APR:NewModule() return {} end
    function APR:GetGameVersion() return profile end
    function APR:GetCurrentStep() return step, 1, steps end
    function APR:GetCurrentRouteMapIDsAndName() return { 2395 }, 2395 end
    function APR:GetScenarioStepTarget() return nil end
    function APR:GetScenarioMapIDForStep() return nil end
    function APR:IsInScenarioStep() return false end
    function UnitIsDeadOrGhost() return false end
    function UnitOnTaxi() return false end
    function GetUnitSpeed() return 0, 5, 0 end
    function GetMoney() return 0 end
    APR.event, APR.SendMessage = { QueueStepRefresh = noop }, noop
    APR.Arrow = { SetArrowActive = function(self, active) self.Active = active end, SetCoord = noop }
    APR.currentStep = { questsList = rows, pendingRemoval = {}, questsExtraTextList = {} }
    function APR.currentStep:AddQuestSteps(key, text, id) rows[key .. "-" .. id] = { text = text } end
    function APR.currentStep:FlushPendingContainers()
        for key in pairs(self.pendingRemoval) do
            rows[key] = nil
        end
        self.pendingRemoval = {}
    end
    APR.taxiData = { BuildEdges = function() return {} end }
    C_Timer = {
        NewTimer = function(_, callback)
            local timer = { callback = callback, Cancel = function(self) self.cancelled = true end }
            timers[#timers + 1] = timer
            return timer
        end,
    }
    dofile("APR-Core/features/questing/StepTransitions.lua")
    dofile("APR-Core/features/navigation/NavigationPlanner.lua")
    local createFrame, navFrame = CreateFrame
    CreateFrame = function(...)
        navFrame = createFrame(...)
        return navFrame
    end
    dofile("APR-Core/features/navigation/Navigation.lua")
    local nav = APR.navigation
    local function drain()
        local count = 0
        while #timers > 0 do
            local timer = table.remove(timers, 1)
            if not timer.cancelled then timer.callback() end
            count = count + 1
            assert(count < 200, "Controlled navigation has bounded work")
        end
    end
    local function update()
        APR:InvalidatePlayerZoneCache()
        nav:ForceRefresh()
        nav:Update()
        drain()
    end
    update()
    assert(
        nav:IsNavigating() and nav.queue[2].connectionID == profile .. ":invented-world-only-exit:forward",
        "A world-only interior guides through its declared exit"
    )
    assert(
        nav.queue[1].to.x == 130 and nav.queue[1].to.y == 40,
        "Exit guidance uses the recorded doorway, not the target city's coordinates"
    )
    f.player.x = 130
    nav:PollArrival()
    nav:PollArrival()
    nativeMap, observedID, f.player = 2395, 0, { x = 500, y = 600, instanceID = 0 }
    nav:PollArrival()
    update()
    assert(nav:GetState() == "ready" and APR.IsInRouteZone, "Outdoor navigation resumes after crossing the exit")

    -- No coordinate API result can be replaced with an entrance landing.
    nativeMap, observedID, observedKind, f.player = nil, 74, "party", {}
    update()
    report = APR:GetZoneDetectionReport()
    assert(report.worldInstanceID == 74 and report.instanceType == "party" and report.coordinatesAvailable == false)
    assert(APR:GetNavigationPlayerPosition() == nil and APR:GetPlayerMapID() == nil)
    assert(nav:GetState() == "instance" and nav.reason == "instance_exit" and not APR.IsInRouteZone)
    assert(
        nav.queue[1].mandatory and nav.queue[1].kind == "instance_exit" and not nav.queue[1].Coord
            and nav.search == nil and nav.start == nil,
        "A known but unpositioned instance prompts a mandatory exit without a fabricated coordinate"
    )
    assert(
        rows["01_NAVIGATION_PATH-0"].text == "Leave the instance: Invented interior",
        "The localized placeholder receives the instance name without appended parentheses"
    )
    f.translations.LEAVE_INSTANCE = "Quitter l'instance : %s"
    instanceName = "Intérieur inventé"
    update()
    assert(rows["01_NAVIGATION_PATH-0"].text == "Quitter l'instance : Intérieur inventé")
    for _, missing in ipairs({ false, "" }) do
        instanceName = missing or nil
        update()
        assert(
            rows["01_NAVIGATION_PATH-0"].text == "Quitter l'instance : Unknown",
            "A missing instance name still consumes the localized placeholder"
        )
    end
    f.translations.LEAVE_INSTANCE, instanceName = "Leave the instance: %s", "Invented interior"
    update()
    assert(APRData.player[APR.ActiveRoute] == 1, "An exit instruction cannot complete an authored objective")
    local generation = nav.generation
    for _ = 1, 20 do
        navFrame.OnUpdate(navFrame, 0.5)
        drain()
    end
    assert(nav.generation == generation, "Stable coordinate restrictions do not replan forever")

    for _, kind in ipairs({ "party", "raid", "scenario", "pvp", "arena", "invented_instance_type" }) do
        observedKind = kind
        nativeMap, f.player = nil, {}
        step.Zone, step.Coord = 2395, { x = 600, y = 500 }
        update()
        local observed = APR:GetNavigationPlayerContext()
        assert(
            observed.isInstance and observed.instanceType == kind and not observed.coordinatesAvailable,
            "Every non-outdoor instance type retains its public identity on " .. profile .. ": " .. kind
        )
        assert(
            nav:GetState() == "instance" and not APR.IsInRouteZone and not nav.search and #nav.queue == 1
                and nav.queue[1].mandatory and not nav.queue[1].Coord,
            "A restricted exterior objective cannot plan an invented position: " .. kind
        )
        assert(
            rows["01_NAVIGATION_PATH-0"].text == "Leave the instance: Invented interior",
            "Every instance kind formats its exit name without placeholders or parentheses: " .. kind
        )
        local stable = nav.generation
        for _ = 1, 3 do
            navFrame.OnUpdate(navFrame, 0.5)
            drain()
        end
        assert(nav.generation == stable, "A restricted instance does not continually replan: " .. kind)

        nativeMap, step.Zone, step.Coord = 83002, 83002, { x = 40, y = 330 }
        update()
        assert(
            nav:GetState() == "instance" and APR.IsInRouteZone and next(rows) == nil,
            "Local objectives remain visible in every instance kind: " .. kind
        )
        assert(APRData.player[APR.ActiveRoute] == 1, "Instance identity alone never completes a quest")

        -- A normal outdoor observation must recover without another forced
        -- refresh or loading event, even after a mapless/restricted visit.
        nativeMap, observedID, observedKind = 2395, 0, "none"
        f.player = { x = 500, y = 600, instanceID = 0 }
        step.Zone, step.Coord = 2395, { x = 600, y = 500 }
        navFrame.OnUpdate(navFrame, 0.5)
        drain()
        assert(
            nav:GetState() == "ready" and APR.IsInRouteZone and not nav.instanceContext,
            "Outdoor navigation recovers after every instance kind: " .. kind
        )
        observedID = 74
    end
    observedKind, nativeMap = "party", 83002
    f.player = {}
    step.Zone, step.Coord = 83002, { x = 40, y = 330 }
    update()
    assert(
        nav:GetState() == "instance" and APR.IsInRouteZone and next(rows) == nil,
        "Local dungeon objectives stay visible without an unnecessary exit or loading message"
    )
    assert(APRData.player[APR.ActiveRoute] == 1)

    -- Coordinates can become available without another loading event.
    f.player = { x = 30, y = 40, instanceID = 74 }
    navFrame.OnUpdate(navFrame, 0.5)
    drain()
    assert(nav:GetState() == "ready" and APR.IsInRouteZone)
    if profile == "retail" then
        step.Zone, step.Coord = 2395, { x = 600, y = 500 }
        update()
        assert(nav:GetState() == "instance" and nav.queue[1].kind == "instance_exit" and not nav.queue[1].Coord
            and not nav.search, "Available local coordinates do not trigger an exterior path through an unverified dungeon")
    end
    f.player, nativeMap = {}, nil
    step.Zone, step.Coord = 2395, { x = 600, y = 500 }
    update()
    nav:BeginWorldLoading("LOADING_SCREEN_ENABLED")
    observedID, observedKind = nil, nil
    nav:Update()
    assert(nav.worldLoading, "Incomplete loading observations never prove an exit")
    nativeMap, observedID, observedKind, f.player = 2395, 0, "none", { x = 500, y = 600, instanceID = 0 }
    nav:EndWorldLoading("LOADING_SCREEN_DISABLED")
    drain()
    assert(nav:GetState() == "ready" and APR.IsInRouteZone and not nav.instanceContext)

    nativeMap, f.player, observedID, observedKind = nil, {}, nil, "party"
    assert(APR:GetNavigationPlayerContext() == nil, "A missing instance ID stays genuinely pending")
    observedID = 74
    APR.CanAccessValue = function(_, value) return value ~= 74 end
    assert(APR:GetNavigationPlayerContext() == nil, "Unreadable instance identities are never used")
    APR.CanAccessValue = nil
    observedID, observedKind, f.player = 74, "party", { x = 10, y = 20, instanceID = 0 }
    local changed = APR:GetNavigationPlayerContext()
    assert(
        changed.instanceID == 0 and not changed.isInstance and not changed.instanceName,
        "Late instance metadata cannot relabel a fresh outdoor position"
    )
    observedID, observedKind = 0, "none"
    changed = APR:GetNavigationPlayerContext()
    assert(not changed.isInstance, "Outdoor identity never becomes an instance on either client")
    observedKind = ""
    assert(not APR:GetNavigationPlayerContext().isInstance, "An empty instance type is not evidence of an interior")

    nativeMap, observedKind = cityMap, "none"
    f.player = { x = 500, y = 600, z = 0, instanceID = 0 }
    step.Zone = cityMap
    local zone = C_Map.GetAreaInfo(cityArea)
    function GetRealZoneText() return zone end
    local player = APR:GetNavigationPlayerPosition()
    assert(player.uiMapID == cityMap and not IsIndoors())
    if profile == "forever" then
        assert(player.z == nil and player.indoors == true, "The live area can identify an interior without altitude")
        update()
        assert(nav.start.indoors == true, "Planning preserves the area even when the generic indoor flag is false")
        assert(not nav:HasPlanningInputsChanged(player), "The same live area keeps the current plan")
        local matchingZone = zone
        zone = "Invented surrounding terrain"
        player = APR:GetNavigationPlayerPosition()
        assert(player.uiMapID == cityMap and player.indoors == nil, "Overlapping artwork alone is insufficient")
        assert(nav:HasPlanningInputsChanged(player), "A real area change invalidates guidance at identical coordinates")
        zone = matchingZone
        f.player.z = 731
        player = APR:GetNavigationPlayerPosition()
        assert(player.z == 731 and player.indoors == nil, "An observed altitude remains authoritative")
        f.player.z, zone = 0, nil
        assert(APR:GetNavigationPlayerPosition().indoors == nil, "Missing area text does not identify an interior")
        zone = matchingZone
        APR.CanAccessValue = function(_, value) return value ~= matchingZone end
        assert(APR:GetNavigationPlayerPosition().indoors == nil, "Restricted area text does not identify an interior")
        APR.CanAccessValue = nil
    else
        assert(player.z == 0 and player.indoors == nil, "Retail retains its native position")
        nativeMap, observedID, observedKind = 2395, 0, "none"
        step.Zone = 2395
        APR.currentStep.RemoveStepContentPreservingNavigationUi = noop
        dofile("APR-Core/features/navigation/Services.lua")
        local project = data.env.mapToWorld
        data.env.mapToWorld = function(map, x, y)
            if map ~= 83002 then return project(map, x, y) end
        end
        local pin = assert(data:ResolveMapWaypoint(83002, 0.4, 0.4))
        assert(pin.uiMapID == 2395 and pin.interiorMapID == 83002 and pin.x == 500 and pin.y == 600)
        f.player.x = 450
        assert(APR.Services:StartWaypoint(pin))
        drain()
        assert(nav.destination.x == 500 and nav.destination.instanceID == 0 and nav:IsNavigating())
        f.player.x = 500
        nav:PollArrival()
        drain()
        assert(nav:GetState() == "instance" and nav:GetActiveStep().kind == "instance_entry"
            and nav:GetActiveStep().mandatory and APR.Services:GetStep(),
            "A map click without projection stops at the confirmed entrance until the player crosses")
        assert(rows["01_NAVIGATION_PATH-0"].text == "Enter the dungeon: Invented dungeon map")
        assert(APR.Services:StartWaypoint(pin) and not nav.search and nav:GetActiveStep().kind == "instance_entry",
            "Selecting a pin at the confirmed doorway gives the entry instruction immediately")
        nativeMap, observedID, observedKind, f.player = nil, 74, "party", {}
        navFrame.OnUpdate(navFrame, 0.5)
        drain()
        assert(not APR.Services:GetStep() and nav:GetActiveStep().kind == "instance_exit",
            "World identity confirms entry and the next exterior objective prompts exit")
        data.env.mapToWorld = project

        data.env.mapToWorld = function(map, x, y)
            if map ~= delveMap then return project(map, x, y) end
        end
        local delvePin = assert(data:ResolveMapWaypoint(delveMap, 0.4, 0.4))
        local terminal = assert(data:GetEntranceForMap(delveMap)).position
        assert(terminal.noAutoconnect and not data:CanWalk(
            { uiMapID = 2395, instanceID = 0, x = 515, y = 605, z = -12 }, terminal
        ), "Arrival at a passage terminal must keep the planner's mandatory approach")
        nativeMap, observedID, observedKind = 2395, 0, "none"
        for _, observed in ipairs({
            { x = 515, z = 5 },
            { x = 515 },
            { x = 512, z = -12 },
            { x = 515, z = -12, entry = true },
        }) do
            f.player = { x = observed.x, y = 605, z = observed.z, instanceID = 0 }
            assert(APR.Services:StartWaypoint(delvePin))
            drain()
            local arrival = nav:GetActiveStep()
            if observed.entry then
                assert(arrival and arrival.kind == "instance_entry" and arrival.mandatory and not nav.search,
                    "A confirmed approach terminal at the observed height publishes entry")
            else
                assert(not arrival or arrival.kind ~= "instance_entry",
                    "An overlapping, unresolved or unproven location cannot confirm an approach terminal")
            end
            assert(APR.Services:GetStep(), "The instance's own world identity still confirms passage")
        end
        APR.Services:Cancel()
        data.env.mapToWorld = project

        local provider, getProvider = {}, data.GetWalkingProvider
        function provider:HasWalkingCoverage() return true end
        function provider:CreatePathJob(from, to)
            assert(to.x == 80 and to.instanceID == 76)
            return { Step = function() return "ready", { path = { from, to } } end }
        end
        data.GetWalkingProvider = function() return provider end
        nativeMap, observedID, observedKind = delveMap, 76, "scenario"
        f.player = { x = 700, y = 40, z = 4, instanceID = 76 }
        update()
        assert(nav:GetActiveStep().kind == "instance_exit" and nav:GetActiveStep().mandatory)
        navFrame.OnUpdate(navFrame, 0.5)
        assert(nav:GetState() == "instance" and not nav.search and not nav:GetGuidanceTarget(), "A distant exit shows text immediately")
        f.player.x = 70
        navFrame.OnUpdate(navFrame, 0.5)
        assert(nav:IsNavigating() and nav:GetGuidanceTarget().x == 80 and nav.queue[2].kind == "instance_exit",
            "A nearby, proved delve doorway gets walking guidance before the mandatory exit")
        f.player.x = 80
        nav:PollArrival()
        assert(nav:GetState() == "instance" and nav:GetActiveStep().kind == "instance_exit"
            and APRData.player[APR.ActiveRoute] == 1, "Reaching the doorway does not complete the mandatory exit")
        data.GetWalkingProvider = getProvider
        f.player.x = 700
        update()
        navFrame.OnUpdate(navFrame, 0.5)
        local direct = nav:GetActiveStep()
        assert(direct.kind == "walk" and not direct.path and direct.to.x == 80 and direct.to.y == 40
            and nav:GetGuidanceTarget() == direct.to and direct.Coord.x == 40 and direct.Coord.y == 80,
            "Without a terrain graph the arrow points straight to the known interior doorway")
        assert(nav.queue[2].kind == "instance_exit" and nav.queue[2].mandatory)
        f.player.x = 80
        nav:PollArrival()
        assert(nav:GetState() == "instance" and nav:GetActiveStep().kind == "instance_exit"
            and APRData.player[APR.ActiveRoute] == 1, "The straight approach still requires the actual exit")
        nativeMap, observedID, observedKind, f.player = 2395, 0, "none", { x = 500, y = 600, instanceID = 0 }
        navFrame.OnUpdate(navFrame, 0.5)
        drain()
        assert(nav:GetState() == "ready" and not nav.instanceContext)

        local create = APR.NavigationPlanner.Create
        local budget = APR.NavigationConstants.Navigation.WAYPOINT_DIAGNOSTIC_SLICES
        local accessible, diagnostic, cancelled = 0, 0, false
        APR.NavigationPlanner.Create = function(_, request)
            return {
                request = request, phase = "search",
                Step = function(job)
                    if accessible <= budget then
                        accessible = accessible + 1
                    else
                        job.phase, job.searchFailed = "explain", true
                        diagnostic = diagnostic + 1
                    end
                    return "planning"
                end,
                Cancel = function() cancelled = true end,
            }
        end
        assert(APR.Services:StartWaypoint({ x = 7000, y = 600, instanceID = 0, uiMapID = 2395 }))
        drain()
        assert(accessible > budget and diagnostic == budget and cancelled and not nav.search
            and nav.lastPlanning.explanationStopped and nav:GetState() == "no_path" and APR.Services:GetStep(),
            "Free pins bound diagnostic work after the accessible search has genuinely failed")
        APR.NavigationPlanner.Create = create
        APR.Services:Cancel()
        drain()

        local mapReads, projectedWorld = 0, 76
        C_Map.GetPlayerMapPosition = function(map, unit)
            assert(map == delveMap and unit == "player")
            mapReads = mapReads + 1
            return { x = 0.2, y = 0.4 }
        end
        data.env.mapToWorld = function(map, u, v)
            assert(map == delveMap and u == 0.2 and v == 0.4)
            return projectedWorld, 70, 40
        end
        nativeMap, observedID, observedKind, f.player = delveMap, 76, "scenario", {}
        local mapPosition = assert(APR:GetNavigationPlayerPosition())
        assert(mapPosition.x == 70 and mapPosition.y == 40 and not mapPosition.z and mapReads == 1,
            "A matching unmasked delve projection recovers XY, with no inferred floor height")
        projectedWorld = 74
        assert(not APR:GetNavigationPlayerPosition() and mapReads == 2, "Wrong-world projections cannot supply player XY")
        nativeMap, observedID, observedKind = 83002, 74, "party"
        assert(not APR:GetNavigationPlayerPosition() and mapReads == 2, "Dungeon coordinates remain private")
        C_Map.GetPlayerMapPosition, data.env.mapToWorld = nil, project
    end
    if profile == "forever" then
        local getSubZone = GetSubZoneText
        local subzone = C_Map.GetAreaInfo(cityArea)
        function GetSubZoneText() return subzone end
        f.player = { x = 514, y = 603, z = 0, instanceID = 0 }
        player = APR:GetNavigationPlayerPosition()
        assert(player.z == -22 and player.indoors == true, "Subzone and footprint identify the surveyed floor")
        f.player.x = 519
        assert(APR:GetNavigationPlayerPosition().z == nil, "The same subzone outside the footprint has no inferred Z")
        f.player.x = 514
        subzone = "Overlapping different area"
        assert(APR:GetNavigationPlayerPosition().z == nil, "The same XY in a different area has no inferred Z")
        subzone = C_Map.GetAreaInfo(cityArea)
        APR.CanAccessValue = function(_, value) return value ~= subzone end
        assert(APR:GetNavigationPlayerPosition().z == nil, "Restricted area names cannot identify a floor")
        APR.CanAccessValue = nil
        f.player.z = 78
        assert(APR:GetNavigationPlayerPosition().z == 78, "Native altitude takes precedence at the same XY")
        local getZone, isIndoors = GetZoneText, IsIndoors
        local cityName, inside = C_Map.GetAreaInfo(cityArea), true
        function GetZoneText() return cityName end
        function IsIndoors() return inside end
        local floors = data:GetConfig().ObservedAreaFloors[cityMap]
        floors[#floors + 1] = {
            areaID = cityArea, instanceID = 0, useZone = true, checkIndoors = true,
            minX = 520, maxX = 524, minY = 600, maxY = 606, z = 13, indoors = false,
        }
        f.player.x, f.player.z, subzone = 520, 0, "Invented district"
        assert(APR:GetNavigationPlayerPosition().z == nil, "An interior cannot borrow the open courtyard floor")
        inside = false
        player = APR:GetNavigationPlayerPosition()
        assert(player.z == 13 and player.indoors == false, "The city and courtyard footprint identify a floor")
        inside = nil
        assert(APR:GetNavigationPlayerPosition().z == nil, "A missing indoor signal is not an outdoor observation")
        inside, cityName = false, "Other city"
        assert(APR:GetNavigationPlayerPosition().z == nil, "Only the occupied city can identify this floor")
        GetZoneText, IsIndoors = getZone, isIndoors
        GetSubZoneText = getSubZone
    end
    GetRealZoneText = nil
    GetInstanceInfo = nil
end
print(
    "Instance position: world-only exits, restricted local/exterior objectives, stable work, loading and recovery passed"
)
