local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-SirenIsle-8149"] = {
    label = L["Event - The Drain"],
    expansion = APR.EXPANSIONS.TheWarWithin,
    category = APR.CATEGORIES.Events,
    mapID = 2369,
    schedule = { areaPoiID = 8149, reset = "repeatable" },
    steps = {
        { Waypoint = 85753, WaypointDB = { 85753, 85755 }, NonSkippableWaypoint = true, Coord = coordinates:ConvertMapCoordinate(2369, 61.98, 74.36), Range = 7, Zone = 2369, _index = 1 },
        { Qpart = { [85753] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2369, 57.51, 66.44), RaidIcon = 228201, IsQuestOnQuest = 85753, Zone = 2369, _index = 2 },
        { Qpart = { [85755] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2369, 57.51, 66.44), RaidIcon = 228201, IsQuestOnQuest = 85755, Zone = 2369, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}

APR.RouteQuestStepList["Event-SirenIsle-8152"] = {
    label = L["Event - The Drowned Lair"],
    expansion = APR.EXPANSIONS.TheWarWithin,
    category = APR.CATEGORIES.Events,
    mapID = 2369,
    schedule = { areaPoiID = 8152, reset = "repeatable" },
    steps = {
        { Waypoint = 85762, WaypointDB = { 85762, 85760 }, NonSkippableWaypoint = true, Coord = coordinates:ConvertMapCoordinate(2369, 33.03, 64.87), Range = 7, Zone = 2369, _index = 1 },
        { Qpart = { [85762] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2369, 26.16, 65.52), RaidIcon = 229982, IsQuestOnQuest = 85762, Zone = 2369, _index = 2 },
        { Qpart = { [85760] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2369, 26.16, 65.52), RaidIcon = 229982, IsQuestOnQuest = 85760, Zone = 2369, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}

APR.RouteQuestStepList["Event-SirenIsle-8150"] = {
    label = L["Event - Shuddering Hollow"],
    expansion = APR.EXPANSIONS.TheWarWithin,
    category = APR.CATEGORIES.Events,
    mapID = 2369,
    schedule = { areaPoiID = 8150, reset = "repeatable" },
    steps = {
        { Waypoint = 85764, WaypointDB = { 85764, 85765 }, NonSkippableWaypoint = true, Coord = coordinates:ConvertMapCoordinate(2369, 44.37, 56.70), Range = 7, Zone = 2369, _index = 1 },
        { Qpart = { [85764] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2369, 36.74, 55.14), RaidIcon = 229992, IsQuestOnQuest = 85764, Zone = 2369, _index = 2 },
        { Qpart = { [85765] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2369, 36.74, 55.14), RaidIcon = 229992, IsQuestOnQuest = 85765, Zone = 2369, _index = 3 },
        { RouteCompleted = true, _index = 4 },
    },
}
