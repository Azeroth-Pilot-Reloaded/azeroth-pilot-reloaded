local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local hasKey = { ItemCount = { itemID = 18249, count = 1, includeBank = true } }

APR.RouteQuestStepList["Forever-Dire-Maul-Key"] = {
    label = L["Forever - Dungeon - Dire Maul"] .. " - " .. (KEYRING or L["OPTIONAL_KEY_SIDE_QUEST"]),
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Dungeons,
    mapID = 1444,
    conditions = { MinLevel = 54 },
    levelRange = { min = 54 },
    autoStartOnMap = false,
    steps = {
        {
            -- The north and west gates require the very key being collected.
            EnterInstance = { dungeonKey = "INSTANCE_429", entranceID = "entrance-9005-from-1444-at-6485-2954" },
            Coord = APR.worldCoordinateConverter:ConvertMapCoordinate(1444, 64.85, 29.54),
            Dungeon = "INSTANCE_429",
            InstanceQuest = true,
            Not = hasKey,
            Zone = 1444,
        },
        {
            -- Keep the dialogue hint and target active throughout the chase.
            KillNPC = { dungeonKey = "INSTANCE_429", npcID = 14354, name = "Pusillin" },
            Note = { "TALK_NPC", "FOLLOW" },
            NoArrow = true,
            Dungeon = "INSTANCE_429",
            InstanceQuest = true,
            Not = hasKey,
        },
        {
            LootItems = { { itemID = 18249, quantity = 1, includeBank = true } },
            NoArrow = true,
            Dungeon = "INSTANCE_429",
            InstanceQuest = true,
            RaidIcon = { { npcID = 14354 } },
        },
        { RouteCompleted = true },
    },
}
