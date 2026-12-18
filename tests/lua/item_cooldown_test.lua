-- Exercise the shared item state through route actions, availability text and
-- button refreshes. The fake secret can be an ordinary Lua number.
dofile("tests/lua/route_ui_test_env.lua")
local labels = { ACTION_COOLDOWN = "Cooling down", ACTION_AVAILABLE_IN = "Wait %s" }
function LibStub() return { GetLocale = function() return labels end } end
dofile("APR-Core/utils/PlayerUtils.lua")
APRSecret:Attach(APR)
local now, hidden, hiddenTable = 120
function GetTime() return now end
function canaccessvalue(value) return hidden == nil or hidden ~= value end
function canaccesstable(value) return hiddenTable ~= value end

local data = { startTime = 100, duration = 200, modRate = 2, isEnabled = true, isActive = true }
local reads = 0
C_Spell = { GetItemCooldown = function(id)
    assert(id == 23)
    reads = reads + 1
    return data
end }
C_Item.GetItemCount = function() return 1 end
C_Item.GetItemCooldown = function() error("Unexpected fallback after a structured result") end
local widget = {}
function widget:SetCooldown(start, duration, rate)
    self.start, self.duration, self.rate = start, duration, rate
end
function widget:Show() self.shown = true end
function widget:Hide() self.shown = false end
function widget:Clear() self.start, self.duration, self.rate = nil, nil, nil end
local button = { itemID = "23", attribute = "item", cooldown = widget, IsShown = function() return true end }
local step = APR.currentStep
step.questsList = { { IconButton = button } }
local function check(reason, text, shown)
    local usable, actual = APR:GetRouteActionUsability("item", 23)
    assert(usable == (reason == nil) and actual == reason, "Unexpected usability " .. tostring(actual))
    assert(APR:GetActionAvailabilityText("item", 23, true) == text)
    step:UpdateStepButtonCooldowns()
    assert(widget.shown == shown)
    if not shown then assert(not widget.start, "A recycled button retained stale timing") end
end

assert(APR:GetRouteActionUsability("item", 23, true) and reads == 0)
check("cooldown", "Wait 1:20", true)
assert(widget.start == 100 and widget.duration == 200 and widget.rate == 2)
for _, value in ipairs({ data.startTime, data.duration, data.modRate }) do
    hidden = value
    check("cooldown", "Cooling down", false)
    data.isActive = false
    check(nil, nil, false)
    data.isActive = true
end
hidden = data
check("restricted", nil, false)
hidden, hiddenTable = nil, data
check("restricted", nil, false)
hiddenTable = nil
data.isEnabled, data.isActive = false, false
check("unusable", nil, false)
data.isEnabled, data.isActive, data.duration = true, true, 1.5
check("cooldown", nil, true)
data.duration, now = 200, 200
assert(APR:GetActionAvailabilityText("item", 23, true) == nil, "The countdown has expired")
data.isActive, data.startTime, data.duration = false, 0, 0
check(nil, nil, false)

-- A nil structured response alone cannot establish that an owned item is ready.
data, now = nil, 120
C_Item.GetItemCooldown = function() return 100, 200, true end
check("cooldown", "Wait 3:00", true)
assert(widget.rate == 1)
C_Container = { GetItemCooldown = function() return 0, 0, 1 end }
hidden = 100
check("restricted", nil, false)
hidden = nil
C_Item.GetItemCooldown = function() end
check(nil, nil, false)
C_Container.GetItemCooldown = function() return 100, 0, 0 end
check("unusable", nil, false)
C_Container.GetItemCooldown = nil
check("pending_data", nil, false)
function GetItemCooldown() return 100, 200, 1 end
check("cooldown", "Wait 3:00", true)
print("Item cooldowns: shared action, text and icon states, restricted timing and legacy providers passed")
