local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local map = APR.worldCoordinateConverter

-- Manual seasonal routes. Pick up the capital errands together and finish the
-- long trips on the same continent before returning to the holiday vendors.
for _, faction in ipairs({ "Alliance", "Horde" }) do
    local alliance = faction == "Alliance"
    local city = alliance and 1455 or 1454
    local stall = alliance and { x = -980, y = -4924 } or { x = -4428.5, y = 1652 }
    local merchant = { { npcID = alliance and 13433 or 13418 } }
    local foodVendor = alliance and stall or { x = -4427, y = 1657.5 }
    local foodIcon = { { npcID = alliance and 13433 or 13420 } }
    local host = alliance and { x = -976, y = -4914.5 } or { x = -4417, y = 1627 }
    local hostIcon = { { npcID = alliance and 13444 or 13445 } }
    local historian = alliance and { x = -1326.5, y = -4631.5 } or { x = -4223, y = 1938 }
    local historianIcon = { { npcID = alliance and 2916 or 13417 } }
    local snowman = { x = -209, y = 147.5 }
    local visit = alliance and 7022 or 6961
    local treats = alliance and 7025 or 6962
    local reason = alliance and 7062 or 6964
    local book = alliance and 7063 or 7061
    local theft = alliance and 7042 or 6963
    local greench = alliance and 7043 or 6983
    local thanks = alliance and 7045 or 6984
    local rescue = alliance and 8762 or 8746
    local holly = alliance and 8763 or 8799
    local needsCookies = { itemID = 17197, count = 5, operator = "<", includeBank = false }

    local needsEggs = { itemIDs = { 6889, 17197 }, count = 5, operator = "<", includeBank = false }
    local steps = {
        { PickUp = { theft }, Coord = stall, RaidIcon = merchant, MinLevel = 30, Zone = city },
        { PickUp = { rescue }, Coord = stall, RaidIcon = merchant, MinLevel = 40, Zone = city },
        {
            Qpart = { [rescue] = { 2 } }, Button = { [rescue .. "-2"] = 21315 },
            Note = { "OPEN_BAG" }, IsQuestOnQuest = rescue, NoArrow = true,
        },
        {
            PickUp = { reason }, Coord = alliance and { x = -953, y = -4882.5 } or { x = -4394, y = 1663.5 },
            RaidIcon = { { npcID = alliance and 1365 or 9550 } }, Zone = city,
        },
    }

    -- The capital invitation is redundant after taking a different city's invitation.
    local invited = { { IsQuestOnQuest = treats }, { IsQuestCompleted = treats } }
    for _, other in ipairs(alliance and { 7023 } or { 7021, 7024 }) do
        table.insert(invited, { IsQuestOnQuest = other })
        table.insert(invited, { IsQuestCompleted = other })
        table.insert(steps, { Done = { other }, IsQuestOnQuest = other, Coord = host, RaidIcon = hostIcon, Zone = city })
    end

    local errands = {
        { PickUp = { visit }, Coord = stall, RaidIcon = merchant, Not = { AnyOf = invited }, Zone = city },
        { Done = { visit }, Coord = host, RaidIcon = hostIcon, IsQuestOnQuest = visit, Zone = city },
        { PickUp = { treats }, Coord = host, RaidIcon = hostIcon, Zone = city },
        {
            BuyMerchant = { { itemID = 1179, quantity = 1, targetStock = true, questID = treats } },
            Coord = alliance and { x = -857, y = -4840.5 } or { x = -4439.5, y = 1634 },
            RaidIcon = { { npcID = alliance and 5111 or 6929 } }, IsQuestOnQuest = treats, Zone = city,
        },
        { LearnProfession = 2550, IsQuestOnQuest = treats, ItemCount = needsCookies, Note = { "FOREVER_PROF_COOKING_LEARN" } },
        {
            BuyMerchant = { { itemID = 17200, quantity = 1, targetStock = true } },
            IsQuestOnQuest = treats, ItemCount = needsCookies, DontHaveSpell = 21143,
            Coord = foodVendor, RaidIcon = foodIcon, Zone = city,
        },
        {
            UseItem = { itemID = 17200 }, DontHaveSpell = 21143, IsQuestOnQuest = treats,
            ItemCount = { itemID = 17200, count = 1, includeBank = false }, AllOf = { { ItemCount = needsCookies } }, NoArrow = true,
        },
        {
            BuyMerchant = { { itemID = 17194, quantity = 5, targetStock = true } },
            Coord = foodVendor, RaidIcon = foodIcon, IsQuestOnQuest = treats, Zone = city,
            ItemCount = { itemIDs = { 17194, 17197 }, count = 5, operator = "<", includeBank = false },
        },
        { Done = { reason }, Coord = historian, RaidIcon = historianIcon, IsQuestOnQuest = reason, Zone = city },
        { PickUp = { book }, Coord = historian, RaidIcon = historianIcon, IsQuestCompleted = reason, Zone = city },
        {
            Done = { book }, Coord = alliance and { x = -1022.5, y = -4866 } or { x = -112.5, y = -1209.5 },
            RaidIcon = { { npcID = alliance and 2784 or 3057 } }, IsQuestOnQuest = book, Zone = alliance and 1455 or 1456,
        },
        {
            LootItems = { { itemID = 6889, quantity = 5, includeBank = false } },
            Coord = alliance and { x = -4117, y = -5849 } or { x = 46.5, y = -2254 },
            RaidIcon = { { npcID = alliance and 1194 or 2969 } }, MinLevel = alliance and 15 or 10,
            IsQuestOnQuest = treats, ItemCount = needsEggs, Range = alliance and 75 or 150, Zone = alliance and 1432 or 1412,
        },
        {
            LootItems = { { itemID = 6889, quantity = 5, includeBank = false } },
            Coord = { x = 1454.5, y = -9869 }, RaidIcon = { { npcID = 199 } }, Faction = "Alliance", MaxLevel = 14,
            IsQuestOnQuest = treats, ItemCount = needsEggs, Range = 150, Zone = 1436,
        },
        {
            Qpart = { [treats] = { 1 } }, IsQuestOnQuest = treats, Note = { "FOREVER_WINTER_VEIL_GINGERBREAD" },
            SpellButton = { [treats .. "-1"] = 2550 }, NoArrow = true,
        },
        {
            Qpart = { [rescue] = { 1 } }, Note = { "TALK_NPC" }, RaidIcon = { { npcID = 15664 } },
            Coord = alliance and { x = -1857, y = -6609 } or { x = -5280, y = -8086 },
            IsQuestOnQuest = rescue, Zone = alliance and 1427 or 1446,
        },
        { Done = { theft }, Coord = snowman, RaidIcon = { { npcID = 13636 } }, IsQuestOnQuest = theft, Zone = 1416 },
        { PickUp = { greench }, Coord = snowman, RaidIcon = { { npcID = 13636 } }, IsQuestCompleted = theft, Zone = 1416 },
        {
            Qpart = { [greench] = { 1 } }, Coord = map:ConvertMapCoordinate(1416, 34.33, 67.9),
            MapMarkers = {
                map:ConvertMapCoordinate(1416, 39.67, 73.5), map:ConvertMapCoordinate(1416, 30.05, 64.26),
                map:ConvertMapCoordinate(1416, 39.6, 62.92), map:ConvertMapCoordinate(1416, 31.62, 50.84),
            },
            RaidIcon = { { npcID = 13602 } }, Note = { "GROUP", "PATROLS_AROUND_AREA" },
            IsQuestOnQuest = greench, Range = 60, Zone = 1416,
        },
        { Done = { rescue }, Coord = stall, RaidIcon = merchant, IsQuestOnQuest = rescue, Zone = city },
        { Done = { greench }, Coord = stall, RaidIcon = merchant, IsQuestOnQuest = greench, Zone = city },
        { PickUp = { thanks }, Coord = stall, RaidIcon = merchant, IsQuestCompleted = greench, Zone = city },
        { Done = { thanks }, Coord = host, RaidIcon = hostIcon, IsQuestOnQuest = thanks, Zone = city },
        { Done = { treats }, Coord = host, RaidIcon = hostIcon, IsQuestOnQuest = treats, Zone = city },
        {
            PickUp = { holly }, Coord = stall, RaidIcon = merchant, IsQuestCompleted = rescue,
            MinLevel = 40, Skill = { skillID = 185, rank = 300, operator = ">=" }, NoAutoAccept = true, Zone = city,
        },
        { LootItems = { { itemID = 8150, quantity = 1, questID = holly, includeBank = false } }, IsQuestOnQuest = holly, NoArrow = true },
        { LootMoney = { copper = 50000, junkOnly = true, includeEquipped = false }, IsQuestOnQuest = holly, NoArrow = true },
        {
            Done = { holly }, Coord = alliance and map:ConvertMapCoordinate(1455, 35.02, 68.19) or map:ConvertMapCoordinate(1454, 53.57, 67.18),
            IsQuestOnQuest = holly, NoAutoTurnIn = true, Zone = city,
        },
        { RouteCompleted = true },
    }
    for _, step in ipairs(errands) do
        table.insert(steps, step)
    end

    APR.RouteQuestStepList["Forever-" .. faction .. "-Winter-Veil"] = {
        label = L["Forever - Event - Feast of Winter Veil"],
        expansion = APR.EXPANSIONS.Forever,
        gameVersion = APR.GAME_VERSIONS.Forever,
        category = APR.CATEGORIES.Events,
        mapID = city,
        conditions = { Faction = faction, MinLevel = 10 },
        levelRange = { min = 10 },
        autoStartOnMap = false,
        steps = steps,
    }
end
