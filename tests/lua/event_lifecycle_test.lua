local function noop() end
function wipe(values)
    for key in pairs(values) do
        values[key] = nil
    end
end
function LibStub()
    return { GetLocale = function() return { SPEC_ROUTE_CHANGE_PROMPT = "%s -> %s" } end }
end
local timers, errors = {}, {}
C_Timer = {
    NewTimer = function(_, callback)
        local timer = { callback = callback, Cancel = function(self) self.cancelled = true end }
        timers[#timers + 1] = timer
        return timer
    end,
}
function geterrorhandler()
    return function(message) errors[#errors + 1] = message end
end
function CreateFrame()
    return {
        events = {},
        scripts = {},
        RegisterEvent = function(self, event)
            if event == "UNSUPPORTED" then error("Unknown event") end
            self.events[event] = true
        end,
        RegisterUnitEvent = function(self, event, unit)
            self.units = self.units or {}
            self.units[event] = unit
            self:RegisterEvent(event)
        end,
        SetScript = function(self, name, callback) self.scripts[name] = callback end,
        UnregisterAllEvents = function(self) self.events = {} end,
    }
end
APR = { settings = { profile = { enableAddon = true } } }
function APR:NewModule() return {} end
dofile("APR-Core/utils/Utils.lua")
dofile("APR-Core/utils/RouteUtils.lua")
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/core/Event.lua")
dofile("APR-Core/features/questing/NPCInteraction.lua")

local frame = CreateFrame()
assert(APR:RegisterSupportedEvent(frame, "QUEST_LOG_UPDATE"))
assert(not APR:RegisterSupportedEvent(frame, "UNSUPPORTED"))
C_EventUtils = { IsEventValid = function(event) return event ~= "UNSUPPORTED" end }
assert(not APR:RegisterSupportedEvent(frame, "UNSUPPORTED"))
assert(APR:RegisterSupportedEvent(frame, "PLAYER_ENTERING_WORLD"))
APR.event:RegisterEvents()
assert(
    APR.event.framePool.group.events.GROUP_ROSTER_UPDATE,
    "Group visibility is refreshed when a party is converted to a raid"
)
assert(APR.event.framePool.load == nil, "The bootstrap event must not allocate an unbound runtime handler")
assert(not APR.event.framePool.lootItems.events.CURRENCY_DISPLAY_UPDATE)
assert(APR.event.framePool.buffs.units.UNIT_AURA == "player")
assert(APR.event.framePool.spell.units.UNIT_SPELLCAST_SUCCEEDED == "player")
assert(APR.event.framePool.tame.units.UNIT_SPELLCAST_START == "player")
assert(APR.event.framePool.updateQuest.units.UNIT_QUEST_LOG_CHANGED == "player")
local fallback = CreateFrame()
fallback.RegisterUnitEvent = nil
assert(
    APR:RegisterSupportedEvent(fallback, "UNIT_AURA", "player") and fallback.events.UNIT_AURA,
    "Clients without native unit filtering retain event delivery"
)

APR.IsInstanceWithUI = function() return true end
APR.RefreshInstanceUIVisibility, APR.MaybePromptInstanceUIPreference = noop, noop
APR.GetCurrentStep, APR.ResetQuestTitleRequests = noop, noop
APR.StartPerformanceSample = function() return 1 end
local samples = 0
APR.FinishPerformanceSample = function() samples = samples + 1 end
APR.event.EventHandler({ tag = "broken", callback = function() error("visible failure") end }, "TEST")
assert(#errors == 1 and errors[1]:find("visible failure") and samples == 1)
assert(not APR.event.activeEvent and not APR.event.activeHandler, "Failed callbacks release diagnostic context")
local outer = { tag = "outer", callback = function()
    assert(APR.event.activeEvent == "OUTER" and APR.event.activeHandler == "outer")
    APR.event.EventHandler({ tag = "inner", callback = function()
        assert(APR.event.activeEvent == "INNER" and APR.event.activeHandler == "inner")
    end }, "INNER")
    assert(APR.event.activeEvent == "OUTER" and APR.event.activeHandler == "outer")
end }
APR.event.EventHandler(outer, "OUTER")
assert(not APR.event.activeEvent and not APR.event.activeHandler, "Nested events restore and release their context")

local unitCalls, probes = 0, 0
local opaque = {}
APRSecret = { CanAccessValue = function(_, unit) return unit ~= opaque end }
local unitFrame = { tag = "buffs", callback = function() unitCalls = unitCalls + 1 end }
local getProfile = APR.GetSettingsProfile
function APR:GetSettingsProfile()
    probes = probes + 1
    return getProfile(self)
end
for _ = 1, 1000 do
    APR.event.EventHandler(unitFrame, "UNIT_AURA", "raid7")
end
APR.event.EventHandler(unitFrame, "UNIT_AURA", nil)
assert(probes == 0 and unitCalls == 0, "Irrelevant units cannot probe instance state, route steps or NPCs")
for _ = 1, 1000 do
    APR.event.EventHandler({ tag = "party" }, "CHAT_MSG_ADDON", "OtherAddon", "data", "RAID")
end
assert(probes == 0, "Foreign addon-message bursts cannot enter gameplay dispatch")
APR.event.EventHandler(unitFrame, "UNIT_AURA", "player")
APR.event.EventHandler(unitFrame, "UNIT_AURA", opaque)
assert(unitCalls == 2, "Player and opaque payloads retain the conservative callback path")

APR.event:DebouncedUpdateQuest(1)
APR.event:DebouncedUpdateQuest(1)
assert(timers[1].cancelled and not timers[2].cancelled)
APR.event:CleanupEvents()
assert(timers[2].cancelled, "Cleanup cancels the timer handle; there is no C_Timer.Cancel API")

APR.PlayerID, APR.ActiveRoute = "player", "route"
APRData = { player = { route = 1 } }
APR.GetStep = function()
    return { LootItems = { { itemID = 769, quantityFromSkill = { skill = "cooking", rank = 50 } } } }
end
local refreshes = 0
APR.UpdateStep = function() refreshes = refreshes + 1 end
APR.event.functions.skill()
assert(APR.event.stepRefreshTimer, "Skill changes refresh collection goals without a separate Skill condition")
APR.event.stepRefreshTimer.callback()
assert(refreshes == 1)

APR.ClassName = "MAGE"
APRData.player["route-TotalSteps"] = 3
local previewRefreshes = 0
APR.questOrderList = { DelayedUpdate = function(_, force)
    assert(force, "Spellbook changes can hide rows without moving to another step")
    previewRefreshes = previewRefreshes + 1
end }
APR.event.functions.spellbook("SPELL_UPDATE_USABLE")
assert(not APR.event.stepRefreshTimer and previewRefreshes == 0 and APRData.player["route-TotalSteps"] == 3)
APR.event.functions.spellbook("SPELLS_CHANGED")
assert(APR.event.stepRefreshTimer and previewRefreshes == 1 and not APRData.player["route-TotalSteps"])
APR.event.stepRefreshTimer.callback()
assert(refreshes == 2, "Learning a spell refreshes the active route and invalidates its old visible count")

dofile("APR-Core/ui/route/QuestOrderListSupport.lua")
local standings = { [1] = false, [2] = false }
function APR:IsReputationLevelReached(requirement) return standings[requirement.factionID] end
local steps = {
    {
        AllOf = { { Reputation = { factionID = 1, level = 5 } } },
        Not = { Reputation = { factionID = 2, level = 5 } },
    },
}
local signature = APR.questOrderListSupport:GetReputationStateSignature(steps)
standings[1] = true
local afterAllOf = APR.questOrderListSupport:GetReputationStateSignature(steps)
assert(signature ~= afterAllOf)
standings[2] = true
assert(afterAllOf ~= APR.questOrderListSupport:GetReputationStateSignature(steps))

-- A pending specialization prompt must never replace a newly shared path.
local editable, choose, resets, updates = true, nil, 0, 0
APR.RouteSync = { CanEdit = function() return editable end }
APRCustomPath = { player = { "First" } }
APR.GetClassSpecName = function() return "Second" end
APR.FindAllSpecRoutesInCustomPath = function() return { { index = 1 } } end
APR.ResolveSpecRouteReplacements = function()
    return { { index = 1, oldDisplay = "First", newDisplay = "Second", newRouteKey = "replacement" } }
end
APR.questionDialog = { CreateQuestionPopup = function(_, _, _, accept) choose = accept end }
APR.routeconfig = { SendMessage = function() updates = updates + 1 end }
APR.ResetRoute = function() resets = resets + 1 end
local spec = APR.event.functions.spec
spec("PLAYER_SPECIALIZATION_CHANGED", "player")
editable = false
choose()
assert(APRCustomPath.player[1] == "First" and APR.ActiveRoute == "route" and resets == 0 and updates == 0)
choose = nil
spec("PLAYER_SPECIALIZATION_CHANGED", "player")
assert(not choose, "No specialization proposal for guests")
editable = true
spec("PLAYER_SPECIALIZATION_CHANGED", "player")
APRCustomPath.player = { "First" }
choose()
assert(APRCustomPath.player[1] == "First" and resets == 0 and updates == 0)
spec("PLAYER_SPECIALIZATION_CHANGED", "player")
APRCustomPath.player[1] = "Changed"
choose()
assert(APRCustomPath.player[1] == "Changed" and resets == 0 and updates == 0)
APRCustomPath.player[1] = "First"
spec("PLAYER_SPECIALIZATION_CHANGED", "player")
choose()
assert(APRCustomPath.player[1] == "Second" and APR.ActiveRoute == "replacement" and resets == 1 and updates == 1)

print("Events: supported registration, visible errors, timer cancellation and nested reputation invalidation passed")
