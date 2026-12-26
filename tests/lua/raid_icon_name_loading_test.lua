local env = dofile("tests/lua/route_ui_test_env.lua")
dofile("APR-Core/utils/TargetUtils.lua")
local ui = APR.currentStep
ui.UpdateStepButtonCooldowns, ui.UpdateStepButtonUsability = function() end, function() end
ui:PreviousNextStepButton()
function GetLocale() return "frFR" end
function APR:AddTooltipLine(tooltip, text) tooltip.lastLine = text end

local names, timers = {}, {}
C_TooltipInfo = {
    GetHyperlink = function(link)
        local id = tonumber(link:match("Creature%-0%-0%-0%-0%-(%d+)"))
        if names[id] then return { lines = { { leftText = names[id] } } } end
    end,
}
C_Timer = {
    NewTimer = function(delay, callback)
        assert(delay > 0)
        local timer = { callback = callback }
        function timer:Cancel() self.cancelled = true end
        timers[#timers + 1] = timer
        return timer
    end,
}
local function tick()
    local timer = table.remove(timers, 1)
    assert(timer and not timer.cancelled, "A pending NPC name needs a deferred lookup")
    timer.callback()
end
local function render(id)
    ui:BeginContentUpdate()
    ui:Reset()
    ui:PrepareRaidIcon({ RaidIcon = id })
    ui:AddQuestSteps(10, "Collect items", 1)
    ui:EndContentUpdate(true)
    return ui.raidIconButton
end

for _, version in ipairs({ "forever", "retail" }) do
    function APR:GetGameVersion() return version end
    APRData = { NPCList = { [101] = "Premier", [202] = UNKNOWN } }
    names = { [202] = UNKNOWN }
    local button = render(101)
    assert(render(202) == button and not button:GetAttribute("type1") and button:GetAttribute("macrotext") == "",
        "A reused button must drop the previous quest's action immediately")
    render(202)
    assert(#timers == 1, "Repeated renders share one outstanding name lookup")
    names[202] = "Deuxième"
    tick()
    assert(button:GetAttribute("type1") == "macro" and button:GetAttribute("macrotext"):find("/targetexact Deuxième", 1, true))
    assert(button:GetAttribute("apr-target-all-macro"):find("Deuxième", 1, true) and #timers == 0,
        "Late names enable both mouse and binding without another unit event")

    render({ 101, 707 })
    local other = ui.raidIconButtons[2]
    assert(button:GetAttribute("type1") == "macro" and not other:GetAttribute("type1"))
    names[707] = "Septième"
    tick()
    assert(other:GetAttribute("macrotext"):find("Septième", 1, true) and not button:GetAttribute("macrotext"):find("Septième", 1, true))
    assert(button:GetAttribute("apr-target-all-macro"):find("Septième", 1, true) and #timers == 0)

    render(303)
    local retired = table.remove(timers, 1)
    render(404)
    assert(retired.cancelled, "An old lookup cannot follow the button to a new objective")
    names[404] = "Quatrième"
    retired.callback()
    assert(not button:GetAttribute("type1") and #timers == 1)
    env.setCombat(true)
    tick()
    assert(not button:GetAttribute("type1") and #timers == 0)
    env.setCombat(false)
    ui:ProcessPendingStepButtons()
    assert(button:GetAttribute("macrotext"):find("Quatrième", 1, true), "Combat defers the refresh, not the next click")

    render(505)
    for _ = 1, 12 do
        if #timers == 0 then break end
        tick()
    end
    assert(#timers == 0 and not button:GetAttribute("type1"), "A missing name must not create an endless worker")
    names[505] = "Cinquième"
    button.scripts.OnEnter(button)
    local tooltip = APR.gameTooltip
    assert(tooltip ~= GameTooltip and tooltip:GetOwner() == button and tooltip:IsShown())
    assert(tooltip.lastLine == "Cinquième", "The private tooltip shows the newly resolved target name")
    assert(button:GetAttribute("type1") == "macro" and button:GetAttribute("macrotext"):find("Cinquième", 1, true),
        "A name first available on hover must work on the first click")
    button.scripts.OnLeave(button)
    assert(not tooltip:IsShown())

    render(606)
    render(nil)
    assert(table.remove(timers, 1).cancelled and not button:IsShown() and #timers == 0)
end
