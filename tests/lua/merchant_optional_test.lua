-- Exercise merchant policy against missing stock, limited cash and item conditions.
local bags, goods, calls, advances, epoch, cash, selected = {}, {}, {}, 0, 1, 1000, true
APR = {
    settings = { profile = { debug = false } },
    Debug = function() end,
    CaptureStepContext = function() return epoch end,
    IsStepContextCurrent = function(_, context) return context == epoch end,
    GetCollectionItemCount = function(_, id) return bags[id] or 0 end,
    AreConditionalFiltersMet = function() return selected end,
    UpdateNextStep = function() advances = advances + 1 end,
}
C_QuestLog = { IsQuestFlaggedCompleted = function() return false end }
function GetMoney() return cash end
function GetMerchantNumItems() return #goods end
function GetMerchantItemID(i) return goods[i].itemID end
function GetMerchantItemInfo(i)
    local g = goods[i]
    if g.unknown then return end
    return "Item", nil, g.price or 100, g.bundle or 5, g.available or -1, true, true, g.extended or false
end
function BuyMerchantItem(i, quantity)
    calls[#calls + 1] = { id = goods[i].itemID, quantity = quantity }
    bags[goods[i].itemID] = (bags[goods[i].itemID] or 0) + quantity
end
dofile("APR-Core/utils/BuyMerchantUtils.lua")
local function run(items, inventory, merchant, money)
    epoch = epoch + 1
    bags = inventory or {}
    goods = merchant or {}
    cash = money or 1000
    calls = {}
    advances = 0
    APR:StartPurchaseTracking(items)
    APR:BuyItemFromMerchant(items)
end
run({ { itemID = 1, quantity = 5, optional = true } })
assert(#calls == 0 and advances == 1, "An absent optional item must not block the visit")
run({ { itemID = 1, quantity = 5 } })
assert(#calls == 0 and advances == 0, "A mandatory absent item must still be required")
run(
    { { itemID = 1, quantity = 10, targetStock = true, optional = true, reserveCopper = 200 } },
    { [1] = 2 },
    { { itemID = 1, price = 100, bundle = 5 } },
    300
)
assert(#calls == 1 and calls[1].quantity == 5, "Respect reserve money and the carried deficit")
assert(advances == 0, "A partial affordable request must wait for its receipt")
APR:UpdatePurchaseTracking(1, 5)
assert(advances == 1, "Affordable optional quantity completes after delivery")
run({ { itemID = 1, quantity = 5, optional = true } }, {}, { { itemID = 1, available = 2 } })
assert(calls[1].quantity == 2, "Limited stock caps an optional purchase")
APR:UpdatePurchaseTracking(1, 2)
assert(advances == 1)
run({ { itemID = 1, quantity = 5, optional = true } }, {}, { { itemID = 1, extended = true } })
assert(#calls == 0 and advances == 1, "Optional purchases must not spend another currency")
selected = false
run(
    { { itemID = 1, quantity = 5, conditions = { Class = "HUNTER" } }, { itemID = 2, quantity = 3 } },
    {},
    { { itemID = 1 }, { itemID = 2 } }
)
assert(#calls == 1 and calls[1].id == 2, "An ineligible ammo entry is neither bought nor required")
APR:UpdatePurchaseTracking(2, 3)
assert(advances == 1)
selected = true
local earned = { [41] = true }
function APR:IsAchievementStepComplete(step)
    assert(step.Achievement.achievementID == 20)
    return earned[step.Achievement.criteriaID] == true
end
local purchases = {
    { itemID = 1, quantity = 1, targetStock = true, Achievement = { achievementID = 20, criteriaID = 41 } },
    { itemID = 2, quantity = 1, targetStock = true, Achievement = { achievementID = 20, criteriaID = 42 } },
}
local stock = { { itemID = 1 }, { itemID = 2 } }
run(purchases, {}, stock)
assert(#calls == 1 and calls[1].id == 2 and calls[1].quantity == 1, "Skip the item for the completed criterion")
APR:UpdatePurchaseTracking(2, 1)
assert(advances == 1, "Only the outstanding criterion requires a receipt")
run(purchases, { [2] = 1 }, stock)
assert(#calls == 0 and advances == 1, "An item already carried covers the remaining criterion")
earned[42] = true
run(purchases, {}, stock)
assert(#calls == 0 and advances == 1, "Do not replace consumed items after their criteria are complete")

run({ { itemID = 1, quantityFromItemID = 2, targetStock = true } }, { [1] = 2, [2] = 7 }, { { itemID = 1 } })
assert(calls[1].quantity == 5, "Buy only the spices missing for the carried ingredients")
run({ { itemID = 1, quantityFromItemID = 2, targetStock = true } }, {}, { { itemID = 1 } })
assert(#calls == 0 and advances == 1, "No ingredients means no spice purchase")
-- GetMoney still reports the opening balance until the server confirms the buys.
local mixed = { { itemID = 81, quantity = 2, optional = true, reserveCopper = 100 }, { itemID = 82, quantity = 1 } }
local required, extra = { itemID = 82, bundle = 1 }, { itemID = 81, bundle = 1 }
for _, modern in ipairs({ false, true }) do
    C_MerchantFrame = modern and {
        GetItemInfo = function(index)
            local item = goods[index]
            if item.unknown then return end
            return { price = 100, stackCount = item.bundle, numAvailable = item.available or -1, hasExtendedCost = false }
        end,
    } or nil
    for _, offers in ipairs({ { required, extra }, { extra, required } }) do
        run(mixed, {}, offers, 300)
        assert(#calls == 2 and bags[82] == 1 and bags[81] == 1, "Keep 100 copper after both purchases")
        APR:UpdatePurchaseTracking(82, 1)
        assert(advances == 0, "Wait for the affordable optional quantity")
        APR:UpdatePurchaseTracking(81, 1)
        assert(advances == 1, "Do not wait for an optional item that was never requested")
        run(mixed, {}, offers, 299)
        assert(#calls == 1 and bags[82] == 1 and not bags[81], "One copper short excludes only the extra")
        required.unknown = true
        run(mixed, {}, offers, 300)
        assert(#calls == 1 and bags[82] == 1 and not bags[81], "Unknown required cost cannot fund extras")
        APR:UpdatePurchaseTracking(82, 1)
        assert(advances == 1, "Only the required receipt remains due when its price was missing")
        required.unknown = nil
    end
    run(
        { { itemID = 81, quantity = 4, optional = true, reserveCopper = 100 }, { itemID = 82, quantity = 5 } },
        {},
        { { itemID = 81, bundle = 2, available = 2 }, { itemID = 82, bundle = 5 } },
        350
    )
    assert(#calls == 2 and bags[82] == 5 and bags[81] == 2, "Charge one required bundle, then cap extras by stock")
    APR:UpdatePurchaseTracking(81, 2)
    APR:UpdatePurchaseTracking(82, 4)
    assert(advances == 0, "Partial delivery of the required bundle keeps the visit open")
    APR:UpdatePurchaseTracking(82, 1)
    assert(advances == 1, "The remaining required unit completes the mixed order")
end
C_MerchantFrame = {
    GetItemInfo = function()
        return { price = 100, stackCount = 5, numAvailable = -1, hasExtendedCost = false }
    end,
}
run({ { itemID = 1, quantity = 10, optional = true } }, {}, { { itemID = 1 } }, 100)
assert(calls[1].quantity == 5, "Structured merchant API uses the actual bundle size")
local capacities, looseBags = { [0] = 16, 6, 8, 0, 0 }, { [0] = { 4496 } }
C_Container = {
    GetContainerNumSlots = function(bag) return capacities[bag] end,
    GetContainerItemID = function(bag, slot) return looseBags[bag] and looseBags[bag][slot] end,
}
run({ { itemID = 4496, quantity = 4, bagSlots = 6, targetStock = true, optional = true } }, {}, { { itemID = 4496 } })
assert(calls[1].quantity == 1, "Only two empty bag slots remain, and one spare bag is already carried")
capacities = { [0] = 16, 8, 8, 10, 10 }
run({ { itemID = 4496, quantity = 4, bagSlots = 6, targetStock = true, optional = true } }, {}, { { itemID = 4496 } })
assert(#calls == 0 and advances == 1, "Do not buy smaller bags when all four slots already have better bags")
print(
    "Optional merchant purchases: absence, stock, reserve money, receipts, currency, conditions and ingredients passed"
)
