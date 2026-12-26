local env = dofile("tests/lua/route_ui_test_env.lua")
local originalLibStub = LibStub
function LibStub()
    return { GetLocale = function() return { LOOT_ITEM = "LOOT_ITEM(%s)" } end }
end
dofile("APR-Core/utils/StepUtils.lua")
LibStub = originalLibStub
local function noop() end
local step, profile = APR.currentStep, APR.settings.profile
step.UpdateStepButtonCooldowns, step.UpdateStepButtonUsability = noop, noop
step:PreviousNextStepButton()
profile.enableAddon, profile.showQuestOrderList = true, true
profile.currentStepScale, profile.questOrderListScale = 1, 1
profile.questOrderListbackgroundColorAlpha = { 0, 0, 0, 1 }
function APR:ShouldHideFrames() return not profile.enableAddon or not profile.currentStepShow end

function APR:IsPetBattleActive() return false end

function APR:IsInstanceWithUI() return true end

function APR:GetSnapAnchorFrame() return CurrentStepScreenPanel, 100 end

function APR:SnapFrameToAnchor(frame, anchor, height, gap, header)
    local offset = -(height + gap + (header or 0))
    if frame.point and frame.point[2] == anchor and frame.point[5] == offset then return true end
    frame:ClearAllPoints()
    frame:SetPoint("TOP", anchor, "TOP", 0, -(height + gap + (header or 0)))
    frame:SetScale(anchor:GetScale())
    return true
end

dofile("APR-Core/ui/route/FillersFrame.lua")
local fillers, fillerPasses = APR.fillersFrame, 0
local refresh = fillers.RefreshFillersFrame
fillers.RefreshFillersFrame = function(self, ...)
    fillerPasses = fillerPasses + 1
    return refresh(self, ...)
end
local function renderFillers()
    step:BeginContentUpdate()
    step:Reset()
    fillers:AddFillerStep(20, "Bonus objective", 2)
    fillers:AddFillerStep(10, "First bonus objective", 1)
    step:AddStepButton("20-2", 50, "item")
    step:EndContentUpdate(true)
end
renderFillers()
local first, second = step.fillersList["10-1"], step.fillersList["20-2"]
local icon = second.IconButton
local initialFrames, initialFonts = env.frames(), env.fonts()
local hidden, positioned, passes = fillers.Frame.hideCount, first.anchors, fillerPasses
for _ = 1, 100 do
    renderFillers()
end
assert(env.frames() == initialFrames and env.fonts() == initialFonts)
assert(step.fillersList["20-2"] == second and second.IconButton == icon)
assert(first.layoutOffset < second.layoutOffset and first.anchors == positioned)
assert(first.hideCount == 0 and icon.hideCount == 0 and fillers.Frame.hideCount == hidden)
assert(fillerPasses - passes == 100, "One filler layout/visibility update per content pass")
fillers:UpdateFillerStep(10, string.rep("Long bonus objective ", 8), 1)
assert(first:GetHeight() > 22 and second.layoutOffset == first.layoutOffset + first:GetHeight())
first.scripts.OnEnter(first)
assert(APR.gameTooltip.details.objectiveText == first.objectiveText, "Bonus tooltip uses updated text")

fillers.FrameHeader.MinimizeButton.scripts.OnClick()
renderFillers()
assert(not fillers.StepHolder:IsShown() and fillers.Frame:GetHeight() == 1, "Refresh preserves independent collapse")
fillers.FrameHeader.MinimizeButton.scripts.OnClick()
profile.fillersFrameSnapToCurrentStep, profile.fillersFrameShowHeader = true, true
fillers:RefreshFillersFrame(true)
local anchorChanges = fillers.Frame.anchors
fillers:RefreshFillersFrame(true)
assert(fillers.Frame.anchors == anchorChanges, "Unchanged snap geometry is not reapplied")
fillers:Hide()
renderFillers()
assert(not fillers.Frame:IsShown(), "Current-step collapse survives background refreshes")
fillers:Show()
assert(fillers.Frame:IsShown())

env.setCombat(true)
renderFillers()
step:BeginContentUpdate()
step:Reset()
step:EndContentUpdate(true)
assert(not next(step.fillersList) and second.hiddenInCombat)
fillers:AddFillerStep(20, "Replacement", 2)
local replacement = step.fillersList["20-2"]
env.setCombat(false)
step:FlushPendingContainers()
step:ProcessPendingStepButtons()
assert(step.fillersList["20-2"] == replacement and fillers.Frame:IsShown())
assert(not fillers.pendingRefresh and not fillers.layoutDirty)
fillers:RemoveFillerSteps()
assert(not fillers.Frame:IsShown(), "Empty bonus list hides once the content pass completes")
local function changingFiller(id)
    step:BeginContentUpdate()
    step:Reset()
    fillers:AddFillerStep(id, "Changing bonus objective", 1)
    step:EndContentUpdate(true)
end
changingFiller(30)
changingFiller(40)
changingFiller(30)
initialFrames, initialFonts = env.frames(), env.fonts()
for index = 1, 1000 do
    changingFiller(index % 2 == 0 and 30 or 40)
end
assert(
    env.frames() == initialFrames and env.fonts() == initialFonts,
    "Changing bonus objectives must recycle rows from the filler holder's own pool"
)
fillers:RemoveFillerSteps()
print(
    "Fillers: stable rows/actions, 100 refreshes without allocation or hide/show, wrapping, order, collapse, snap and combat passed"
)

-- Run the actual route-list window, presenter and scheduler with a long route.
local timers, ticks, failures = {}, 0, {}
C_Timer = {
    NewTimer = function(_, callback)
        local timer = { callback = callback, Cancel = function(self) self.cancelled = true end }
        timers[#timers + 1] = timer
        return timer
    end,
}
local function drainTimers()
    local pending = timers
    timers = {}
    for _, timer in ipairs(pending) do
        if not timer.cancelled then timer.callback() end
    end
end
function debugprofilestop()
    ticks = ticks + 1
    return ticks
end

function geterrorhandler()
    return function(err) failures[#failures + 1] = err end
end

APR.StartPerformanceSample, APR.FinishPerformanceSample, APR.SetFontStringRole = noop, noop, noop
APR.ActiveRoute, APR.PlayerID = "route", "player"
APRData = { player = { route = 1, other = 1 } }
local route = {}
for index = 1, 1200 do
    route[index] = { Note = "Step " .. index }
end
APR.RouteQuestStepList = { route = route, other = { { Note = "Other route" } } }
APR.routeconfig = { HasRouteInCustomPath = function() return true end }
function APR:GetRouteSteps(key) return self.RouteQuestStepList[key] end

function APR:IsSojournerSkipActive() return false end

function APR:StepFilterQoL(entry) return not entry.hidden end

function APR:ResolveStepText(text) return text end

dofile("APR-Core/ui/route/QuestOrderListSupport.lua")
dofile("APR-Core/ui/foundations/VirtualList.lua")
dofile("APR-Core/ui/route/QuestOrderList.lua")
dofile("APR-Core/ui/route/QuestOrderListRows.lua")
local list, scroll = APR.questOrderList, QuestOrderListFrame_ScrollFrame
assert(
    scroll.point[1] == "TOPLEFT"
        and scroll.point[2] == QuestOrderListFrame_StepHolderHeader
        and scroll.point[3] == "BOTTOMLEFT"
        and scroll.point[5] == -2,
    "Both WoW and Modern list viewports start below the actual header, including when scrolling"
)
scroll:SetSize(236, 400)
local beforeFrames, beforeFonts = env.frames(), env.fonts()
local function drainViewport()
    local batches = 0
    local frame = list.virtualList.renderFrame
    while frame.scripts.OnUpdate do
        frame.scripts.OnUpdate()
        batches = batches + 1
        assert(batches < 100, "Viewport must settle")
    end
end
local function drainRender()
    local batches = 0
    while list.renderFrame and list.renderFrame.scripts.OnUpdate do
        list.renderFrame.scripts.OnUpdate()
        batches = batches + 1
        -- The synthetic clock charges every timing read, including diagnostic
        -- wrappers: capture can reduce each batch to a single work unit.
        assert(batches < 10000, "Renderer must settle")
    end
    drainViewport()
    return batches
end
list:AddStepFromRoute(true)
assert(#list.stepList == 0)
assert(drainRender() > 1 and #list.stepList == 1200 and list.renderComplete)
assert(
    env.frames() - beforeFrames < 45 and env.fonts() - beforeFonts < 100,
    "1200 step models must only create viewport rows and one hidden measurement row"
)
for index = 1, 1200, 79 do
    list.virtualList:ScrollToIndex(index)
    drainViewport()
    local row = list.virtualList.active[index]
    assert(row and row.model == list.stepList[index] and row.titleFont:GetText() == row.model.stepText)
end
assert(env.frames() - beforeFrames < 50, "Scrolling the entire route must reuse a bounded frame pool")
list.virtualList:ScrollToIndex(1)
drainTimers()
list.virtualList:ScrollTo(500)
drainViewport()
local visibleChild, rows, swaps = scroll.scrollChild, list.stepList, scroll.swaps
local _, hovered = next(list.virtualList.active)
local tip = APR:BeginGameTooltip(hovered, "ANCHOR_BOTTOM")
tip:Show()
local tooltipHides = tip.hideCount
list:AddStepFromRoute(true)
list.renderFrame.scripts.OnUpdate()
assert(
    scroll.scrollChild == visibleChild and list.stepList == rows and visibleChild:IsShown(),
    "Published rows remain visible throughout a budgeted refresh"
)
drainRender()
assert(
    scroll.swaps == swaps and scroll:GetVerticalScroll() == 500,
    "An unchanged refresh neither swaps the view nor changes manual scroll"
)
assert(tip.hideCount == tooltipHides, "An unchanged refresh retains the hovered tooltip")
local warmFrames, warmFonts = env.frames(), env.fonts()
for _ = 1, 5 do
    list:AddStepFromRoute(true)
    drainRender()
end
assert(
    env.frames() == warmFrames and env.fonts() == warmFonts,
    "Model refreshes must not allocate additional viewport frames"
)

route[20].Note = "Changed description"
list:AddStepFromRoute(true)
list.renderFrame.scripts.OnUpdate()
assert(scroll.scrollChild == visibleChild)
drainRender()
assert(
    scroll.swaps == swaps and list.stepList ~= rows and scroll:GetVerticalScroll() == 500,
    "Changed data publishes once without scroll jumps"
)
assert(tip.hideCount == tooltipHides + 1, "Publishing changed rows dismisses their old tooltip")
assert(list.rawStepContainers[20].stepText:find("Changed description"))
local offset = 0
for _, container in ipairs(list.stepList) do
    assert(list.virtualList.offsets[container.displayIndex] == offset)
    offset = offset + container:GetHeight()
end

-- Missing row presentations cannot create array holes or lose following rows.
route[2] = {}
route[3].hidden = true
list:AddStepFromRoute(true)
drainRender()
assert(#list.stepList == 1198 and not list.rawStepContainers[2] and not list.rawStepContainers[3])
assert(list.rawStepContainers[4].displayIndex == 2)

list:AddStepFromRoute(true)
list.renderFrame.scripts.OnUpdate()
APR.ActiveRoute = "other"
list.renderFrame.scripts.OnUpdate()
assert(list.currentRouteKey == "route", "A stale job cannot replace the published view")
drainTimers()
drainRender()
drainTimers()
assert(list.currentRouteKey == "other" and #list.stepList == 1)

APR.ActiveRoute = "route"
list:AddStepFromRoute(true)
drainRender()
drainTimers()
local buildCount, originalBuild = 0, list.CreateRouteRenderer
list.CreateRouteRenderer = function(self, ...)
    buildCount = buildCount + 1
    return originalBuild(self, ...)
end
for width = 270, 300 do
    QuestOrderListPanel.scripts.OnSizeChanged(QuestOrderListPanel, width, 400)
end
assert(buildCount == 0, "Resizing does not synchronously rebuild the route")
drainTimers()
assert(buildCount == 1, "A width burst schedules one rebuild")
drainRender()
QuestOrderListPanel.scripts.OnSizeChanged(QuestOrderListPanel, 300, 500)
assert(not list.updateTimer, "Height-only resizing does not rebuild rows")
assert(list.stepList[1].width == 278, "Scrollbar space is excluded from measured content width")

local previousView = scroll.scrollChild
list.CreateRouteRenderer = function()
    return function() error("simulated row failure") end
end
list:AddStepFromRoute(true)
drainRender()
assert(#failures == 1 and scroll.scrollChild == previousView and list.renderFailed)
list.CreateRouteRenderer = originalBuild
list:AddStepFromRoute()
drainRender()
assert(not list.renderFailed, "A failed refresh can retry without losing the published list")

local visibilityChecks, originalFilter = 0, APR.StepFilterQoL
function APR:StepFilterQoL(entry)
    visibilityChecks = visibilityChecks + 1
    return originalFilter(self, entry)
end
local publishedModels = list.stepList
APRData.player.route = 20
list:AddStepFromRoute()
assert(visibilityChecks == 0 and list.currentStepIndex == 1, "Advancing does not synchronously scan the route")
list.renderFrame.scripts.OnUpdate()
assert(
    visibilityChecks > 0 and visibilityChecks <= 3 and list.stepList == publishedModels,
    "The fast progression path budgets visibility checks and retains published rows"
)
drainRender()
assert(
    list.currentStepIndex == 20 and list.stepList == publishedModels,
    "Unchanged visibility advances using the existing models"
)
drainTimers()
route[22].hidden = true
APRData.player.route = 21
list:AddStepFromRoute()
drainRender()
assert(
    list.currentStepIndex == 21 and not list.rawStepContainers[22],
    "Visibility changes still rebuild and publish the correct route"
)
assert(
    scroll:GetVerticalScroll() == list.virtualList.offsets[list.rawStepContainers[21].displayIndex],
    "A rebuilt view immediately follows the current step without a second scroll timer"
)
APRData.player.route = 23
list:AddStepFromRoute()
list:RemoveSteps()
drainTimers()
assert(
    scroll:GetVerticalScroll() == 0 and #list.stepList == 0 and not QuestOrderListPanel:IsShown(),
    "Removing the list also cancels queued scrolling"
)

-- Loot rows can render before visiting any collection step. There is no
-- QuestVirtualItemCount table; use the same live/saved counts as Current Step.
dofile("APR-Core/utils/LootUtils.lua")
assert(APR.QuestVirtualItemCount == nil)
local bagCount, bankCount, questComplete = 0, 0, false
C_Item.GetItemCount = function(_, includeBank)
    return bagCount and (bagCount + (includeBank and bankCount or 0)) or nil
end
C_QuestLog.IsQuestFlaggedCompleted = function(id)
    assert(id ~= nil, "A collection without a quest must not query a nil quest ID")
    return questComplete
end
local loot = { itemID = 100, quantity = 5, questID = 123 }
APR.ActiveRoute = "loot"
APRData.player.loot = 1
APR.RouteQuestStepList.loot = { { Note = "Before collecting" }, { LootItems = { loot } } }
local errorsBeforeLoot = #failures
local function assertLootDetails(expected)
    list:AddStepFromRoute(true)
    drainRender()
    assert(#failures == errorsBeforeLoot and not list.renderFailed, "Loot rows render without an obsolete cache")
    assert(#list.rawStepContainers[2].questInfo == expected, "Loot completion agrees with current collection counts")
end
assertLootDetails(1)
loot.questID = nil
assertLootDetails(1)
bagCount = nil
assertLootDetails(1)
bagCount = 2
assertLootDetails(1)
bankCount = 3
assertLootDetails(0)
bankCount = 0
APRData.player.BankItems = { [100] = 3 }
assertLootDetails(0)
APRData.player.BankItems[100] = 0
assertLootDetails(1)
bagCount = 5
assertLootDetails(0)
bagCount, loot.questID, questComplete = 0, 123, true
assertLootDetails(0)
questComplete = false
assertLootDetails(1)
local previousSkill = APR.GetRouteSkill
local cookingRank = 8
function APR:GetRouteSkill() return cookingRank end
loot.quantityFromSkill = { skill = "cooking", rank = 10 }
loot.questID, bagCount = nil, 2
assertLootDetails(0)
cookingRank = 7
assertLootDetails(1)
cookingRank, bagCount = 10, 0
assertLootDetails(0)
loot.quantityFromSkill, APR.GetRouteSkill = nil, previousSkill
APRData.player.loot = 3
assertLootDetails(0)
print(
    "Quest order loot: absent cache, optional quest, unavailable count, bags, saved/live bank, completion and passed steps passed"
)
-- Future skill goals render actual rank with completion colors, without executing crafts.
local skillReader = APR.GetRouteSkill
local skillRank = 7
APR.GetRouteSkill = function(_, goal)
    assert(goal.skillID == 8888)
    return skillRank, "Métier inventé"
end
APR.RouteQuestStepList.loot = { { Note = "Before crafting" }, { SkillGoal = { skillID = 8888, rank = 10 } } }
APRData.player.loot = 1
for _, rank in ipairs({ 7, 10, 12 }) do
    skillRank = rank
    list:AddStepFromRoute(true)
    drainRender()
    local row = list.rawStepContainers[2]
    assert(row.stepText == "Métier inventé (" .. rank .. "/10)")
    assert(row.color == (rank >= 10 and "green" or "gray"), tostring(rank) .. ": " .. tostring(row.color))
end
assert(#failures == errorsBeforeLoot and APRData.player.loot == 1, "Preview never changes live progress")
APR.GetRouteSkill = skillReader

-- Merchant purchases may have no linked quest, including in future route steps.
local completedMerchantQuests = { [123] = true }
C_QuestLog.IsQuestFlaggedCompleted = function(id)
    assert(type(id) == "number", "Merchant rows must not query a missing quest ID")
    return completedMerchantQuests[id] == true
end
APR.ActiveRoute = "merchant"
APRData.player.merchant = 1
APR.RouteQuestStepList.merchant = {
    { Note = "Before buying" },
    { BuyMerchant = { { itemID = 2207, quantity = 1 } } },
    { BuyMerchant = { { itemID = 159, quantity = 5, questID = 456 } } },
    { BuyMerchant = { { itemID = 2512, quantity = 1000, questID = 123 } } },
    { BuyMerchant = { { itemID = 2207, quantity = 1 }, { itemID = 159, quantity = 5, questID = 123 } } },
    { Note = "After buying" },
}
local errorsBeforeMerchant = #failures
local function renderMerchant()
    list:AddStepFromRoute(true)
    drainRender()
    assert(
        #failures == errorsBeforeMerchant and not list.renderFailed,
        "A purchase without a linked quest must not abort the route render"
    )
    assert(#list.stepList == 6, "Rows after merchant purchases must still render")
end
renderMerchant()
assert(
    list.rawStepContainers[2].questInfo[1].questID == 1
        and list.rawStepContainers[2].questInfo[1].questName == "Item 2207"
)
assert(
    list.rawStepContainers[3].questInfo[1].questID == 5
        and list.rawStepContainers[3].questInfo[1].questName == "Item 159"
)
assert(#list.rawStepContainers[4].questInfo == 0, "Completed linked quests hide purchase details")
assert(#list.rawStepContainers[5].questInfo == 1, "Mixed purchases retain only pending items")
APRData.player.merchant = 2
renderMerchant()
assert(#list.rawStepContainers[2].questInfo == 1, "An active purchase without a quest remains pending")
APRData.player.merchant = 6
renderMerchant()
for index = 2, 5 do
    assert(#list.rawStepContainers[index].questInfo == 0, "Passed purchases hide their details")
end
print("Quest order merchant: optional quests, linked completion, mixed purchases, active and passed steps passed")

-- A collapsed list keeps its published models, but must not prepare hidden data.
APR.ActiveRoute, APRData.player.route = "route", 23
list:AddStepFromRoute(true)
drainRender()
local publishedBeforeCollapse, indexBeforeCollapse = list.stepList, list.currentStepIndex
local collapseButton = QuestOrderListFrame_StepHolderHeader.MinimizeButton
list:AddStepFromRoute(true)
list.renderFrame.scripts.OnUpdate()
collapseButton.scripts.OnClick()
assert(
    list.renderRequest == nil and list.renderFrame.scripts.OnUpdate == nil,
    "Collapsing immediately cancels an in-flight model build"
)
local checksBeforeCollapse = visibilityChecks
drainTimers()
for index = 24, 123 do
    APRData.player.route = index
    list:AddStepFromRoute(true)
    list:DelayedUpdate(true)
end
assert(
    visibilityChecks == checksBeforeCollapse and list.renderRequest == nil,
    "Progress events perform zero visibility scans or model builds while collapsed"
)
assert(#timers == 0 and not list.updateTimer, "Collapsed progress updates allocate no render timers")
assert(
    QuestOrderListPanel:IsShown() and not QuestOrderListFrame_StepHolder:IsShown(),
    "The collapsed list header remains available to expand"
)
assert(
    list.stepList == publishedBeforeCollapse and list.currentStepIndex == indexBeforeCollapse,
    "A collapsed list retains its previous complete publication"
)
collapseButton.scripts.OnClick()
assert(list.renderRequest, "Expansion schedules a fresh render despite the old collapsed flag")
drainRender()
assert(
    list.currentStepIndex == 123 and list.renderComplete,
    "Expansion publishes current progress after all hidden updates"
)

-- A parent can collapse while its independent render frame is already scheduled.
profile.questOrderListSnapToCurrentStep = true
list:AddStepFromRoute(true)
list.renderFrame.scripts.OnUpdate()
checksBeforeCollapse = visibilityChecks
CurrentStepScreenPanel.collapsed = true
list.renderFrame.scripts.OnUpdate()
assert(
    list.renderFrame.scripts.OnUpdate == nil and list.renderRequest == nil,
    "A parent collapse cancels pending work on the next batch"
)
assert(visibilityChecks == checksBeforeCollapse, "No hidden route work is performed by the cancellation batch")
list:AddStepFromRoute(true)
assert(list.renderRequest == nil, "Background refreshes do not restart a collapsed parent's list")
CurrentStepScreenPanel.collapsed = false
list:RefreshFrameAnchor()
drainRender()
assert(list.currentStepIndex == 123 and QuestOrderListPanel:IsShown(), "The list resumes after its parent is restored")
print(
    "Quest order collapse: cancelled builds, zero hidden scans, retained publication and current-progress recovery passed"
)
print(
    "Quest order: 1200 rows, bounded build/recycling, atomic publishing, buffer reuse, scroll, filters, cancellation, resize and recovery passed"
)
