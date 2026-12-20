local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-WinterVeil-Quests-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - Quests"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 87,
    conditions = { Faction = "Alliance" },
    schedule = { holidayID = 141, reset = "occurrence" },
    steps = {
        { PickUp = { 7022 }, Coord = coordinates:ConvertMapCoordinate(87, 33.56, 67.90), RaidIcon = 13433, Zone = 87, _index = 1 },
        { PickUp = { 7043 }, Coord = coordinates:ConvertMapCoordinate(87, 33.56, 67.90), RaidIcon = 13433, IsQuestUncompleted = 7045, Zone = 87, _index = 2 },
        { Done = { 7022 }, Coord = coordinates:ConvertMapCoordinate(87, 33.16, 65.43), RaidIcon = 13444, Zone = 87, _index = 3 },
        { PickUp = { 7025 }, Coord = coordinates:ConvertMapCoordinate(87, 33.16, 65.43), RaidIcon = 13444, Zone = 87, _index = 4 },
        { PickUp = { 7062 }, Coord = coordinates:ConvertMapCoordinate(87, 30.26, 59.41), RaidIcon = 1365, Zone = 87, _index = 5 },
        { Done = { 7062 }, Coord = coordinates:ConvertMapCoordinate(87, 77.54, 11.82), RaidIcon = 2916, Zone = 87, _index = 6 },
        { PickUp = { 7063 }, Coord = coordinates:ConvertMapCoordinate(87, 77.54, 11.82), RaidIcon = 2916, Zone = 87, _index = 7 },
        { Done = { 7063 }, Coord = coordinates:ConvertMapCoordinate(87, 39.17, 56.09), RaidIcon = 42928, Zone = 87, _index = 8 },
        { Qpart = { [7025] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(87, 33.50, 65.58), Zone = 87, _index = 9 },
        { Done = { 7025 }, Coord = coordinates:ConvertMapCoordinate(87, 33.16, 65.43), RaidIcon = 13444, Zone = 87, _index = 10 },
        { Qpart = { [7043] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.42), IsQuestUncompleted = 7045, Zone = 25, _index = 11 },
        { Qpart = { [7043] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.67), IsQuestUncompleted = 7045, Zone = 25, _index = 12 },
        { Done = { 7043 }, Coord = coordinates:ConvertMapCoordinate(87, 33.56, 67.90), RaidIcon = 13433, IsQuestUncompleted = 7045, Zone = 87, _index = 13 },
        { PickUp = { 7045 }, Coord = coordinates:ConvertMapCoordinate(87, 33.56, 67.90), RaidIcon = 13433, Zone = 87, _index = 14 },
        { Done = { 7045 }, Coord = coordinates:ConvertMapCoordinate(87, 33.16, 65.43), RaidIcon = 13444, Zone = 87, _index = 15 },
        { RouteCompleted = true, _index = 16 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Neighborhood-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - Founder's Point"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2352,
    conditions = { Faction = "Alliance", InterfaceVersion = 110207 },
    schedule = { holidayID = 141, reset = "occurrence", titleMapID = 2352 },
    steps = {
        { PickUp = { 93998 }, Coord = coordinates:ConvertMapCoordinate(2352, 54.14, 33.65), RaidIcon = 254725, Zone = 2352, _index = 1 },
        { Qpart = { [93998] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2352, 54.07, 33.81), Zone = 2352, _index = 2 },
        { Qpart = { [93998] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(2352, 54.23, 33.14), Zone = 2352, _index = 3 },
        { Qpart = { [93998] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2352, 54.22, 33.58), Zone = 2352, _index = 4 },
        { Done = { 93998 }, Coord = coordinates:ConvertMapCoordinate(2352, 54.14, 33.65), RaidIcon = 254725, Zone = 2352, _index = 5 },
        { PickUp = { 100134 }, Coord = coordinates:ConvertMapCoordinate(2352, 54.14, 33.65), RaidIcon = 254725, Zone = 2352, _index = 6 },
        { Qpart = { [100134] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2352, 41.14, 42.50), GossipOptionIDs = { 136679 }, RaidIcon = 253772, Zone = 2352, _index = 7 },
        { Done = { 100134 }, Coord = coordinates:ConvertMapCoordinate(2352, 41.14, 42.50), RaidIcon = 253772, Zone = 2352, _index = 8 },
        { PickUp = { 93452 }, Coord = coordinates:ConvertMapCoordinate(2352, 41.33, 43.18), Zone = 2352, _index = 9 },
        { Done = { 93452 }, Coord = coordinates:ConvertMapCoordinate(2352, 41.14, 42.50), RaidIcon = 253772, Zone = 2352, _index = 10 },
        { RouteCompleted = true, _index = 11 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Daily-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - Daily"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 87,
    conditions = { Faction = "Alliance", MinLevel = 30 },
    schedule = { holidayID = 141, reset = "daily" },
    steps = {
        { PickUp = { 7043 }, Coord = coordinates:ConvertMapCoordinate(87, 33.56, 67.90), RaidIcon = 13433, Zone = 87, _index = 1 },
        { Qpart = { [7043] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.42), Zone = 25, _index = 2 },
        { Qpart = { [7043] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.67), Zone = 25, _index = 3 },
        { Done = { 7043 }, Coord = coordinates:ConvertMapCoordinate(87, 33.56, 67.90), RaidIcon = 13433, Zone = 87, _index = 4 },
        { RouteCompleted = true, _index = 5 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Garrison-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - Lunarfall - Daily"],
    expansion = APR.EXPANSIONS.WarlordsOfDraenor,
    category = APR.CATEGORIES.Events,
    mapID = 582,
    conditions = { Faction = "Alliance", MinLevel = 40 },
    schedule = { holidayID = 141, reset = "daily", titleMapID = 582 },
    steps = {
        { PickUp = { 39648 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96451, Zone = 582, _index = 1 },
        { PickUp = { 39649 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96451, Zone = 582, _index = 2 },
        { PickUp = { 39668 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96451, Zone = 582, _index = 3 },
        { PickUp = { 39651 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96451, Zone = 582, _index = 4 },
        { Qpart = { [39651] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 45.67, 28.19), RaidIcon = 96448, Zone = 525, _index = 5 },
        { Qpart = { [39668] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 45.49, 28.47), Button = { ["39668-1"] = 128675 }, Zone = 525, _index = 6 },
        { Qpart = { [39648] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 46.38, 27.29), Zone = 525, _index = 7 },
        { Qpart = { [39649] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 46.38, 27.29), RaidIcon = 96449, Zone = 525, _index = 8 },
        { Done = { 39648 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96362, Zone = 582, _index = 9 },
        { Done = { 39649 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96362, Zone = 582, _index = 10 },
        { Done = { 39668 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96362, Zone = 582, _index = 11 },
        { Done = { 39651 }, Coord = coordinates:ConvertMapCoordinate(582, 43.99, 51.41), RaidIcon = 96362, Zone = 582, _index = 12 },
        { RouteCompleted = true, _index = 13 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Quests-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - Quests"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 85,
    conditions = { Faction = "Horde" },
    schedule = { holidayID = 141, reset = "occurrence" },
    steps = {
        { PickUp = { 6961 }, Coord = coordinates:ConvertMapCoordinate(85, 52.53, 77.05), RaidIcon = 13418, Zone = 85, _index = 1 },
        { PickUp = { 6983 }, Coord = coordinates:ConvertMapCoordinate(85, 52.53, 77.05), RaidIcon = 13418, IsQuestUncompleted = 6984, Zone = 85, _index = 2 },
        { Done = { 6961 }, Coord = coordinates:ConvertMapCoordinate(85, 49.88, 78.45), RaidIcon = 13445, Zone = 85, _index = 3 },
        { PickUp = { 6962 }, Coord = coordinates:ConvertMapCoordinate(85, 49.88, 78.45), RaidIcon = 13445, Zone = 85, _index = 4 },
        { PickUp = { 6964 }, Coord = coordinates:ConvertMapCoordinate(85, 51.05, 71.02), RaidIcon = 9550, Zone = 85, _index = 5 },
        { Done = { 6964 }, Coord = coordinates:ConvertMapCoordinate(85, 39.55, 47.34), RaidIcon = 13417, Zone = 85, _index = 6 },
        { PickUp = { 7061 }, Coord = coordinates:ConvertMapCoordinate(85, 39.55, 47.34), RaidIcon = 13417, Zone = 85, _index = 7 },
        { Qpart = { [6962] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(85, 53.48, 75.58), Zone = 85, _index = 8 },
        { Done = { 6962 }, Coord = coordinates:ConvertMapCoordinate(85, 49.88, 78.45), RaidIcon = 13445, Zone = 85, _index = 9 },
        { Done = { 7061 }, Coord = coordinates:ConvertMapCoordinate(88, 60.26, 51.68), RaidIcon = 36648, Zone = 88, _index = 10 },
        { Qpart = { [6983] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.42), IsQuestUncompleted = 6984, Zone = 25, _index = 11 },
        { Qpart = { [6983] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.67), IsQuestUncompleted = 6984, Zone = 25, _index = 12 },
        { Done = { 6983 }, Coord = coordinates:ConvertMapCoordinate(85, 52.53, 77.05), RaidIcon = 13418, IsQuestUncompleted = 6984, Zone = 85, _index = 13 },
        { PickUp = { 6984 }, Coord = coordinates:ConvertMapCoordinate(85, 52.53, 77.05), RaidIcon = 13418, Zone = 85, _index = 14 },
        { Done = { 6984 }, Coord = coordinates:ConvertMapCoordinate(85, 49.88, 78.45), RaidIcon = 13445, Zone = 85, _index = 15 },
        { RouteCompleted = true, _index = 16 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Neighborhood-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - Razorwind Shores"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2351,
    conditions = { Faction = "Horde", InterfaceVersion = 110207 },
    schedule = { holidayID = 141, reset = "occurrence", titleMapID = 2351 },
    steps = {
        { PickUp = { 93998 }, Coord = coordinates:ConvertMapCoordinate(2351, 51.86, 53.99), RaidIcon = 254725, Zone = 2351, _index = 1 },
        { Qpart = { [93998] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2351, 51.83, 54.06), Zone = 2351, _index = 2 },
        { Qpart = { [93998] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(2351, 51.74, 54.18), Zone = 2351, _index = 3 },
        { Qpart = { [93998] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2351, 51.69, 54.35), Zone = 2351, _index = 4 },
        { Done = { 93998 }, Coord = coordinates:ConvertMapCoordinate(2351, 51.86, 53.99), RaidIcon = 254725, Zone = 2351, _index = 5 },
        { PickUp = { 100134 }, Coord = coordinates:ConvertMapCoordinate(2351, 51.86, 53.99), RaidIcon = 254725, Zone = 2351, _index = 6 },
        { Qpart = { [100134] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2351, 51.86, 53.99), GossipOptionIDs = { 136679 }, RaidIcon = 253772, Zone = 2351, _index = 7 },
        { Done = { 100134 }, Coord = coordinates:ConvertMapCoordinate(2351, 58.10, 63.41), RaidIcon = 253772, Zone = 2351, _index = 8 },
        { PickUp = { 93452 }, Coord = coordinates:ConvertMapCoordinate(2351, 58.04, 63.62), Zone = 2351, _index = 9 },
        { Done = { 93452 }, Coord = coordinates:ConvertMapCoordinate(2351, 58.10, 63.41), RaidIcon = 253772, Zone = 2351, _index = 10 },
        { RouteCompleted = true, _index = 11 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Daily-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - Daily"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 85,
    conditions = { Faction = "Horde", MinLevel = 30 },
    schedule = { holidayID = 141, reset = "daily" },
    steps = {
        { PickUp = { 6983 }, Coord = coordinates:ConvertMapCoordinate(85, 52.53, 77.05), RaidIcon = 13418, Zone = 85, _index = 1 },
        { Qpart = { [6983] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.42), Zone = 25, _index = 2 },
        { Qpart = { [6983] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(25, 43.57, 38.67), Zone = 25, _index = 3 },
        { Done = { 6983 }, Coord = coordinates:ConvertMapCoordinate(85, 52.53, 77.05), RaidIcon = 13418, Zone = 85, _index = 4 },
        { RouteCompleted = true, _index = 5 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Garrison-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - Frostwall - Daily"],
    expansion = APR.EXPANSIONS.WarlordsOfDraenor,
    category = APR.CATEGORIES.Events,
    mapID = 590,
    conditions = { Faction = "Horde", MinLevel = 40 },
    schedule = { holidayID = 141, reset = "daily", titleMapID = 590 },
    steps = {
        { PickUp = { 39648 }, Coord = coordinates:ConvertMapCoordinate(590, 47.20, 37.74), RaidIcon = 96735, Zone = 590, _index = 1 },
        { PickUp = { 39649 }, Coord = coordinates:ConvertMapCoordinate(590, 47.20, 37.74), RaidIcon = 96735, Zone = 590, _index = 2 },
        { PickUp = { 39668 }, Coord = coordinates:ConvertMapCoordinate(590, 47.20, 37.74), RaidIcon = 96735, Zone = 590, _index = 3 },
        { PickUp = { 39651 }, Coord = coordinates:ConvertMapCoordinate(590, 47.20, 37.74), RaidIcon = 96735, Zone = 590, _index = 4 },
        { Qpart = { [39651] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 45.67, 28.19), RaidIcon = 96448, Zone = 525, _index = 5 },
        { Qpart = { [39668] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 45.49, 28.47), Button = { ["39668-1"] = 128675 }, Zone = 525, _index = 6 },
        { Qpart = { [39648] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 46.38, 27.29), Zone = 525, _index = 7 },
        { Qpart = { [39649] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(525, 46.38, 27.29), RaidIcon = 96449, Zone = 525, _index = 8 },
        { Done = { 39648 }, Coord = coordinates:ConvertMapCoordinate(590, 47.34, 38.48), RaidIcon = 96362, Zone = 590, _index = 9 },
        { Done = { 39649 }, Coord = coordinates:ConvertMapCoordinate(590, 47.34, 38.48), RaidIcon = 96362, Zone = 590, _index = 10 },
        { Done = { 39668 }, Coord = coordinates:ConvertMapCoordinate(590, 47.34, 38.48), RaidIcon = 96362, Zone = 590, _index = 11 },
        { Done = { 39651 }, Coord = coordinates:ConvertMapCoordinate(590, 47.34, 38.48), RaidIcon = 96362, Zone = 590, _index = 12 },
        { RouteCompleted = true, _index = 13 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement4436-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - BB King"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 85,
    conditions = { Faction = "Alliance" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 4436 },
    steps = {
        { Achievement = { achievementID = 4436, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(85, 49.21, 72.26), Button = { ["4436"] = 46725 }, RaidIcon = 3144, Zone = 85, _index = 1 },
        { Achievement = { achievementID = 4436, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(90, 58.04, 91.77), Button = { ["4436"] = 46725 }, RaidIcon = 10181, Zone = 90, _index = 2 },
        { Achievement = { achievementID = 4436, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(110, 53.80, 20.24), Button = { ["4436"] = 46725 }, RaidIcon = 16802, Zone = 110, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement4437-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - BB King"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 87,
    conditions = { Faction = "Horde" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 4437 },
    steps = {
        { Achievement = { achievementID = 4437, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(87, 39.18, 56.09), Button = { ["4437"] = 46725 }, RaidIcon = 42928, Zone = 87, _index = 1 },
        { Achievement = { achievementID = 4437, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(89, 43.01, 78.10), Button = { ["4437"] = 46725 }, RaidIcon = 7999, Zone = 89, _index = 2 },
        { Achievement = { achievementID = 4437, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(103, 32.86, 54.48), Button = { ["4437"] = 46725 }, RaidIcon = 17468, Zone = 103, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement1686-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - Holiday Bromance"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 84,
    conditions = { Faction = "Alliance" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 1686 },
    steps = {
        { Achievement = { achievementID = 1686, criteriaIndex = 4 }, Coord = coordinates:ConvertMapCoordinate(84, 55.04, 54.17), Button = { ["1686"] = 21519 }, Zone = 84, _index = 1 },
        { Achievement = { achievementID = 1686, criteriaIndex = 8 }, Coord = coordinates:ConvertMapCoordinate(84, 51.60, 46.42), Button = { ["1686"] = 21519 }, Zone = 84, _index = 2 },
        { Achievement = { achievementID = 1686, criteriaIndex = 7 }, Coord = coordinates:ConvertMapCoordinate(84, 52.41, 45.80), Button = { ["1686"] = 21519 }, Zone = 84, _index = 3 },
        { Achievement = { achievementID = 1686, criteriaIndex = 6 }, Coord = coordinates:ConvertMapCoordinate(84, 52.59, 43.92), Button = { ["1686"] = 21519 }, Zone = 84, _index = 4 },
        { Achievement = { achievementID = 1686, criteriaIndex = 5 }, Coord = coordinates:ConvertMapCoordinate(84, 49.51, 45.21), Button = { ["1686"] = 21519 }, Zone = 84, _index = 5 },
        { Achievement = { achievementID = 1686, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(37, 41.08, 65.96), Button = { ["1686"] = 21519 }, Zone = 37, _index = 6 },
        { Achievement = { achievementID = 1686, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(50, 47.24, 11.10), Button = { ["1686"] = 21519 }, Zone = 50, _index = 7 },
        { Achievement = { achievementID = 1686, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(70, 67.40, 47.41), Button = { ["1686"] = 21519 }, Zone = 70, _index = 8 },
        { RouteCompleted = true, _index = 9 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement1685-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - Holiday Bromance"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 90,
    conditions = { Faction = "Horde" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 1685 },
    steps = {
        { Achievement = { achievementID = 1685, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(90, 50.87, 21.70), Button = { ["1685"] = 21519 }, Zone = 90, _index = 1 },
        { Achievement = { achievementID = 1685, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(114, 40.25, 55.05), Button = { ["1685"] = 21519 }, Zone = 114, _index = 2 },
        { Achievement = { achievementID = 1685, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(118, 61.98, 45.38), Button = { ["1685"] = 21519 }, Zone = 118, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement5853-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - A-Caroling We Will Go"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 85,
    conditions = { Faction = "Alliance" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 5853 },
    steps = {
        { Achievement = { achievementID = 5853, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(85, 48.07, 87.44), Button = { ["5853"] = 188680 }, Zone = 85, _index = 1 },
        { Achievement = { achievementID = 5853, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(88, 53.36, 69.54), Button = { ["5853"] = 188680 }, Zone = 88, _index = 2 },
        { Achievement = { achievementID = 5853, criteriaIndex = 4 }, Coord = coordinates:ConvertMapCoordinate(90, 66.01, 32.21), Button = { ["5853"] = 188680 }, Zone = 90, _index = 3 },
        { Achievement = { achievementID = 5853, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(110, 70.57, 88.04), Button = { ["5853"] = 188680 }, Zone = 110, _index = 4 },
        { RouteCompleted = true, _index = 5 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement5854-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - A-Caroling We Will Go"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 89,
    conditions = { Faction = "Horde" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 5854 },
    steps = {
        { Achievement = { achievementID = 5854, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(89, 40.32, 50.45), Button = { ["5854"] = 188680 }, Zone = 89, _index = 1 },
        { Achievement = { achievementID = 5854, criteriaIndex = 4 }, Coord = coordinates:ConvertMapCoordinate(84, 67.86, 80.22), Button = { ["5854"] = 188680 }, Zone = 84, _index = 2 },
        { Achievement = { achievementID = 5854, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(103, 71.49, 51.73), Button = { ["5854"] = 188680 }, Zone = 103, _index = 3 },
        { Achievement = { achievementID = 5854, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(87, 18.03, 82.21), Button = { ["5854"] = 188680 }, Zone = 87, _index = 4 },
        { RouteCompleted = true, _index = 5 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement1687-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - Let It Snow"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 87,
    conditions = { Faction = "Alliance" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 1687 },
    steps = {
        { Achievement = { achievementID = 1687, criteriaIndex = 9 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.50), Button = { ["1687"] = 34191 }, Zone = 87, _index = 1 },
        { Achievement = { achievementID = 1687, criteriaIndex = 10 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 2 },
        { Achievement = { achievementID = 1687, criteriaIndex = 8 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 3 },
        { Achievement = { achievementID = 1687, criteriaIndex = 7 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 4 },
        { Achievement = { achievementID = 1687, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 5 },
        { Achievement = { achievementID = 1687, criteriaIndex = 4 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 6 },
        { Achievement = { achievementID = 1687, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 7 },
        { Achievement = { achievementID = 1687, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 8 },
        { Achievement = { achievementID = 1687, criteriaIndex = 6 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 9 },
        { Achievement = { achievementID = 1687, criteriaIndex = 5 }, Coord = coordinates:ConvertMapCoordinate(87, 31.01, 67.51), Button = { ["1687"] = 34191 }, Zone = 87, _index = 10 },
        { RouteCompleted = true, _index = 11 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement1687-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - Let It Snow"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 85,
    conditions = { Faction = "Horde" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 1687 },
    steps = {
        { Achievement = { achievementID = 1687, criteriaIndex = 9 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 1 },
        { Achievement = { achievementID = 1687, criteriaIndex = 10 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 2 },
        { Achievement = { achievementID = 1687, criteriaIndex = 8 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 3 },
        { Achievement = { achievementID = 1687, criteriaIndex = 7 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 4 },
        { Achievement = { achievementID = 1687, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 5 },
        { Achievement = { achievementID = 1687, criteriaIndex = 4 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 6 },
        { Achievement = { achievementID = 1687, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 7 },
        { Achievement = { achievementID = 1687, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 8 },
        { Achievement = { achievementID = 1687, criteriaIndex = 6 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 9 },
        { Achievement = { achievementID = 1687, criteriaIndex = 5 }, Coord = coordinates:ConvertMapCoordinate(85, 51.49, 78.87), Button = { ["1687"] = 34191 }, Zone = 85, _index = 10 },
        { RouteCompleted = true, _index = 11 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement1688-A"] = {
    label = L["Event - Alliance - Feast of Winter Veil - The Winter Veil Gourmet"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 87,
    conditions = { Faction = "Alliance" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 1688 },
    steps = {
        { Achievement = { achievementID = 1688, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(87, 33.45, 65.53), Zone = 87, _index = 1 },
        { Achievement = { achievementID = 1688, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(87, 33.45, 65.53), Zone = 87, _index = 2 },
        { Achievement = { achievementID = 1688, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(87, 33.45, 65.53), Zone = 87, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}

APR.RouteQuestStepList["Event-WinterVeil-Achievement1688-H"] = {
    label = L["Event - Horde - Feast of Winter Veil - The Winter Veil Gourmet"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 85,
    conditions = { Faction = "Horde" },
    schedule = { holidayID = 141, reset = "once", titleAchievementID = 1688 },
    steps = {
        { Achievement = { achievementID = 1688, criteriaIndex = 1 }, Coord = coordinates:ConvertMapCoordinate(85, 53.50, 75.54), Zone = 85, _index = 1 },
        { Achievement = { achievementID = 1688, criteriaIndex = 2 }, Coord = coordinates:ConvertMapCoordinate(85, 53.50, 75.54), Zone = 85, _index = 2 },
        { Achievement = { achievementID = 1688, criteriaIndex = 3 }, Coord = coordinates:ConvertMapCoordinate(85, 53.50, 75.54), Zone = 85, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}
