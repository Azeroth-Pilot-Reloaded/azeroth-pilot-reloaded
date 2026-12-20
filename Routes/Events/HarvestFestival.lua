local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-HarvestFestival-Quests-A"] = {
    label = L["Event - Alliance - Harvest Festival - Quests"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 27,
    conditions = { Faction = "Alliance" },
    schedule = { holidayID = 321, reset = "occurrence" },
    steps = {
        { PickUp = { 8149 }, Coord = coordinates:ConvertMapCoordinate(27, 59.74, 34.26), RaidIcon = 15011, Zone = 27, _index = 1 },
        { Qpart = { [8149] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(22, 52.11, 83.43), Button = { ["8149-1"] = 19850 }, Zone = 22, _index = 2 },
        { Done = { 8149 }, Coord = coordinates:ConvertMapCoordinate(27, 59.74, 34.26), RaidIcon = 15011, Zone = 27, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}

APR.RouteQuestStepList["Event-HarvestFestival-Quests-H"] = {
    label = L["Event - Horde - Harvest Festival - Quests"],
    expansion = APR.EXPANSIONS.Vanilla,
    category = APR.CATEGORIES.Events,
    mapID = 1,
    conditions = { Faction = "Horde" },
    schedule = { holidayID = 321, reset = "occurrence" },
    steps = {
        { PickUp = { 8150 }, Coord = coordinates:ConvertMapCoordinate(1, 46.25, 15.10), RaidIcon = 15012, Zone = 1, _index = 1 },
        { Qpart = { [8150] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(63, 82.85, 79.04), Button = { ["8150-1"] = 19851 }, Zone = 63, _index = 2 },
        { Done = { 8150 }, Coord = coordinates:ConvertMapCoordinate(1, 46.25, 15.10), RaidIcon = 15012, Zone = 1, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}
