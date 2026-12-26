-- Drive chapter completion through the real suggestion and its pooled controls.
dofile("tests/lua/addon_journey_quest_env.lua")
local routes = APR.RouteQuestStepList
routes.finished = {
    label = "Finished",
    nextRoute = { "alternative" },
    steps = { { Note = "Start" }, { RouteCompleted = true } },
}
routes.alternative = { label = "Alternative", steps = { { Note = "Alternative" } } }
routes.queued = { label = "Queued", steps = { { Note = "Queued" } } }
routes.last = { label = "Last", steps = { { Note = "Last" } } }

local events = {}
function APR.routeconfig:SendMessage(message)
    assert(message == "APR_Custom_Path_Update" and not APRRouteTriggerPopup:IsShown())
    events[#events + 1] = "update"
end
function APR.settings:OpenSettings(section)
    assert(section == "ROUTE" and not APRRouteTriggerPopup:IsShown())
    events[#events + 1] = "catalog"
end

local function offer()
    events = {}
    APRCustomPath.player = { "Finished", "Queued", "Last" }
    APR.ActiveRoute = "finished"
    APR:SetRouteProgress("finished", 2)
    APR:RenderCurrentStep()
    assert(APRZoneCompleted.player.Finished and APRRouteTriggerPopup:IsShown())
    assert(APRRouteTriggerPopup.routeButtons[1]:GetText() == "Alternative")
    assert(#events == 0 and #APRCustomPath.player == 3)
    return APRRouteTriggerPopup
end

for _, client in ipairs({ "standard", "forever" }) do
    APR.nativeGameType = client
    local popup = offer()
    popup.routeSelectionButton.scripts.OnClick()
    assert(table.concat(events, ",") == "update,catalog", "Finalize once before opening the catalog")
    assert(table.concat(APRCustomPath.player, ",") == "Queued,Last")
    popup.routeSelectionButton.scripts.OnClick()
    assert(#events == 2 and #APRCustomPath.player == 2, "A hidden button cannot repeat the action")

    offer()
    APR:SetRouteProgress("finished", 1, "reset")
    popup.routeSelectionButton.scripts.OnClick()
    assert(table.concat(events) == "catalog" and table.concat(APRCustomPath.player, ",") == "Finished,Queued,Last")

    offer()
    table.remove(APRCustomPath.player, 1)
    popup.routeSelectionButton.scripts.OnClick()
    assert(table.concat(events) == "catalog" and table.concat(APRCustomPath.player, ",") == "Queued,Last",
        "A changed queue must not lose its new first chapter")

    offer()
    APRCustomPath.player = { "Finished", "Last" }
    popup.routeSelectionButton.scripts.OnClick()
    assert(table.concat(events) == "catalog" and table.concat(APRCustomPath.player, ",") == "Finished,Last",
        "A replacement path belongs to a different selection even if its first chapter matches")

    offer()
    popup.cancelButton.scripts.OnClick()
    assert(table.concat(events) == "update" and table.concat(APRCustomPath.player, ",") == "Queued,Last")

    offer()
    popup.routeButtons[1].scripts.OnClick()
    assert(table.concat(events) == "update" and table.concat(APRCustomPath.player, ",") == "Queued,Last,Alternative")

    offer()
    popup:Hide()
    assert(#events == 0 and #APRCustomPath.player == 3, "Passive hiding does not finalize a chapter")
    local function unexpected() error("Opening the catalog cannot accept or suppress a quest suggestion") end
    APR.questionDialog:CreateRouteTriggerPopup("Quest", { { label = "Optional" } }, unexpected, nil, unexpected)
    popup.routeSelectionButton.scripts.OnClick()
    APR.questionDialog:CreateRouteTriggerPopup("Missing route", {})
    popup.routeSelectionButton.scripts.OnClick()
    assert(table.concat(events, ",") == "catalog,catalog" and #APRCustomPath.player == 3)
end
