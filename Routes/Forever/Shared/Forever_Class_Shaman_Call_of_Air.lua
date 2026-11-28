local map = APR.worldCoordinateConverter
local prate = map:ConvertMapCoordinate(1441, 53.54, 42.65)
local hordeAirQuests = { 1531, 1532, 96136 }
local noHordeAirQuest = {
    Not = {
        AnyOf = {
            { IsOneOfQuestsCompleted = hordeAirQuests },
            { IsQuestOnQuest = 1531 },
            { IsQuestOnQuest = 1532 },
            { IsQuestOnQuest = 96136 },
        },
    },
}

APR.RouteQuestStepList["Forever-Shared-Class-Shaman-Call-of-Air"] = {
    label = BINDING_NAME_MULTICASTACTIONBUTTON4,
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Class,
    mapID = 1441,
    levelRange = { min = 30 },
    autoStartOnMap = false,
    conditions = {
        Class = "SHAMAN",
        MinLevel = 30,
        AnyOf = {
            { Faction = "Alliance", Race = "Dwarf", IsQuestUncompleted = 94789 },
            { Faction = "Horde", Race = { "Orc", "Tauren", "Troll", "Skyborne" }, Not = { IsOneOfQuestsCompleted = hordeAirQuests } },
        },
    },
    nextRoute = {
        { route = "Forever-Shared-Class-Shaman-Tempests-Weapons" },
        {
            route = "Forever-Shared-Dungeons-Razorfen-Kraul",
            conditions = {
                AnyOf = {
                    { Faction = "Alliance", IsQuestOnQuest = 96264, Not = { IsQuestReadyForTurnIn = 96264 } },
                    { Faction = "Horde", IsQuestOnQuest = 79360, Not = { IsQuestReadyForTurnIn = 79360 } },
                },
            },
        },
    },
    steps = {
        {
            PickUp = { 94789 },
            Coord = map:ConvertMapCoordinate(1455, 47.15, 13.87),
            RaidIcon = { { npcID = 258098, questID = 94789 } },
            Faction = "Alliance",
            Zone = 1455,
        },
        {
            Done = { 94789 },
            Coord = map:ConvertMapCoordinate(1417, 59.84, 27.57),
            RaidIcon = { { npcID = 259023, questID = 94789 } },
            Faction = "Alliance",
            IsQuestOnQuest = 94789,
            Zone = 1417,
        },
        {
            PickUp = { 1531 },
            Coord = map:ConvertMapCoordinate(1454, 37.96, 37.73),
            RaidIcon = { { npcID = 5892, questID = 1531 } },
            AllOf = { noHordeAirQuest },
            Faction = "Horde",
            Race = { "Orc", "Troll" },
            Zone = 1454,
        },
        {
            PickUp = { 1532 },
            Coord = map:ConvertMapCoordinate(1456, 25.16, 20.51),
            RaidIcon = { { npcID = 5906, questID = 1532 } },
            AllOf = { noHordeAirQuest },
            Faction = "Horde",
            Race = "Tauren",
            Zone = 1456,
        },
        {
            PickUp = { 96136 },
            Coord = map:ConvertMapCoordinate(1412, 33.38, 22.57),
            RaidIcon = { { npcID = 259119, questID = 96136 } },
            AllOf = { noHordeAirQuest },
            Faction = "Horde",
            Race = "Skyborne",
            Zone = 1412,
        },
        {
            Done = { 1531 },
            Coord = prate,
            RaidIcon = { { npcID = 5905, questID = 1531 } },
            Faction = "Horde",
            IsQuestOnQuest = 1531,
            Zone = 1441,
        },
        {
            Done = { 1532 },
            Coord = prate,
            RaidIcon = { { npcID = 5905, questID = 1532 } },
            Faction = "Horde",
            IsQuestOnQuest = 1532,
            Zone = 1441,
        },
        {
            Done = { 96136 },
            Coord = prate,
            RaidIcon = { { npcID = 5905, questID = 96136 } },
            Faction = "Horde",
            IsQuestOnQuest = 96136,
            Zone = 1441,
        },
        {
            PickUp = { 96264 },
            Coord = map:ConvertMapCoordinate(1417, 59.84, 27.57),
            RaidIcon = { { npcID = 259023, questID = 96264 } },
            Faction = "Alliance",
            IsQuestCompleted = 94789,
            Zone = 1417,
        },
        {
            PickUp = { 79360 },
            Coord = prate,
            RaidIcon = { { npcID = 5905, questID = 79360 } },
            Faction = "Horde",
            IsOneOfQuestsCompleted = hordeAirQuests,
            Zone = 1441,
        },
        { RouteCompleted = true },
    },
}
