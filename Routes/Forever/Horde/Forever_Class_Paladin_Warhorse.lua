local map = APR.worldCoordinateConverter
local danitha = map:ConvertMapCoordinate(1420, 22.09, 44.66)

APR.RouteQuestStepList["Forever-Horde-Class-Paladin-Warhorse"] = {
    label = LOCALIZED_CLASS_NAMES_MALE.PALADIN .. " - " .. MOUNTS,
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Class,
    mapID = 1458,
    levelRange = { min = 40 },
    autoStartOnMap = false,
    conditions = { Faction = "Horde", Class = "PALADIN", Race = "Scourge", MinLevel = 40, IsQuestUncompleted = 94971 },
    steps = {
        {
            PickUp = { 97022 },
            Coord = map:ConvertMapCoordinate(1458, 47.39, 14.89),
            RaidIcon = { { npcID = 260093, questID = 97022 } },
            IsQuestNotOnQuest = 94971,
            Zone = 1458,
        },
        {
            Done = { 97022 },
            Coord = danitha,
            RaidIcon = { { npcID = 246378, questID = 97022 } },
            IsQuestOnQuest = 97022,
            Zone = 1420,
        },
        { PickUp = { 94971 }, Coord = danitha, RaidIcon = { { npcID = 246378, questID = 94971 } }, Zone = 1420, },
        {
            Done = { 94971 },
            Coord = danitha,
            RaidIcon = { { npcID = 246378, questID = 94971 } },
            IsQuestOnQuest = 94971,
            Zone = 1420,
        },
        { RouteCompleted = true },
    },
}
