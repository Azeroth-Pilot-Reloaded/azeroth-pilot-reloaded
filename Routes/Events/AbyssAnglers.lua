local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-AbyssAnglers-8584"] = {
    label = L["Event - Abyss Anglers"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8584, reset = "once" },
    steps = {
        { PickUp = { 96388 }, Coord = coordinates:ConvertMapCoordinate(2437, 68.24, 20.22), RaidIcon = 240195, Zone = 2437, _index = 1 },
        { Qpart = { [96388] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2437, 68.24, 20.22), GossipOptionIDs = { 139814 }, RaidIcon = 240195, Zone = 2437, _index = 2 },
        { Qpart = { [96388] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2437, 70.89, 20.61), Zone = 2437, _index = 3 },
        { Qpart = { [96388] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(2437, 70.89, 20.61), Zone = 2437, _index = 4 },
        { Qpart = { [96388] = { 4 } }, Coord = coordinates:ConvertMapCoordinate(2437, 74.10, 16.45), Zone = 2437, _index = 5 },
        { Done = { 96388 }, Coord = coordinates:ConvertMapCoordinate(2437, 68.24, 20.21), RaidIcon = 240195, Zone = 2437, _index = 6 },
        { RouteCompleted = true, _index = 7 },
    },
}
