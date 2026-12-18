local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local tomb = APR.worldCoordinateConverter:ConvertMapCoordinate(1428, 28.96, 28.93)

APR.RouteQuestStepList["Forever-Blackrock-Depths-Key"] = {
    label = L["Forever - Dungeon - Blackrock Depths"] .. " - " .. (KEYRING or L["OPTIONAL_KEY_SIDE_QUEST"]),
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Dungeons,
    mapID = 1428,
    conditions = { MinLevel = 48, IsQuestUncompleted = 3802 },
    levelRange = { min = 48 },
    autoStartOnMap = false,
    steps = {
        {
            -- The brazier lets Hardcore characters see the spirit while alive.
            Waypoint = 3802,
            Note = { "CLICK_BRAZIER" },
            Coord = { x = -1126.86, y = -7583.47 },
            Range = 3,
            DontHaveAura = 417803,
            Hardcore = true,
            IsQuestNotOnQuest = 3802,
            IsQuestUncompleted = 3802,
            Zone = 1428,
        },
        {
            PickUp = { 3801 },
            Note = { "DEATH_RELEASE", "TALK_NPC" },
            Coord = tomb,
            RaidIcon = { { npcID = 8888, questID = 3801 } },
            Hardcore = false,
            Zone = 1428,
        },
        {
            PickUp = { 3801 },
            Coord = tomb,
            RaidIcon = { { npcID = 8888, questID = 3801 } },
            Hardcore = true,
            Zone = 1428,
        },
        {
            Done = { 3801 },
            Coord = tomb,
            RaidIcon = { { npcID = 8888, questID = 3801 } },
            IsQuestOnQuest = 3801,
            Zone = 1428,
        },
        {
            PickUp = { 3802 },
            Coord = tomb,
            RaidIcon = { { npcID = 8888, questID = 3802 } },
            IsQuestCompleted = 3801,
            Zone = 1428,
        },
        {
            EnterInstance = { dungeonKey = "INSTANCE_230", questID = 3802 },
            Coord = APR.worldCoordinateConverter:ConvertMapCoordinate(1427, 27.07, 72.51),
            Dungeon = "INSTANCE_230",
            InstanceQuest = true,
            IsQuestOnQuest = 3802,
            Zone = 1427,
        },
        {
            KillNPC = { dungeonKey = "INSTANCE_230", npcID = 9056, name = "Fineous Darkvire" },
            NoArrow = true,
            Dungeon = "INSTANCE_230",
            InstanceQuest = true,
            IsQuestOnQuest = 3802,
            Not = { IsQuestReadyForTurnIn = 3802 },
        },
        {
            Qpart = { [3802] = { 1 } },
            NoArrow = true,
            Dungeon = "INSTANCE_230",
            InstanceQuest = true,
            RaidIcon = { { npcID = 9056, questID = 3802, objectiveIndex = 1 } },
            IsQuestOnQuest = 3802,
        },
        {
            -- The monument inside the instance is the turn-in object, not the outdoor spirit.
            Done = { 3802 },
            NoArrow = true,
            Dungeon = "INSTANCE_230",
            InstanceQuest = true,
            IsQuestOnQuest = 3802,
        },
        { RouteCompleted = true },
    },
}
