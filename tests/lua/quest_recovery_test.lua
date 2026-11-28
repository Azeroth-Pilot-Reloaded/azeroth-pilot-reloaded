for _, client in ipairs({ "retail", "forever" }) do
    local env = dofile("tests/lua/route_ui_test_env.lua")
    local noop = function() end
    local previousLibStub = LibStub
    local locale = {
        ERROR_MISSING_Q = "Missing quest: %s",
        QUEST_RECOVERY_FIND_PICKUP = "Find quest start",
        QUEST_RECOVERY_NO_PICKUP = "No pickup step found for this quest",
        TURN_IN_Q = "Turn in quest:",
    }
    function LibStub(name, ...)
        if name == "AceLocale-3.0" then return { GetLocale = function() return locale end } end
        return previousLibStub(name, ...)
    end

    local reported, refreshes = nil, 0
    local active, completed = {}, {}
    C_QuestLog.IsOnQuest = function(questID) return active[questID] ~= nil end
    C_QuestLog.IsQuestFlaggedCompleted = function(questID) return completed[questID] == true end
    function getn(entries) return #entries end
    function UnitLevel() return 20 end
    function UnitIsDeadOrGhost() return false end
    function tContains(values, value)
        for _, entry in ipairs(values) do
            if entry == value then return true end
        end
        return false
    end
    tinsert = table.insert

    APR.PlayerID, APR.Faction, APR.ClassName, APR.MaxLevel = "test", "Alliance", "MAGE", 90
    APR.RouteQuestStepList, APR.ActiveQuests, APR.MissingQuests = {}, active, {}
    APR.QUEST_STATUS, APR.BonusObj = { COMPLETE = "complete" }, {}
    APR.stepHandlers = {}
    APR.settings.profile.enableAddon, APR.settings.profile.pickupQuestLookahead = true, 3
    APR.GetGameVersion = function() return client end
    APR.StartPerformanceSample, APR.FinishPerformanceSample = noop, noop
    APR.Contains = function(_, values, value) return tContains(values, value) end
    APR.PrintInfo = function(_, message) reported = message end
    APR.UpdateStep = function() refreshes = refreshes + 1 end
    APR.UpdateQuest = noop
    APR.RefreshSnappedFrames = noop
    APR.ResolveTextColorRole = function(_, _, fallback) return fallback end
    APR.SetPanelColor = noop

    dofile("APR-Core/data/models/Enums.lua")
    dofile("APR-Core/features/questing/Constants.lua")
    dofile("APR-Core/utils/QuestUtils.lua")
    dofile("APR-Core/utils/RouteUtils.lua")
    dofile("APR-Core/utils/RouteConditions.lua")
    dofile("APR-Core/features/questing/DelveRoutes.lua")
    dofile("APR-Core/features/questing/RouteManager.lua")
    dofile("APR-Core/features/questing/QuestRecovery.lua")
    dofile("APR-Core/features/questing/StepTransitions.lua")
    dofile("APR-Core/utils/StepUtils.lua")
    dofile("APR-Core/utils/SojournerUtils.lua")
    dofile("APR-Core/features/questing/StepQuestHandlers.lua")
    dofile("APR-Core/features/questing/StepRenderer.lua")
    dofile("APR-Core/ui/route/CurrentStepRows.lua")
    APR.UpdateMapId, APR.TrackQuest = noop, noop
    APR.UI = { Button = function(_, parent, text, _, onClick)
        local button = env.widget(parent)
        button:SetText(text)
        button:SetScript("OnClick", onClick)
        return button
    end }

    local parent, alternate = "synthetic-main", "292-synthetic"
    local pickup = { PickUp = { 801, 802 }, Coord = { x = 20, y = 30 }, Class = { "MAGE" } }
    local blocked = { Done = { 801, 802, 803 } }
    local main = {
        label = "Main guide",
        mapID = 191,
        expansion = APR.EXPANSIONS.Custom,
        steps = {
            pickup,
            { QpartPart = { [801] = { 1 } }, IsQuestOnQuest = 801, TrigText = { "2/5" } },
            { PickUp = { 801, 803 }, Class = { "WARRIOR" } },
            { Qpart = { [801] = { 1, 2 }, [802] = { 4 } } },
            blocked,
            { Note = "Next authored instruction" },
        },
    }
    local other = { label = "Other guide", mapID = 292, expansion = APR.EXPANSIONS.Custom,
        steps = {
            { PickUp = { 1 }, PickUpDB = { 805, 806, 807 } },
            { QpartPart = { [805] = { 1 } } },
            { Qpart = { [1] = { 1 } }, QpartDB = { 805, 806, 807 } },
        },
    }
    APR.RouteQuestStepList[parent], APR.RouteQuestStepList[alternate] = main, other
    local player = { [parent] = 5, BonusSkips = {} }
    APRData = { test = player }
    APRCustomPath = { test = { main.label, other.label } }
    APRZoneCompleted = { test = {} }
    assert(APR:ActivateRoute(parent))

    local currentStep = APR.currentStep
    local originalContext = APR:CaptureStepContext()
    local function drawMissing()
        currentStep:BeginContentUpdate()
        currentStep:RemoveStepContentPreservingNavigationUi()
        APR:ResetMissingQuests()
        APR.stepHandlers.Done(APR:GetCurrentStep(), true)
        currentStep:EndContentUpdate(true)
    end
    drawMissing()
    assert(APR.ActiveRoute == parent and player[parent] == 5 and refreshes == 0, "Rendering cannot start a recovery")
    local first = currentStep.questsList["801-0-recovery"].recoveryButton
    local second = currentStep.questsList["802-0-recovery"].recoveryButton
    local unavailable = currentStep.questsList["803-0-recovery"].recoveryButton
    assert(first ~= second and first:GetText() == locale.QUEST_RECOVERY_FIND_PICKUP,
        "Each independent missing quest owns a labeled button")
    unavailable.scripts.OnClick()
    assert(APR.ActiveRoute == parent and player[parent] == 5 and not player.TemporaryRouteState)
    assert(reported == locale.QUEST_RECOVERY_NO_PICKUP, "A failed search reports its result without moving the route")

    first.scripts.OnClick()
    local state, temporary = player.TemporaryRouteState, APR.ActiveRoute
    assert(state.kind == "quest_recovery" and temporary ~= parent and player[parent] == 5)
    local _, _, activeRouteKey = APR:GetCurrentRouteMapIDsAndName()
    assert(activeRouteKey == temporary and APR:GetPrimaryCustomPathRouteKey() == parent,
        "The temporary copy keeps the parent label without replacing its queued entry")
    local recovery = APR:GetRouteSteps(temporary)
    assert(#recovery == 3 and #recovery[1].PickUp == 1 and recovery[1].PickUp[1] == 801)
    assert(recovery[1].Coord == pickup.Coord and recovery[1].Zone == 191 and recovery[1].Class == pickup.Class)
    assert(recovery[2].QpartPart[801][1] == 1 and recovery[2].IsQuestOnQuest == 801)
    assert(recovery[3].Qpart[801][2] == 2 and recovery[3].Qpart[802] == nil)
    first.scripts.OnClick()
    second.scripts.OnClick()
    assert(player.TemporaryRouteState == state and #APR:GetRouteSteps(temporary) == 3)
    assert(main.steps[1] == pickup and pickup.Zone == nil and #pickup.PickUp == 2 and main.steps[5] == blocked)

    local done = { status = APR.QUEST_STATUS.COMPLETE }
    active[801] = { objectives = { done, done } }
    assert(APR.stepHandlers.PickUp(APR:GetCurrentStep(), false) and player[temporary] == 2)
    assert(APR.stepHandlers.QpartPart(APR:GetCurrentStep(), false) and player[temporary] == 3)
    assert(APR.stepHandlers.Qpart(APR:GetCurrentStep(), false) and player[temporary] == 4)
    APR:RenderCurrentStep()
    assert(APR.ActiveRoute == parent and player[parent] == 5 and APR:GetCurrentStep().Done == blocked.Done)
    assert(not APR.RouteQuestStepList[temporary] and not player.TemporaryRouteState and not player[temporary])
    drawMissing()
    assert(not currentStep.questsList["801-0-recovery"] and not first:GetParent().recoveryContext)
    assert(APR:SkipQuestStep() and player[parent] == 6, "The normal skip can still bypass a missing quest")
    local started, reason = APR:StartQuestRecovery(802, originalContext)
    assert(not started and not reason and player[parent] == 6, "A retired button cannot move a different step")

    -- Cross-route pickup, alternate IDs, and a stale native quest snapshot.
    main.steps[5] = { Done = { 1 }, DoneDB = { 805, 806 } }
    assert(APR:SetRouteProgress(parent, 5, "test"))
    local context = APR:CaptureStepContext()
    assert(APR:StartQuestRecovery(805, context))
    recovery = APR:GetRouteSteps(APR.ActiveRoute)
    assert(#recovery == 3 and #recovery[1].PickUpDB == 2 and recovery[1].PickUpDB[2] == 806)
    assert(recovery[1].Zone == 292 and recovery[3].Qpart[1][1] == 1 and #recovery[3].QpartDB == 2)
    active[806] = { objectives = { done } }
    assert(APR.stepHandlers.PickUp(APR:GetCurrentStep(), false))
    assert(APR:SkipStepCondition(APR:GetCurrentStep()), "Objectives for the alternative not accepted are skipped")
    assert(APR.stepHandlers.Qpart(APR:GetCurrentStep(), false))
    APR:RenderCurrentStep()
    assert(APR.ActiveRoute == parent and not APR.stepHandlers.Done(APR:GetCurrentStep(), false) and player[parent] == 5)
    assert(not APR:IsRollbackStepComplete(APR:GetCurrentStep()), "An active alternative is still pending turn-in")
    assert(not APR:StartQuestRecovery(805, APR:CaptureStepContext()), "An active alternative already satisfies pickup")
    completed[806] = true
    assert(APR.stepHandlers.Done(APR:GetCurrentStep(), false) and player[parent] == 6)

    -- An unfinished recovery is cancelled by route selection or reload.
    active[801], completed[806], active[806] = nil, nil, nil
    main.steps[5] = { Qpart = { [801] = { 1 } } }
    assert(APR:SetRouteProgress(parent, 5, "test"))
    assert(APR:StartQuestRecovery(801, APR:CaptureStepContext()))
    assert(#APR:GetRouteSteps(APR.ActiveRoute) == 1, "An objective resumes directly after pickup")
    APRCustomPath.test = { other.label }
    local _, _, selected = APR:GetCurrentRouteMapIDsAndName()
    assert(selected == alternate and APR:ActivateRoute(selected) and not player.TemporaryRouteState)
    assert(player[parent] == 5 and not APR.RouteQuestStepList[temporary])
    APRCustomPath.test = { main.label }
    assert(APR:ActivateRoute(parent) and APR:StartQuestRecovery(801, APR:CaptureStepContext()))
    APR.questRecovery, APR.ActiveRoute, APR.RouteQuestStepList[temporary] = nil, nil, nil
    _, _, selected = APR:GetCurrentRouteMapIDsAndName()
    assert(selected == parent and player[parent] == 5)
    assert(not player.TemporaryRouteState and not player[temporary] and not player[temporary .. "-TotalSteps"])
end

print("Quest recovery tests passed")
