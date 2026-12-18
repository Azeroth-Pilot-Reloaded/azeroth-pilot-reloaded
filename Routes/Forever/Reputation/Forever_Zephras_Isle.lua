local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local label = APR.CATEGORIES.Reputation .. " - " .. L["Forever - Alliance-Horde - Zephras Isle"]
local quartermasters = {
    {
        key = "Forever-Reputation-High-Order",
        faction = "Alliance",
        factionID = 2779,
        npcID = 276170,
        zone = 1416,
        coord = { x = 457, y = 421.5, z = 110.8 },
        donations = { 99191, 99192, 99193, 99194 },
        additionalRunecloth = 99195,
    },
    {
        key = "Forever-Reputation-Windshapers",
        faction = "Horde",
        factionID = 2778,
        npcID = 276171,
        zone = 1412,
        coord = { x = 375, y = -654.5, z = 180.3 },
        donations = { 99196, 99197, 99198, 99199 },
        additionalRunecloth = 99200,
    },
}
local cloth = {
    { itemID = 2592, level = 12 },
    { itemID = 4306, level = 26 },
    { itemID = 4338, level = 40 },
    { itemID = 14047, level = 50 },
}

for _, city in ipairs(quartermasters) do
    local steps = {}
    local exalted = { factionID = city.factionID, level = 8, type = APR.REPUTATION_TYPE.Standard }
    local available = { { MinLevel = 50 } }

    -- Prepare all eligible first donations in one trip. Each exchange takes
    -- place entirely at the quartermaster, without a quest in the log.
    for index, material in ipairs(cloth) do
        local questID = city.donations[index]
        steps[#steps + 1] = {
            LootItems = { { itemID = material.itemID, quantity = 60, includeBank = false, questID = questID } },
            Note = { "FOREVER_REPUTATION_ACTIVITY_CITY" },
            NoArrow = true,
            Faction = city.faction,
            MinLevel = material.level,
            IsQuestUncompleted = questID,
            SkipForReputation = exalted,
        }
        if material.level < 50 then
            available[#available + 1] = { MinLevel = material.level, IsQuestUncompleted = questID }
        end
    end

    -- The first runecloth donation unlocks stacks of twenty. Subsequent
    -- exchanges advance by standing, even when the quest ID is reused.
    steps[#steps + 1] = {
        LootItems = { { itemID = 14047, quantity = 20, includeBank = false, questID = city.additionalRunecloth } },
        Note = { "FOREVER_REPUTATION_ACTIVITY_CITY" },
        NoArrow = true,
        Faction = city.faction,
        MinLevel = 50,
        IsQuestCompleted = city.donations[4],
        SkipForReputation = exalted,
    }
    for level = 5, 8 do
        local target = { factionID = city.factionID, level = level, type = APR.REPUTATION_TYPE.Standard }
        steps[#steps + 1] = {
            Reputation = target,
            SkipForReputation = target,
            Note = { "FOREVER_REPUTATION_ACTIVITY_CITY" },
            Coord = city.coord,
            RaidIcon = { { npcID = city.npcID } },
            Faction = city.faction,
            AnyOf = available,
            Zone = city.zone,
        }
    end
    steps[#steps + 1] = { RouteCompleted = true }
    APR.RouteQuestStepList[city.key] = {
        expansion = APR.EXPANSIONS.Forever,
        gameVersion = APR.GAME_VERSIONS.Forever,
        category = APR.CATEGORIES.Reputation,
        label = label,
        autoStartOnMap = false,
        mapID = city.zone,
        levelRange = { min = 12, max = 60 },
        conditions = { Faction = city.faction, MinLevel = 12 },
        steps = steps,
    }
end
