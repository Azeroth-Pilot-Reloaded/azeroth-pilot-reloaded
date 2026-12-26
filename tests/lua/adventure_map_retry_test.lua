-- The map opens before its offers arrive. A delayed attempt must still belong
-- to the current map, route step and automation settings.
local env = dofile("tests/lua/route_prefab_test_env.lua")
env.gameVersion = APR.GAME_VERSIONS.Retail
local function noop() end
function CreateFrame() return { RegisterEvent = noop, SetScript = noop } end
function geterrorhandler() return error end
function APR:IsInstanceWithUI() return true end
APR.RefreshInstanceUIVisibility, APR.MaybePromptInstanceUIPreference = noop, noop
APR.StartPerformanceSample, APR.FinishPerformanceSample = noop, noop
APR.Debug, APR.DebugEvent, APR.npcInteraction = noop, noop, { Track = noop }
local profile = { enableAddon = true, autoAcceptQuestRoute = true, pickupQuestLookahead = 0 }
APR.settings = { profile = profile }
local route = env.route("sample", "Sample")
route.expansion = APR.EXPANSIONS.Custom
route.steps = { { PickUp = { 901 } }, { PickUp = { 902 } } }
APR.ActiveRoute, APRData.player.sample = "sample", 1
dofile("APR-Core/utils/RouteConditions.lua")
dofile("APR-Core/utils/QuestUtils.lua")
dofile("APR-Core/utils/StepUtils.lua")
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/core/Event.lua")
local timers, started, modifier, choices = {}, {}, false, { 901 }
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
function IsModifierKeyDown() return modifier end
C_AdventureMap = {
    GetNumZoneChoices = function() return #choices end,
    GetZoneChoiceInfo = function(index) return choices[index], nil, nil, nil, 0.1, 0.2 end,
    StartQuest = function(id) started[#started + 1] = id end,
}
local function dispatch(tag, event)
    APR.event.EventHandler({ tag = tag, callback = APR.event.functions[tag] }, event)
end
local function open()
    dispatch("adventureMapAccept", "ADVENTURE_MAP_OPEN")
end
local function tick()
    assert(table.remove(timers, 1), "Expected a queued attempt")()
end
local function cancelled()
    tick()
    assert(#started == 0 and #timers == 0, "A cancelled map cannot start quests or schedule another attempt")
end

open()
modifier = true
cancelled()
modifier, choices = false, {}
open()
tick()
modifier, choices = true, { 901 }
cancelled()
modifier = false
open()
profile.autoAcceptQuestRoute = false
cancelled()
profile.autoAcceptQuestRoute = true
open()
profile.enableAddon = false
cancelled()
profile.enableAddon = true
for _, key in ipairs({ "routeValidationPending", "routeValidationFailed" }) do
    open()
    APR[key] = true
    cancelled()
    APR[key] = nil
end
open()
APRData.player.sample, choices = 2, { 902 }
cancelled()
open()
APR:InvalidateRouteStep()
cancelled()
open()
dispatch("adventureMapClose", "ADVENTURE_MAP_CLOSE")
cancelled()
open()
modifier = true
open()
modifier = false
cancelled()
open()
APR.settings.profile = { enableAddon = true }
cancelled()
APR.settings.profile = profile
for _, method in ipairs({ "GetNumZoneChoices", "GetZoneChoiceInfo", "StartQuest" }) do
    local original = C_AdventureMap[method]
    open()
    C_AdventureMap[method] = nil
    cancelled()
    C_AdventureMap[method] = original
end

-- A newer open supersedes a pending one even if the close event was missed.
open()
open()
tick()
assert(#started == 0 and #timers == 1)
tick()
assert(#started == 1 and started[1] == 902 and #timers == 0)
profile.autoAccept = true
choices = { 999, 902 }
open()
profile.autoAccept = false
tick()
assert(#started == 2 and started[2] == 902, "A return to route-only mode must restrict the offers")
profile.autoAccept = true
choices = {}
open()
tick()
choices = { 999 }
tick()
assert(#started == 3 and started[3] == 999 and #timers == 0, "Late offers work after reopening")

-- A synchronous close while accepting one offer invalidates the remaining choices.
local start = C_AdventureMap.StartQuest
choices = { 902, 999 }
C_AdventureMap.StartQuest = function(id)
    start(id)
    dispatch("adventureMapClose", "ADVENTURE_MAP_CLOSE")
end
open()
tick()
assert(#started == 4 and started[4] == 902 and #timers == 0)
C_AdventureMap.StartQuest = start
open()
tick()
assert(#started == 6 and started[5] == 902 and started[6] == 999 and #timers == 0)
