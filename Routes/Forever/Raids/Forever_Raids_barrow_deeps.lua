local L = LibStub("AceLocale-3.0"):GetLocale("APR")

APR.RouteQuestStepList["Forever-Raids-barrow-deeps"] = {
    label = L["FOREVER_RAID_BARROW_DEEPS"],
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Raids,
    mapID = 2482,
    conditions = {
        MinLevel = 60,
    },
    levelRange = {
        min = 60,
    },
    autoStartOnMap = false,
    -- Approach from Hyjal and finish the five shard bosses at Chillhowl's gate.
    -- Only one raider needs the brooch to open the prison for the group.
    steps = { {
            EnterInstance = {
                dungeonKey = "INSTANCE_3052",
            },
            Coord = APR.worldCoordinateConverter:ConvertMapCoordinate(2482, 68.87, 62.47),
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            Zone = 2482,
            _index = 1,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259866,
                name = "Well of Sorrow",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 2,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259904,
                name = "Elder Tangleclaw",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 3,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259907,
                name = "Amethrax",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 4,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259902,
                name = "Khalith the Dreadspinner",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 5,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259867,
                name = "Chillhowl",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 6,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259911,
                name = "Del'lynar Songwood",
            },
            Note = { "OPTIONAL_KEY_SIDE_QUEST" },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 7,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259905,
                name = "Ravus and Darlissa",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 8,
        }, {
            KillNPC = {
                dungeonKey = "INSTANCE_3052",
                npcID = 259912,
                name = "Sonya Darkhallow",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 9,
        }, {
            LeaveInstance = {
                dungeonKey = "INSTANCE_3052",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_3052",
            InstanceQuest = true,
            _index = 10,
        }, {
            RouteCompleted = true,
            _index = 11,
        } },
}

local honored = { factionID = 2819, level = APR.REPUTATION_STANDING.Honored, type = APR.REPUTATION_TYPE.Standard }

APR.RouteQuestStepList["Forever-Raids-barrow-deeps-key"] = {
    label = L["FOREVER_RAID_BARROW_DEEPS"] .. " - " .. (KEYRING or L["OPTIONAL_KEY_SIDE_QUEST"]),
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Raids,
    mapID = 1452,
    conditions = { MinLevel = 60, IsQuestUncompleted = 96266 },
    levelRange = { min = 60 },
    autoStartOnMap = false,
    steps = {
        {
            LootItems = {
                { itemID = 277178, quantity = 1 },
                { itemID = 277175, quantity = 1 },
                { itemID = 277179, quantity = 1 },
                { itemID = 277174, quantity = 1 },
                { itemID = 277172, quantity = 1 },
            },
            NoArrow = true,
            IsQuestNotOnQuest = 96265,
            IsQuestUncompleted = 96265,
            ItemCount = { itemID = 277154, count = 1, operator = "<" },
        },
        {
            UseItem = { itemID = 277172 },
            NoArrow = true,
            AllOf = {
                { ItemCount = { itemID = 277172, count = 1, operator = ">=" } },
                { ItemCount = { itemID = 277174, count = 1, operator = ">=" } },
                { ItemCount = { itemID = 277175, count = 1, operator = ">=" } },
                { ItemCount = { itemID = 277178, count = 1, operator = ">=" } },
                { ItemCount = { itemID = 277179, count = 1, operator = ">=" } },
            },
            IsQuestNotOnQuest = 96265,
            IsQuestUncompleted = 96265,
        },
        {
            PickUp = { 96265 },
            Button = { ["96265"] = 277154 },
            NoArrow = true,
            IsQuestNotOnQuest = 96265,
            IsQuestUncompleted = 96265,
            ItemCount = { itemID = 277154, count = 1, operator = ">=" },
        },
        {
            Done = { 96265 },
            Coord = { x = -4074.5, y = 6621 },
            RaidIcon = { { npcID = 268606, questID = 96265 } },
            IsQuestOnQuest = 96265,
            Zone = 1452,
        },
        {
            PickUp = { 96266 },
            Coord = { x = -4074.5, y = 6621 },
            RaidIcon = { { npcID = 268606, questID = 96266 } },
            IsQuestCompleted = 96265,
            IsQuestNotOnQuest = 96266,
            IsQuestUncompleted = 96266,
            Zone = 1452,
        },
        {
            Reputation = honored,
            NoArrow = true,
            IsQuestOnQuest = 96266,
            ItemCount = { itemID = 277153, count = 1, operator = "<" },
        },
        {
            -- The player confirms the quartermaster's price manually.
            LootItems = { { itemID = 277153, quantity = 1, questID = 96266 } },
            Coord = { x = -4074, y = 6622.5 },
            RaidIcon = { { npcID = 266861, questID = 96266 } },
            ReputationLevel = honored,
            IsQuestOnQuest = 96266,
            Zone = 1452,
        },
        {
            LootItems = {
                { itemID = 12360, quantity = 2, questID = 96266 },
                { itemID = 16203, quantity = 1, questID = 96266 },
            },
            NoArrow = true,
            IsQuestOnQuest = 96266,
        },
        {
            Done = { 96266 },
            Coord = { x = -4074.5, y = 6621 },
            RaidIcon = { { npcID = 268606, questID = 96266 } },
            IsQuestOnQuest = 96266,
            IsQuestReadyForTurnIn = 96266,
            Zone = 1452,
        },
        { RouteCompleted = true },
    },
}
