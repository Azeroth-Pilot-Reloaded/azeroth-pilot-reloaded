-- A targeting spell can be active while no spell is being dragged by the cursor.
APR = {}
function LibStub() return { GetLocale = function() return {} end } end
dofile("APR-Core/utils/SecretUtils.lua")
APRSecret:Attach(APR)
dofile("APR-Core/utils/PlayerUtils.lua")

local hidden, targeting, matches = nil, true, true
function canaccessvalue(value) return hidden == nil or hidden ~= value end
local equipped = { id = 42, IsValid = function() return true end }
local carried = { id = 43, IsValid = function() return true end }
INVSLOT_FIRST_EQUIPPED, INVSLOT_LAST_EQUIPPED = 1, 1
ItemLocation = {
    CreateFromEquipmentSlot = function() return equipped end,
    CreateFromBagAndSlot = function(_, bag, slot)
        assert(bag == 0 and slot == 1)
        return carried
    end,
}
C_Container = { GetContainerNumSlots = function(bag) if bag == 0 then return 1 end return 0 end }
C_Item = {
    DoesItemExist = function() return true end,
    GetItemID = function(location) return location.id end,
    DoesItemMatchSpellItemCondition = function() return matches end,
}
local native, cursorType, cursorID = 101, nil, nil
local cursorReads, descriptionReads = 0, 0
function GetCursorInfo()
    cursorReads = cursorReads + 1
    return cursorType, 17, "book", cursorID, 99
end
C_Spell = {
    TargetSpellChecksItemCondition = function() return targeting end,
    GetTargetSpellID = function() return native end,
    GetSpellDescriptionForItemLocation = function(id, location)
        descriptionReads = descriptionReads + 1
        return id .. "/" .. location.id
    end,
}

local context = APR:GetTargetSpellItemContext(42)
assert(context.matches and context.itemLocation == equipped)
assert(context.spellID == 101 and context.description == "101/42" and cursorReads == 0)
cursorType, cursorID, matches = "spell", 202, false
context = APR:GetTargetSpellItemContext(43)
assert(context.matches == false and context.itemLocation == carried)
assert(context.spellID == 101 and context.description == "101/43" and cursorReads == 0)
local missing = APR:GetTargetSpellItemContext(44)
assert(missing.matches == false and not missing.itemLocation and descriptionReads == 2)

-- A restricted native ID cannot be substituted with an unrelated cursor spell.
hidden = 101
context = APR:GetTargetSpellItemContext(42)
assert(not context.spellID and not context.description and cursorReads == 0 and descriptionReads == 2)
hidden, matches = "101/42", true
context = APR:GetTargetSpellItemContext(42)
assert(context.matches and context.spellID == 101 and not context.description)
hidden = true
assert(APR:GetTargetSpellItemContext(42) == nil, "Restricted targeting cannot drive the tooltip")
hidden, matches = false, false
assert(APR:GetTargetSpellItemContext(42) == nil, "An inaccessible match must not show a bad-target warning")
hidden, matches = nil, true

for _, id in ipairs({ 0, -1, "101" }) do
    native = id
    context = APR:GetTargetSpellItemContext(42)
    assert(context.spellID == 202 and context.description == "202/42")
end
native = nil
assert(APR:GetTargetSpellItemContext(42).description == "202/42")
C_Spell.GetTargetSpellID = nil
assert(APR:GetTargetSpellItemContext(43).description == "202/43", "Retail 12.1.0/12.1.5 cursor fallback")
local previous = descriptionReads
for _, value in ipairs({ "spell", 202 }) do
    hidden = value
    assert(not APR:GetTargetSpellItemContext(42).spellID)
end
hidden = nil
for _, id in ipairs({ 0, -1, "202" }) do
    cursorID = id
    assert(not APR:GetTargetSpellItemContext(42).spellID)
end
cursorType, cursorID = "item", 202
assert(not APR:GetTargetSpellItemContext(42).spellID)
cursorType, C_Spell.GetSpellDescriptionForItemLocation = "spell", nil
context = APR:GetTargetSpellItemContext(42)
assert(context.matches and context.spellID == 202 and not context.description)
GetCursorInfo = nil
context = APR:GetTargetSpellItemContext(42)
assert(context.matches and not context.spellID and not context.description and descriptionReads == previous)
targeting = false
assert(APR:GetTargetSpellItemContext(42) == nil)
C_Spell = nil
assert(APR:GetTargetSpellItemContext(42) == nil, "Older clients retain the ordinary item tooltip")
