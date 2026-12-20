local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-CurseSurges-8888"] = {
    label = L["Event - The Broodmother's Nest"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2512,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8888, reset = "repeatable", scenarioID = 3278 },
    steps = {
        { PickUp = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 1 },
        { PickUp = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 2 },
        { DoScenario = { mapID = 2512 }, Coord = coordinates:ConvertMapCoordinate(2512, 46.32, 30.12), Zone = 2512, _index = 3 },
        { Done = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, IsQuestReadyForTurnIn = 97382, Zone = 2512, _index = 4 },
        { Done = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, IsQuestReadyForTurnIn = 96995, Zone = 2512, _index = 5 },
        { RouteCompleted = true, _index = 6 },
    },
}

APR.RouteQuestStepList["Event-CurseSurges-8891"] = {
    label = L["Event - The Malformed Leviathan"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2512,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8891, reset = "repeatable", scenarioID = 3270 },
    steps = {
        { PickUp = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 1 },
        { PickUp = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 2 },
        { DoScenario = { mapID = 2512 }, Coord = coordinates:ConvertMapCoordinate(2512, 47.00, 62.22), Zone = 2512, _index = 3 },
        { Done = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, IsQuestReadyForTurnIn = 97382, Zone = 2512, _index = 4 },
        { Done = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, IsQuestReadyForTurnIn = 96995, Zone = 2512, _index = 5 },
        { RouteCompleted = true, _index = 6 },
    },
}

APR.RouteQuestStepList["Event-CurseSurges-8889"] = {
    label = L["Event - Mlurkkr Massacre"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2512,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8889, reset = "repeatable", scenarioID = 3286 },
    steps = {
        { PickUp = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 1 },
        { PickUp = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 2 },
        { DoScenario = { mapID = 2512 }, Coord = coordinates:ConvertMapCoordinate(2512, 70.18, 33.15), Zone = 2512, _index = 3 },
        { Done = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, IsQuestReadyForTurnIn = 97382, Zone = 2512, _index = 4 },
        { Done = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, IsQuestReadyForTurnIn = 96995, Zone = 2512, _index = 5 },
        { RouteCompleted = true, _index = 6 },
    },
}

APR.RouteQuestStepList["Event-CurseSurges-8890"] = {
    label = L["Event - Siege at the Whispering Marsh"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2512,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8890, reset = "repeatable", scenarioID = 3274 },
    steps = {
        { PickUp = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 1 },
        { PickUp = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 2 },
        { DoScenario = { mapID = 2512 }, Coord = coordinates:ConvertMapCoordinate(2512, 67.64, 77.90), Zone = 2512, _index = 3 },
        { Done = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, IsQuestReadyForTurnIn = 97382, Zone = 2512, _index = 4 },
        { Done = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, IsQuestReadyForTurnIn = 96995, Zone = 2512, _index = 5 },
        { RouteCompleted = true, _index = 6 },
    },
}

APR.RouteQuestStepList["Event-CurseSurges-8887"] = {
    label = L["Event - The Looming Mutagenitor"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2512,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8887, reset = "repeatable", scenarioID = 3288 },
    steps = {
        { PickUp = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 1 },
        { PickUp = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, ReputationLevel = { factionID = 2696, level = 2, type = APR.REPUTATION_TYPE.Renown }, Zone = 2512, _index = 2 },
        { DoScenario = { mapID = 2512 }, Coord = coordinates:ConvertMapCoordinate(2512, 26.26, 67.40), Zone = 2512, _index = 3 },
        { Done = { 97382 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.78, 45.95), RaidIcon = 268228, IsQuestReadyForTurnIn = 97382, Zone = 2512, _index = 4 },
        { Done = { 96995 }, Coord = coordinates:ConvertMapCoordinate(2512, 58.71, 45.83), RaidIcon = 267635, IsQuestReadyForTurnIn = 96995, Zone = 2512, _index = 5 },
        { RouteCompleted = true, _index = 6 },
    },
}
