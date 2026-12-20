local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-RitualSites-8615"] = {
    label = L["Event - Ritual Site - Daggerspine Point - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8615, reset = "repeatable", scenarioID = 3267 },
    steps = {
        { EnterScenario = { mapID = 2594 }, Coord = coordinates:ConvertMapCoordinate(2395, 37.56, 65.26), Zone = 2395, _index = 1 },
        { DoScenario = { mapID = 2594 }, Coord = coordinates:ConvertMapCoordinate(2594, 40.10, 51.57), Zone = 2594, _index = 2 },
        { Done = { 95071 }, Coord = coordinates:ConvertMapCoordinate(2393, 48.83, 64.57), IsQuestReadyForTurnIn = 95071, Zone = 2393, _index = 3 },
        { Done = { 95550 }, Coord = coordinates:ConvertMapCoordinate(2393, 48.08, 49.65), IsQuestReadyForTurnIn = 95550, Zone = 2393, _index = 4 },
        { Done = { 95551 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 50.55), IsQuestReadyForTurnIn = 95551, Zone = 2393, _index = 5 },
        { Done = { 95548 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95548, Zone = 2393, _index = 6 },
        { Done = { 95549 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95549, Zone = 2393, _index = 7 },
        { Done = { 95552 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95552, Zone = 2393, _index = 8 },
        { Done = { 95554 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95554, Zone = 2393, _index = 9 },
        { RouteCompleted = true, _index = 10 },
    },
}

APR.RouteQuestStepList["Event-RitualSites-8614"] = {
    label = L["Event - Ritual Site - Broken Throne - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8614, reset = "repeatable", scenarioID = 3236 },
    steps = {
        { EnterScenario = { mapID = 2585 }, Coord = coordinates:ConvertMapCoordinate(2437, 29.58, 77.94), Zone = 2437, _index = 1 },
        { DoScenario = { mapID = 2585 }, Coord = coordinates:ConvertMapCoordinate(2585, 35.44, 58.93), Zone = 2585, _index = 2 },
        { Done = { 95069 }, Coord = coordinates:ConvertMapCoordinate(2393, 27.44, 76.64), IsQuestReadyForTurnIn = 95069, Zone = 2393, _index = 3 },
        { Done = { 95551 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 50.55), IsQuestReadyForTurnIn = 95551, Zone = 2393, _index = 4 },
        { Done = { 95548 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95548, Zone = 2393, _index = 5 },
        { Done = { 95549 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95549, Zone = 2393, _index = 6 },
        { Done = { 95552 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95552, Zone = 2393, _index = 7 },
        { Done = { 95554 }, Coord = coordinates:ConvertMapCoordinate(2393, 47.68, 49.62), IsQuestReadyForTurnIn = 95554, Zone = 2393, _index = 8 },
        { RouteCompleted = true, _index = 9 },
    },
}
