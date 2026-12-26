local env = dofile("tests/lua/route_ui_test_env.lua")
function APR:ShouldHideFrames() return false end
dofile("APR-Core/ui/route/FillersFrame.lua")

local step = APR.currentStep
step:PreviousNextStepButton()
local function render(id, item)
    step:BeginContentUpdate()
    step:Reset()
    if id then
        APR.fillersFrame:AddFillerStep(id, "Bonus objective", 1)
        if item then step:AddStepButton(id .. "-1", item, "item") end
    end
    step:EndContentUpdate(true)
    return id and step.fillersList[id .. "-1"]
end

local function flush()
    step:FlushPendingContainers()
    step:ProcessPendingStepButtons()
end

local row = render(10, 50)
local button = row.IconButton
assert(button:IsShown() and button:GetAttribute("item") == "item:50")
env.setCombat(true)
assert(render(10) == row)
flush()
assert(row.IconButton == button and button:IsShown() and button:GetAttribute("item") == "item:50")
env.setCombat(false)
flush()
assert(step.fillersList["10-1"] == row and row:IsShown(), "The bonus objective remains visible")
assert(not row.IconButton and not button:IsShown(), "Combat cleanup removes the obsolete bonus action")
assert(not button:GetAttribute("type1") and not button:GetAttribute("item"))
assert(row:GetHeight() == 22, "The remaining objective no longer reserves space for its button")

-- Another list can retire a line with the same key during combat.
render(10, 50)
env.setCombat(true)
render(10)
step:AddExtraLineText("10-1", "Hint")
step:ReleaseRow(step.questsExtraTextList, "10-1")
env.setCombat(false)
flush()
assert(not row.IconButton and not button:IsShown(), "Retiring a hint preserves the bonus action removal")

-- A newer request in combat supersedes the pending removal.
render(10, 51)
env.setCombat(true)
render(10)
render(10, 52)
assert(button:GetAttribute("item") == "item:51")
env.setCombat(false)
flush()
assert(row.IconButton == button and button:GetAttribute("item") == "item:52")

-- A render can also rebind the same widget before the combat event is handled.
env.setCombat(true)
render(10)
env.setCombat(false)
render(10, 53)
flush()
assert(row.IconButton == button and button:GetAttribute("item") == "item:53")

-- Retiring the protected row creates a placeholder for the same key. Reuse
-- the original row for another objective before pending buttons are drained.
env.setCombat(true)
render(10)
render()
local replacement = render(10, 54)
assert(row.hiddenInCombat and replacement ~= row and not replacement.IconButton)
env.setCombat(false)
step:FlushPendingContainers()
APR.fillersFrame:AddFillerStep(20, "Another bonus objective", 1)
step:AddStepButton("20-1", 55, "item")
assert(step.fillersList["20-1"] == row and row.IconButton == button)
step:ProcessPendingStepButtons()
assert(replacement.IconButton:GetAttribute("item") == "item:54")
assert(row.IconButton == button and button:GetAttribute("item") == "item:55")
assert(not next(step.pendingButtonResets) and not next(step.pendingButtonRequests))
