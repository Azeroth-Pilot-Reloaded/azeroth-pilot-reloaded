local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-Nightfall-8174"] = {
    label = L["Event - Nightfall"],
    expansion = APR.EXPANSIONS.TheWarWithin,
    category = APR.CATEGORIES.Events,
    mapID = 2215,
    schedule = { areaPoiID = 8174, reset = "repeatable", scenarioID = 2637 },
    steps = {
        { DoScenario = { mapID = 2215 }, Coord = coordinates:ConvertMapCoordinate(2215, 28.20, 56.23), Zone = 2215, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}
