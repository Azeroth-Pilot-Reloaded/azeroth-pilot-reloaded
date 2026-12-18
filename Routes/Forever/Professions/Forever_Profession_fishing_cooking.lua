local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local map = APR.worldCoordinateConverter
local title = (PROFESSIONS_FISHING or L["Forever - Pêche"]) .. " + " .. (PROFESSIONS_COOKING or L["Forever - Cuisine"])
local heming = map:ConvertMapCoordinate(1434, 27.42, 77.17)
local yance = map:ConvertMapCoordinate(1434, 28.23, 74.34)
local pagle = map:ConvertMapCoordinate(1445, 58.61, 60.06)
local dirge = map:ConvertMapCoordinate(1446, 52.63, 28.11)
local river = map:ConvertMapCoordinate(1444, 62.33, 52.44)

for _, faction in ipairs({ "Alliance", "Horde" }) do
    local alliance = faction == "Alliance"
    local city = alliance and 1453 or 1456
    local angler = alliance and { x = 767.5, y = -8802.5 } or { x = -69, y = -1172.5 }
    local cook = alliance and { x = 364.5, y = -8611 } or { x = -12.5, y = -1219.5 }
    local supplier = alliance and { x = 765.5, y = -8804 } or { x = -65.5, y = -1177 }
    local fishingTrainer = alliance and 5493 or 3028
    local cookingTrainer = alliance and 5482 or 3026
    local tackle = alliance and 5494 or 3029
    local pond = alliance and map:ConvertMapCoordinate(1429, 47.12, 63.95) or map:ConvertMapCoordinate(1412, 44.18, 64.26)
    local canal = alliance and map:ConvertMapCoordinate(1453, 55.18, 69.69) or map:ConvertMapCoordinate(1456, 41.48, 57.88)
    local lake = alliance and map:ConvertMapCoordinate(1440, 48.81, 68.29) or map:ConvertMapCoordinate(1442, 45.58, 60.04)
    local book = alliance and map:ConvertMapCoordinate(1440, 49.48, 67.09) or map:ConvertMapCoordinate(1443, 26.16, 69.65)
    local trout = alliance and map:ConvertMapCoordinate(1445, 59.50, 36.56) or map:ConvertMapCoordinate(1443, 23.92, 73.24)
    local fishingIntro = alliance and 6609 or 6608
    local cookingIntro = alliance and 6612 or 6611
    local capital = alliance and 1455 or 1454
    local steps = {
        { LearnProfession = 2550, Coord = cook, RaidIcon = cookingTrainer, Zone = city, Note = { "FOREVER_PROF_COOKING_LEARN" } },
        { LearnProfession = 7620, Coord = angler, RaidIcon = fishingTrainer, Zone = city, Note = { "FOREVER_PROF_FISHING_LEARN" } },
        {
            BuyMerchant = {
                { itemID = 6256, quantity = 1, targetStock = true },
                { itemID = 6529, quantity = 3, targetStock = true, optional = true },
            },
            Coord = supplier, RaidIcon = tackle, Zone = city, Note = { "FOREVER_PROF_FISHING_LEARN" },
            Skill = { skillID = 356, operator = "<", rank = 50 },
        },
    }

    -- Buy the recipes while passing their vendors, but learn each only after
    -- reaching its cooking requirement. On a restart, keep any unused scrolls.
    local recipes = {
        { item = 6325, spell = 7751, rank = 50, npc = tackle, zone = city, coord = supplier },
        { item = 6330, spell = 7755, rank = 175, npc = tackle, zone = city, coord = supplier },
        {
            item = 6328, spell = 7753, rank = 100, npc = alliance and 66 or 3027, zone = alliance and 1429 or 1456,
            coord = alliance and { x = 84, y = -9494 } or { x = -15.5, y = -1215 },
        },
    }
    for _, recipe in ipairs(recipes) do
        table.insert(steps, {
            BuyMerchant = { { itemID = recipe.item, quantity = 1, targetStock = true } },
            Coord = recipe.coord, RaidIcon = recipe.npc, Zone = recipe.zone, DontHaveSpell = recipe.spell,
            Skill = { skillID = 185, operator = "<", rank = recipe.rank },
        })
    end

    local apprentice = {
        {
            LootItems = { { itemID = 6291, quantity = 50, includeBank = false } },
            Coord = pond, Zone = alliance and 1429 or 1412, Skill = { skillID = 185, operator = "<", rank = 50 },
        },
        { SkillGoal = { skillID = 356, rank = 50 }, Coord = pond, Zone = alliance and 1429 or 1412 },
        { UseItem = { itemID = 6325 }, DontHaveSpell = 7751, Skill = { skillID = 185, operator = "<", rank = 50 } },
        { SkillGoal = { skillID = 185, rank = 50 }, Note = { "FOREVER_PROF_FISHING_COOKING_CRAFT_CATCH" } },
        { Grind = 10, Note = { "FOREVER_PROF_FISHING_JOURNEYMAN" } },
        { LearnProfession = 3102, Coord = cook, RaidIcon = cookingTrainer, Zone = city, Note = { "FOREVER_PROF_COOKING_JOURNEYMAN" } },
        { LearnProfession = 7731, Coord = angler, RaidIcon = fishingTrainer, Zone = city, Note = { "FOREVER_PROF_FISHING_JOURNEYMAN" } },
        {
            LootItems = { { itemID = 6289, quantity = 55, includeBank = false } },
            Coord = canal, Zone = city, Skill = { skillID = 185, operator = "<", rank = 100 },
        },
        { SkillGoal = { skillID = 356, rank = 125 }, Coord = canal, Zone = city },
        { UseItem = { itemID = 6328 }, DontHaveSpell = 7753, Skill = { skillID = 185, operator = "<", rank = 100 } },
        { SkillGoal = { skillID = 185, rank = 100 }, Note = { "FOREVER_PROF_FISHING_COOKING_CRAFT_CATCH" } },
        { Grind = 20, Note = { "FOREVER_PROF_FISHING_EXPERT" } },
    }
    for _, step in ipairs(apprentice) do
        table.insert(steps, step)
    end

    local expert = {
        {
            BuyMerchant = { { itemID = 16083, quantity = 1, targetStock = true } },
            Coord = heming, RaidIcon = 2626, Zone = 1434, DontHaveSpell = 7732, Note = { "FOREVER_PROF_FISHING_EXPERT" },
            Skill = { skillID = 356, operator = "<", rank = 151 },
        },
        { UseItem = { itemID = 16083 }, DontHaveSpell = 7732, Skill = { skillID = 356, operator = "<", rank = 151 } },
        {
            BuyMerchant = { { itemID = 17062, quantity = 1, targetStock = true } },
            Coord = yance, RaidIcon = 2664, Zone = 1434, DontHaveSpell = 20916, Skill = { skillID = 185, operator = "<", rank = 225 },
        },
        {
            BuyMerchant = { { itemID = 13941, quantity = 1, targetStock = true } },
            Coord = yance, RaidIcon = 2664, Zone = 1434, DontHaveSpell = 18241, Skill = { skillID = 185, operator = "<", rank = 300 },
        },
        {
            LootItems = { { itemID = 6308, quantity = 100, includeBank = false } },
            Coord = lake, Zone = alliance and 1440 or 1442, Skill = { skillID = 185, operator = "<", rank = 175 },
        },
        { SkillGoal = { skillID = 356, rank = 205 }, Coord = lake, Zone = alliance and 1440 or 1442 },
        { UseItem = { itemID = 6330 }, DontHaveSpell = 7755, Skill = { skillID = 185, operator = "<", rank = 175 } },
        { SkillGoal = { skillID = 185, rank = 125 }, Note = { "FOREVER_PROF_FISHING_COOKING_CRAFT_CATCH" } },
        {
            BuyMerchant = { { itemID = 16072, quantity = 1, targetStock = true } },
            Coord = book, RaidIcon = alliance and 3955 or 12033, Zone = alliance and 1440 or 1443,
            DontHaveSpell = 3413, Skill = { skillID = 185, operator = "<", rank = 151 }, Note = { "FOREVER_PROF_COOKING_EXPERT" },
        },
        { UseItem = { itemID = 16072 }, DontHaveSpell = 3413, Skill = { skillID = 185, operator = "<", rank = 151 } },
        { SkillGoal = { skillID = 185, rank = 175 }, Note = { "FOREVER_PROF_FISHING_COOKING_CRAFT_CATCH" } },
        {
            LootItems = { { itemID = 8365, quantity = 55, includeBank = false } },
            Coord = trout, Zone = alliance and 1445 or 1443, Skill = { skillID = 185, operator = "<", rank = 225 },
        },
        { SkillGoal = { skillID = 356, rank = 225 }, Coord = trout, Zone = alliance and 1445 or 1443 },
        { UseItem = { itemID = 17062 }, DontHaveSpell = 20916, Skill = { skillID = 185, operator = "<", rank = 225 } },
        { SkillGoal = { skillID = 185, rank = 225 }, Note = { "FOREVER_PROF_FISHING_COOKING_CRAFT_CATCH" } },
    }
    for _, step in ipairs(expert) do
        table.insert(steps, step)
    end

    -- Take both referrals in the same capital and bring the lures before leaving.
    local artisan = {
        { Grind = 35, Note = { alliance and "FOREVER_PROF_FISHING_NAT_PAGLE_ANGLER_EXTREME_ALLIANCE" or "FOREVER_PROF_FISHING_NAT_PAGLE_ANGLER_EXTREME_HORDE" } },
        {
            PickUp = { cookingIntro }, Coord = alliance and { x = -1188.5, y = -4761.5 } or { x = -4485.5, y = 1769 },
            RaidIcon = alliance and 5159 or 3399, IsQuestUncompleted = 6610, IsQuestNotOnQuest = 6610, Zone = capital,
        },
        {
            PickUp = { fishingIntro }, Coord = alliance and map:ConvertMapCoordinate(1455, 48.07, 6.91) or map:ConvertMapCoordinate(1454, 69.8, 29.21),
            RaidIcon = alliance and 5161 or 3332, IsQuestUncompleted = 6607, IsQuestNotOnQuest = 6607, Zone = capital,
        },
        {
            BuyMerchant = { { itemID = 6532, quantity = 5, targetStock = true } },
            Coord = alliance and { x = -1094.5, y = -4603.5 } or { x = -4662.5, y = 1995.5 },
            RaidIcon = alliance and 5162 or 3333, Zone = capital, Skill = { skillID = 356, operator = "<", rank = 300 },
        },
        {
            LootItems = { { itemID = 12207, quantity = 12, includeBank = false } },
            Coord = map:ConvertMapCoordinate(1425, 58.76, 51.05), RaidIcon = 7808, Zone = 1425,
            IsQuestUncompleted = 6610, Note = { "FOREVER_PROF_COOKING_GIANT_EGGS" },
        },
        {
            BuyMerchant = { { itemID = 8932, quantity = 20, targetStock = true } },
            Coord = alliance and { x = -4554, y = -3690.5 } or { x = -2460.5, y = -5478 },
            RaidIcon = alliance and 4891 or 11116, Zone = alliance and 1445 or 1441, IsQuestUncompleted = 6610,
        },
        {
            LootItems = { { itemID = 7974, quantity = 10, includeBank = false } },
            Coord = map:ConvertMapCoordinate(1445, 55.6, 63.5), RaidIcon = 4404, Zone = 1445,
            IsQuestUncompleted = 6610, Note = { "FOREVER_PROF_COOKING_ZESTY_CLAM_MEAT" },
        },
        { Done = { fishingIntro }, Coord = pagle, RaidIcon = 12919, IsQuestOnQuest = fishingIntro, Zone = 1445 },
        { PickUp = { 6607 }, Coord = pagle, RaidIcon = 12919, Zone = 1445 },
        { Done = { cookingIntro }, Coord = dirge, RaidIcon = 8125, IsQuestOnQuest = cookingIntro, Zone = 1446 },
        { PickUp = { 6610 }, Coord = dirge, RaidIcon = 8125, Zone = 1446 },
        { Done = { 6610 }, Coord = dirge, RaidIcon = 8125, IsQuestOnQuest = 6610, Zone = 1446 },
    }
    for _, step in ipairs(artisan) do
        table.insert(steps, step)
    end
    local catches = {
        { item = 16967, zone = 1444, coord = river, note = "FOREVER_PROF_FISHING_FERALAS_AHI" },
        { item = 16968, zone = 1443, coord = alliance and map:ConvertMapCoordinate(1443, 39.69, 22.14) or map:ConvertMapCoordinate(1443, 26.12, 76.06), note = "FOREVER_PROF_FISHING_SAR_THERIS_STRIKER_ALLIANCE" },
        { item = 16969, zone = 1434, coord = map:ConvertMapCoordinate(1434, 31.83, 31.94), note = "FOREVER_PROF_FISHING_SAVAGE_COAST_BLUE_SAILFIN_ALLIANCE" },
        { item = 16970, zone = 1435, coord = map:ConvertMapCoordinate(1435, 90.10, 73.31), note = "FOREVER_PROF_FISHING_MISTY_REED_MAHI_MAHI" },
    }
    for _, catch in ipairs(catches) do
        table.insert(steps, {
            LootItems = { { itemID = catch.item, quantity = 1, includeBank = false, questID = 6607 } },
            Coord = catch.coord, Note = { catch.note }, IsQuestOnQuest = 6607, Zone = catch.zone,
        })
    end
    table.insert(steps, { Done = { 6607 }, Coord = pagle, RaidIcon = 12919, IsQuestOnQuest = 6607, Zone = 1445 })
    table.insert(steps, {
        LootItems = { { itemID = 13758, quantity = 120, includeBank = false } },
        Coord = river, MapMarkers = { map:ConvertMapCoordinate(1444, 63.13, 51.49) }, Zone = 1444,
        Skill = { skillID = 185, operator = "<", rank = 300 },
    })
    table.insert(steps, { SkillGoal = { skillID = 356, rank = 300 }, Coord = river, Zone = 1444 })
    table.insert(steps, { UseItem = { itemID = 13941 }, DontHaveSpell = 18241, Skill = { skillID = 185, operator = "<", rank = 300 } })
    table.insert(steps, { SkillGoal = { skillID = 185, rank = 300 }, Note = { "FOREVER_PROF_FISHING_COOKING_CRAFT_CATCH" } })
    table.insert(steps, { RouteCompleted = true })
    APR.RouteQuestStepList["Forever-" .. faction .. "-Profession-fishing-cooking"] = {
        label = title,
        expansion = APR.EXPANSIONS.Forever,
        gameVersion = APR.GAME_VERSIONS.Forever,
        category = APR.CATEGORIES.Professions,
        levelRange = { min = 1, max = 60 },
        mapID = city,
        conditions = { Faction = faction },
        autoStartOnMap = false,
        steps = steps,
    }
end
