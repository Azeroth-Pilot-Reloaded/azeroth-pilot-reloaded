-- Allocation regression test for repeated long-route redraws without the WoW client.
local frames, fonts, registrations = 0, 0, 0
local function noop() end
local methods = {
    Hide = function(self) self.hidden = true end,
    Show = function(self) self.hidden = false end,
    SetScript = function(self, key, value) self.scripts[key] = value end,
    SetText = function(self, text) self.text = text end,
    SetWidth = noop,
    SetPoint = noop,
    ClearAllPoints = noop,
    SetParent = noop,
    SetHeight = noop,
    SetWordWrap = noop,
    SetJustifyH = noop,
    EnableMouse = noop,
    GetHeight = function() return 30 end,
    GetStringHeight = function() return 12 end,
    RegisterEvent = noop,
}
local function widget() return setmetatable({ scripts = {} }, { __index = methods }) end
function methods:CreateFontString()
    fonts = fonts + 1
    return widget()
end

function CreateFrame()
    frames = frames + 1
    return widget()
end

APR = { ActiveRoute = "long-route", PlayerID = "test" }
function APR:RegisterFontString() registrations = registrations + 1 end

function APR:SetFontStringRole(font, role) font.role = role end

GameTooltip = { GetOwner = noop, Hide = noop }
dofile("APR-Core/utils/ClientUtils.lua")
dofile("APR-Core/ui/route/QuestOrderListSupport.lua")
local utils = APR.questOrderListSupport
local rows = {}
for i = 1, 10 do
    rows[i] = CreateFrame("Frame")
end
for pass = 1, 30 do
    local layout = { scrollChild = {}, frameWidth = 258, dataHeight = 0, collectModels = true }
    for i = 1, 1000 do
        local model = utils:AddStepFrameWithQuest(layout, i, "Quest", {
            { questID = 1 },
            { questID = 2 },
            { questID = 3 },
        }, "gray", false)
        assert(model.isModel and model.height == 30)
        utils:BindStepModel(rows[(i - 1) % 10 + 1], model, {})
    end
end
assert(
    frames == 12 and fonts == 55 and registrations == 55,
    "30000 models reuse ten viewport rows and one hidden measurement row"
)
local row = rows[1]
local layout = { scrollChild = {}, frameWidth = 258, dataHeight = 0, collectModels = true }
local completed = utils:AddStepFrame(layout, 1, "Completed", "green", false)
utils:BindStepModel(row, completed, {})
assert(row.scripts.OnEnter == nil and row.scripts.OnLeave == nil, "A reused completed row has no stale tooltip")
assert(#row.questFonts == 0 and row.questFontPool[1].hidden, "Old quest details are hidden")
assert(row.titleFont.text == "Completed" and row.titleFont.role == "success")
local progressed =
    utils:AddStepFrameWithQuest(layout, 2, "Loot", { { questID = 5, questName = "Fragments" } }, "gray", true)
utils:BindStepModel(row, progressed, {})
utils:SetStepFrameState(progressed, "gray", true)
assert(row.titleFont.role == "activeStep" and row.questFonts[1].role == "base")
utils:SetStepFrameState(progressed, "green", false)
assert(row.titleFont.role == "success" and row.questFonts[1].role == "muted")
assert(utils:CollapseStepDetails(progressed) and #progressed.questInfo == 0 and #row.questFonts == 0)
print("Quest list: 30 x 1000 models; twelve frames and 55 fonts allocated")

-- Profiling is opt-in and retains at most 100 slow records in SavedVariables.
function LibStub()
    return { GetLocale = function() return {} end }
end

function APR:NewModule() return {} end

local now = 0
function debugprofilestop() return now end

APRData = { test = { ["long-route"] = 17 }, PerformanceLog = { summary = {}, slow = {} } }
dofile("APR-Core/core/Performance.lua")
dofile("APR-Core/core/Commands.lua")
assert(APR:StartPerformanceSample() == nil, "Profiling is disabled by default")
APR.performanceLogging = true
for i = 1, 200 do
    local start = APR:StartPerformanceSample()
    now = now + 11
    APR:FinishPerformanceSample("Render", start, 1000)
end
assert(
    #APRData.PerformanceLog.slow == 100 and APRData.PerformanceLog.summary.Render.count == 200,
    "Performance logs are bounded while summary counts remain complete"
)
assert(APRData.PerformanceLog.summary.Render.totalMs == 2200, "Recorded durations are accumulated correctly")
print("Performance capture: disabled by default; slow-record ring bounded to 100 entries")

-- A full route remains available, but no frame processes the whole route at once.
local owner, rendered, batches, completed = {}, 0, 0, false
utils:StartRender(owner, function()
    for i = 1, 1224 do
        rendered = rendered + 1
        now = now + 1
        coroutine.yield()
    end
end, function() return true end, function(finished)
    batches = batches + 1
    completed = finished
end)
assert(rendered == 0, "Scheduling a render must not synchronously build the list")
while owner.renderFrame.scripts.OnUpdate do
    local before = rendered
    owner.renderFrame.scripts.OnUpdate()
    assert(rendered - before <= 3, "Each frame obeys the time budget between rows")
end
assert(rendered == 1224 and completed and batches > 1, "Every row is eventually rendered")
assert(owner.renderFrame.hidden, "An idle renderer performs no per-frame work")
utils:StartRender(owner, function() error("Stale route must never render") end, function() return false end, noop)
owner.renderFrame.scripts.OnUpdate()
assert(owner.renderFrame.scripts.OnUpdate == nil, "A stale route cancels the renderer")
utils:StartRender(owner, function() error("Replaced worker must never render") end, function() return true end, noop)
local replacementRan = false
utils:StartRender(owner, function() replacementRan = true end, function() return true end, noop)
owner.renderFrame.scripts.OnUpdate()
assert(replacementRan, "A new render replaces the pending worker")
print("Quest list scheduling: all 1224 rows rendered in bounded batches; stale/replaced work cancelled")

-- Completing preparation at the budget boundary leaves publication a fresh frame.
local prepared, published, valid = 0, 0, true
local function prepare()
    prepared = prepared + 1
    now = now + 3
end
local function publish(finished)
    if finished then
        published = published + 1
        now = now + 2
    end
end
utils:StartRender(owner, prepare, function() return valid end, publish)
local before = now
owner.renderFrame.scripts.OnUpdate()
assert(
    now - before == 3 and prepared == 1 and published == 0,
    "An exhausted preparation budget cannot also bind the viewport"
)
owner.renderFrame.scripts.OnUpdate()
assert(
    prepared == 1 and published == 1 and not owner.renderFrame.scripts.OnUpdate,
    "Deferred publication runs once without repeating preparation"
)
utils:StartRender(owner, prepare, function() return valid end, publish)
owner.renderFrame.scripts.OnUpdate()
valid = false
owner.renderFrame.scripts.OnUpdate()
assert(
    prepared == 2 and published == 1 and not owner.renderFrame.scripts.OnUpdate,
    "Route replacement cancels completed but unpublished work"
)

-- Reputation refreshes only need a full redraw when a displayed threshold changes.
local reachedReputations = {}
function APR:IsReputationLevelReached(requirement)
    return reachedReputations[requirement.factionID] == true
end

local reputationSteps = {
    { Reputation = { factionID = 1, level = 3, type = "friendship" } },
    { AnyOf = { { SkipForReputation = { factionID = 2, level = 5 } } } },
}
local initialReputationState = utils:GetReputationStateSignature(reputationSteps)
assert(initialReputationState ~= "", "Routes with reputation thresholds expose a state signature")
assert(
    initialReputationState == utils:GetReputationStateSignature(reputationSteps),
    "Unchanged reputation progress keeps a stable signature"
)
reachedReputations[2] = true
assert(
    initialReputationState ~= utils:GetReputationStateSignature(reputationSteps),
    "Crossing a nested reputation threshold changes the signature"
)

-- Deep condition trees are also split into frames, not just the outer route loop.
local nested = { AllOf = {} }
for index = 1, 1200 do
    nested.AllOf[index] = { Reputation = { factionID = index, level = 1 } }
end
local expectedSignature = utils:GetReputationStateSignature({ nested })
local originalReached = APR.IsReputationLevelReached
local reputationReads, preparedSignature = 0, nil
function APR:IsReputationLevelReached(requirement)
    reputationReads = reputationReads + 1
    now = now + 1
    return originalReached(self, requirement)
end
utils:StartRender(
    owner,
    function()
        preparedSignature = utils:GetReputationStateSignature({ nested }, coroutine.yield)
    end,
    function() return true end,
    noop
)
assert(reputationReads == 0)
while owner.renderFrame.scripts.OnUpdate do
    local before = reputationReads
    owner.renderFrame.scripts.OnUpdate()
    assert(reputationReads - before <= 3, "Nested reputation checks respect the batch budget")
end
assert(
    reputationReads == 1200 and preparedSignature == expectedSignature,
    "Budgeted reputation preparation preserves the complete threshold signature"
)
APR.IsReputationLevelReached = originalReached

local timers, totals, updates, renders = {}, 0, 0, 0
C_Timer = {
    NewTimer = function(_, callback)
        timers[#timers + 1] = callback
        return { Cancel = noop }
    end,
}
function APR:GetTotalSteps()
    totals = totals + 1
    return 2
end

function APR:UpdateStep() updates = updates + 1 end

function APR:GetRouteSteps() return reputationSteps end

local currentReputationState = utils:GetReputationStateSignature(reputationSteps)
APR.questOrderList = {
    currentRouteKey = APR.ActiveRoute,
    reputationState = currentReputationState,
    DelayedUpdate = function(_, force)
        assert(force, "Reputation changes must refresh conditional rows")
        renders = renders + 1
    end,
}
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/core/Event.lua")
dofile("APR-Core/features/questing/NPCInteraction.lua")
for _ = 1, 100 do
    APR.event.functions.reputation()
end
assert(#timers == 1 and totals == 0, "A reputation burst schedules a single refresh")
timers[1]()
assert(totals == 0 and updates == 0, "The event timer only schedules budgeted reputation work")
while APR.event.reputationJob.renderFrame.scripts.OnUpdate do
    APR.event.reputationJob.renderFrame.scripts.OnUpdate()
end
assert(updates == 0, "The step rebuild does not share the final scan batch")
timers[2]()
assert(
    totals == 1 and updates == 1 and renders == 0,
    "Unchanged reputation state does not rebuild the Quest Order List"
)
reachedReputations[1] = true
APR.event.functions.reputation()
assert(#timers == 3, "Later reputation changes are not lost")
timers[3]()
while APR.event.reputationJob.renderFrame.scripts.OnUpdate do
    APR.event.reputationJob.renderFrame.scripts.OnUpdate()
end
timers[4]()
assert(
    totals == 2 and updates == 2 and renders == 1,
    "Crossing a route reputation threshold forces exactly one list rebuild"
)
print("Reputation refresh: event bursts coalesced; list rebuilt only on a route threshold change")

-- Banked, already-complete delve objectives must not rebuild the current step on every log event.
dofile("APR-Core/utils/QuestUtils.lua")
dofile("APR-Core/features/questing/StepInstructions.lua")
dofile("APR-Core/features/questing/StepQuestHandlers.lua")
dofile("APR-Core/features/questing/StepTravelHandlers.lua")
dofile("APR-Core/features/questing/StepActionHandlers.lua")
dofile("APR-Core/features/questing/StepRenderer.lua")
dofile("APR-Core/features/questing/QuestCache.lua")
dofile("APR-Core/features/questing/QuestHandler.lua")
APR.QUEST_STATUS = { COMPLETE = "complete", PROGRESS = "progress" }
APR.ActiveQuests = {
    [93427] = {
        status = "complete",
        title = "Banked reward",
        objectives = { { text = "Done", status = "complete" } },
    },
}
local objectiveText = "Done"
C_QuestLog = {
    GetNumQuestLogEntries = function() return 1 end,
    GetInfo = function() return { questID = 93427 } end,
    GetTitleForQuestID = function() return "Banked reward" end,
    IsComplete = function() return true end,
    GetNumQuestObjectives = function() return 1 end,
    GetQuestObjectives = function() return { { text = objectiveText, finished = true } } end,
}
APR.currentStep = { UpdateQuestStep = noop }
APR.fillersFrame = { UpdateFillerStep = noop }
APR.party = { SendGroupMessage = noop, RefreshPartyFrameAnchor = noop }
APR.Debug, APR.UpdateQpartPart = noop, noop
updates = 0
function APR:UpdateStep() updates = updates + 1 end

for _ = 1, 100 do
    APR:UpdateQuest()
end
assert(updates == 0, "An unchanged banked reward cannot force repeated step rebuilds")
objectiveText = "Changed"
APR:UpdateQuest()
assert(updates == 1, "Changed quest objectives still refresh the current step")
print("Banked reward: 100 unchanged quest-log updates cause no step rebuild")

-- Quest removal must synchronize the cache before one render, without routing inline.
dofile("APR-Core/utils/StepUtils.lua")
local overrides = 0
APR.ActiveQuests = { [1] = {}, [2] = { status = "progress", objectives = {} } }
C_QuestLog.GetInfo = function() return { questID = 2 } end
C_QuestLog.IsQuestFlaggedCompleted = function() return true end
function APR:GetQuestAndStepIds() return { 1 }, "Done" end

function APR:OverrideRouteData() overrides = overrides + 1 end

function APR:UpdateMapId() error("Quest removal must not run navigation synchronously") end

function APR:UpdateStep()
    assert(self.ActiveQuests[1] == nil, "Removed quest stays removed")
    assert(self.ActiveQuests[2].objectives[1].text == objectiveText, "Rendering sees synchronized objectives")
    updates = updates + 1
end

updates = 0
APR.event.functions.remove("QUEST_REMOVED", 1)
assert(updates == 1 and overrides == 1, "Quest removal renders once and preserves route overrides")
objectiveText = "Changed again"
updates = 0
APR:UpdateQuestAndStep()
assert(updates == 1, "A combined refresh renders once even when objectives changed")
print("Quest removal and combined refresh: one render with current quest data; no inline routing")

-- War Mode notifications can precede the API state and need not carry true.
local enabled, desired, refreshRendered = true, false, false
local modeStep = { WarMode = 91281 }
function APR:GetSettingsProfile() return { enableAddon = enabled } end

function APR:GetStep() return modeStep end

function APR:RefreshLevelProfileTargets() return refreshRendered end

function APR:UpdateStep()
    assert(desired, "Read the War Mode state after the event has settled")
    updates = updates + 1
end

timers, updates = {}, 0
APR.event.functions.warMode("PLAYER_FLAGS_CHANGED", "party1")
assert(#timers == 0, "Other units do not trigger War Mode refreshes")
for _ = 1, 100 do
    APR.event.functions.warMode("WAR_MODE_STATUS_UPDATE", false)
    APR.event.functions.warMode("PLAYER_FLAGS_CHANGED", "player")
end
assert(#timers == 1 and updates == 0)
desired = true
timers[1]()
assert(updates == 1, "The settled state refreshes the waiting step once")
APR.event.functions.warMode("WAR_MODE_STATUS_UPDATE")
modeStep = { Note = "Different step" }
timers[2]()
assert(updates == 1, "Delayed work rereads the current step")
modeStep, refreshRendered = { WarMode = 91281 }, true
APR.event.functions.warMode("PLAYER_FLAGS_CHANGED", "player")
timers[3]()
assert(updates == 1, "A bonus refresh already rendered the step")
refreshRendered, enabled = false, false
APR.event.functions.warMode("WAR_MODE_STATUS_UPDATE", true)
timers[4]()
assert(updates == 1, "Disabling APR cancels the effect of queued work")
print("War Mode events: delayed state, false/missing payload, unit filter, coalescing and stale-step safety passed")
