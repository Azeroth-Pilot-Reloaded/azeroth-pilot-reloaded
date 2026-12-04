local L = LibStub("AceLocale-3.0"):GetLocale("APR")

APR.RouteQuestStepList["Forever-Raids-onyxias-lair-drakefire-h"] = {
    label = L["FOREVER_RAID_ONYXIAS_LAIR_DRAKEFIRE_H"],
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Raids,
    mapID = 1418,
    conditions = {
        MinLevel = 55,
        Faction = "Horde",
    },
    levelRange = {
        min = 55,
    },
    autoStartOnMap = false,
    steps = { {
            PickUp = { 98325 },
            Coord = {
                x = -2223.4,
                y = -6677.3,
            },
            InstanceQuest = true,
            RaidIcon = { {
                    npcID = 9077,
                } },
            IsOneOfQuestsUncompleted = { 98325, 4903 },
            IsQuestNotOnQuest = 98325,
            ItemCount = {
                itemID = 12563,
                operator = "==",
                count = 0,
            },
            Not = { IsQuestOnQuest = 4903 },
            Zone = 1418,
            _index = 1,
        }, {
            Done = { 98325 },
            Coord = {
                x = -2223.4,
                y = -6677.3,
            },
            InstanceQuest = true,
            RaidIcon = { {
                    npcID = 9077,
                } },
            IsOneOfQuestsUncompleted = { 98325, 4903 },
            IsQuestOnQuest = 98325,
            ItemCount = {
                itemID = 12563,
                operator = "==",
                count = 0,
            },
            Not = { IsQuestOnQuest = 4903 },
            Zone = 1418,
            _index = 2,
        }, {
            LootItems = { {
                    itemID = 12563,
                    quantity = 1,
                } },
            Note = { "FOREVER_RAID_GORETOOTH_COMMAND" },
            Coord = {
                x = -2223.4,
                y = -6677.3,
            },
            InstanceQuest = true,
            RaidIcon = { {
                    npcID = 9077,
                } },
            IsQuestNotOnQuest = 4903,
            IsQuestUncompleted = 4903,
            Zone = 1418,
            _index = 3,
        }, {
            PickUp = { 4903 },
            Button = {
                ["4903"] = 12563,
            },
            NoArrow = true,
            InstanceQuest = true,
            Faction = "Horde",
            IsQuestUncompleted = 4903,
            ItemCount = {
                itemID = 12563,
                count = 1,
            },
            _index = 4,
        }, {
            EnterInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 4903,
            _index = 5,
        }, {
            Qpart = {
                [4903] = { 1, 2, 3, 4 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 4903,
            _index = 6,
        }, {
            LeaveInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 4903,
            _index = 7,
        }, {
            Done = { 4903 },
            Coord = {
                x = -2223.4,
                y = -6677.3,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 4903,
            Zone = 1418,
            _index = 8,
        }, {
            PickUp = { 4941 },
            Coord = {
                x = -2223.4,
                y = -6677.3,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 4903 },
            IsQuestUncompleted = 4941,
            Zone = 1418,
            _index = 9,
        }, {
            Qpart = {
                [4941] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 4941,
            _index = 10,
        }, {
            Done = { 4941 },
            Coord = {
                x = -4125.2,
                y = 1920.3,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 4941,
            Zone = 1454,
            _index = 11,
        }, {
            PickUp = { 4974 },
            Coord = {
                x = -4125.2,
                y = 1920.3,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 4941 },
            IsQuestUncompleted = 4974,
            Zone = 1454,
            _index = 12,
        }, {
            EnterInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 4974,
            _index = 13,
        }, {
            Qpart = {
                [4974] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 4974,
            _index = 14,
        }, {
            LeaveInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 4974,
            _index = 15,
        }, {
            Done = { 4974 },
            Coord = {
                x = -4125.2,
                y = 1920.3,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 4974,
            Zone = 1454,
            _index = 16,
        }, {
            PickUp = { 6566 },
            Coord = {
                x = -4125.2,
                y = 1920.3,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 4974 },
            IsQuestUncompleted = 6566,
            Zone = 1454,
            _index = 17,
        }, {
            Qpart = {
                [6566] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 6566,
            _index = 18,
        }, {
            Done = { 6566 },
            Coord = {
                x = -4125.2,
                y = 1920.3,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6566,
            Zone = 1454,
            _index = 19,
        }, {
            PickUp = { 6567 },
            Coord = {
                x = -4125.2,
                y = 1920.3,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6566 },
            IsQuestUncompleted = 6567,
            Zone = 1454,
            _index = 20,
        }, {
            Done = { 6567 },
            Coord = {
                x = 1805.6,
                y = 392.1,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6567,
            Zone = 1443,
            _index = 21,
        }, {
            PickUp = { 6568 },
            Coord = {
                x = 1805.6,
                y = 392.1,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6567 },
            IsQuestUncompleted = 6568,
            Zone = 1443,
            _index = 22,
        }, {
            Done = { 6568 },
            Coord = {
                x = -1767.7,
                y = 1133.5,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6568,
            Zone = 1422,
            _index = 23,
        }, {
            PickUp = { 6569 },
            Coord = {
                x = -1767.7,
                y = 1133.5,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6568 },
            IsQuestUncompleted = 6569,
            Zone = 1422,
            _index = 24,
        }, {
            EnterInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 6569,
            _index = 25,
        }, {
            Qpart = {
                [6569] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 6569,
            _index = 26,
        }, {
            LeaveInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 6569,
            _index = 27,
        }, {
            Done = { 6569 },
            Coord = {
                x = -1767.7,
                y = 1133.5,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6569,
            Zone = 1422,
            _index = 28,
        }, {
            PickUp = { 6570 },
            Coord = {
                x = -1767.7,
                y = 1133.5,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6569 },
            IsQuestUncompleted = 6570,
            Zone = 1422,
            _index = 29,
        }, {
            UseItem = { itemID = 16787, itemSpellID = 19937 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            AnyOf = {
                { IsQuestOnQuest = 6570 },
                { IsQuestCompleted = 6570, IsQuestNotOnQuest = 6582, IsQuestUncompleted = 6582 },
            },
            DontHaveAura = 19937,
            ItemCount = { itemID = 16787, count = 1, operator = ">=" },
            Zone = 1445,
            _index = 30,
        }, {
            Done = { 6570 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6570,
            Zone = 1445,
            _index = 31,
        }, {
            PickUp = { 6582 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6570 },
            IsQuestUncompleted = 6582,
            Zone = 1445,
            _index = 32,
        }, {
            Qpart = {
                [6582] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 6582,
            _index = 33,
        }, {
            UseItem = { itemID = 16787, itemSpellID = 19937 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            AnyOf = {
                { IsQuestOnQuest = 6582 },
                { IsQuestCompleted = 6582, IsQuestNotOnQuest = 6583, IsQuestUncompleted = 6583 },
            },
            DontHaveAura = 19937,
            ItemCount = { itemID = 16787, count = 1, operator = ">=" },
            Zone = 1445,
            _index = 34,
        }, {
            Done = { 6582 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6582,
            Zone = 1445,
            _index = 35,
        }, {
            PickUp = { 6583 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6570 },
            IsQuestUncompleted = 6583,
            Zone = 1445,
            _index = 36,
        }, {
            Qpart = {
                [6583] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 6583,
            _index = 37,
        }, {
            UseItem = { itemID = 16787, itemSpellID = 19937 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            AnyOf = {
                { IsQuestOnQuest = 6583 },
                { IsQuestCompleted = 6583, IsQuestNotOnQuest = 6584, IsQuestUncompleted = 6584 },
            },
            DontHaveAura = 19937,
            ItemCount = { itemID = 16787, count = 1, operator = ">=" },
            Zone = 1445,
            _index = 38,
        }, {
            Done = { 6583 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6583,
            Zone = 1445,
            _index = 39,
        }, {
            PickUp = { 6584 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6570 },
            IsQuestUncompleted = 6584,
            Zone = 1445,
            _index = 40,
        }, {
            Qpart = {
                [6584] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 6584,
            _index = 41,
        }, {
            UseItem = { itemID = 16787, itemSpellID = 19937 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            AnyOf = {
                { IsQuestOnQuest = 6584 },
                { IsQuestCompleted = 6584, IsQuestNotOnQuest = 6585, IsQuestUncompleted = 6585 },
            },
            DontHaveAura = 19937,
            ItemCount = { itemID = 16787, count = 1, operator = ">=" },
            Zone = 1445,
            _index = 42,
        }, {
            Done = { 6584 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6584,
            Zone = 1445,
            _index = 43,
        }, {
            PickUp = { 6585 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsQuestUncompleted = 6585,
            IsQuestsCompleted = { 6582, 6583, 6584 },
            Zone = 1445,
            _index = 44,
        }, {
            Qpart = {
                [6585] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 6585,
            _index = 45,
        }, {
            UseItem = { itemID = 16787, itemSpellID = 19937 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            AnyOf = {
                { IsQuestOnQuest = 6585 },
                { IsQuestCompleted = 6585, IsQuestNotOnQuest = 6601, IsQuestUncompleted = 6601 },
            },
            DontHaveAura = 19937,
            ItemCount = { itemID = 16787, count = 1, operator = ">=" },
            Zone = 1445,
            _index = 46,
        }, {
            Done = { 6585 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6585,
            Zone = 1445,
            _index = 47,
        }, {
            PickUp = { 6601 },
            Coord = {
                x = -3951.8,
                y = -5102.8,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6585 },
            IsQuestUncompleted = 6601,
            Zone = 1445,
            _index = 48,
        }, {
            Done = { 6601 },
            Coord = {
                x = 1805.6,
                y = 392.1,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6601,
            Zone = 1443,
            _index = 49,
        }, {
            PickUp = { 6602 },
            Coord = {
                x = 1805.6,
                y = 392.1,
            },
            InstanceQuest = true,
            Faction = "Horde",
            IsOneOfQuestsCompleted = { 6601 },
            IsQuestUncompleted = 6602,
            Zone = 1443,
            _index = 50,
        }, {
            EnterInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 6602,
            _index = 51,
        }, {
            Qpart = {
                [6602] = { 1 },
            },
            Note = { "FOREVER_RAID_NATIVE_QUEST" },
            NoArrow = true,
            InstanceQuest = true,
            IsQuestOnQuest = 6602,
            _index = 52,
        }, {
            LeaveInstance = {
                dungeonKey = "INSTANCE_229",
            },
            NoArrow = true,
            Dungeon = "INSTANCE_229",
            InstanceQuest = true,
            IsQuestOnQuest = 6602,
            _index = 53,
        }, {
            Done = { 6602 },
            Coord = {
                x = 1805.6,
                y = 392.1,
            },
            InstanceQuest = true,
            IsQuestOnQuest = 6602,
            Zone = 1443,
            _index = 54,
        }, {
            RouteCompleted = true,
            _index = 55,
        } },
}
