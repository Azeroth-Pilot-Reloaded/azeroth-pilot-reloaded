local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-Dragonflight-7553"] = {
    label = L["Event - Dreamsurge - Thaldraszus - Weekly"],
    expansion = APR.EXPANSIONS.Dragonflight,
    category = APR.CATEGORIES.Events,
    mapID = 2025,
    schedule = { areaPoiID = 7553, reset = "weekly" },
    steps = {
        { PickUp = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2112, 50.64, 57.48), RaidIcon = 211031, Zone = 2112, _index = 1 },
        { Done = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2025, 51.21, 43.34), RaidIcon = 208649, Zone = 2025, _index = 2 },
        { PickUp = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2025, 51.21, 43.34), RaidIcon = 208649, Zone = 2025, _index = 3 },
        { PickUp = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2025, 51.21, 43.34), RaidIcon = 208649, Zone = 2025, _index = 4 },
        { Qpart = { [77414] = { 1 } }, _index = 5 },
        { Qpart = { [77414] = { 2 } }, _index = 6 },
        { Qpart = { [77414] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2025, 60.78, 23.55), Zone = 2025, _index = 7 },
        { Qpart = { [77251] = { 1 } }, _index = 8 },
        { Qpart = { [77414] = { 4 } }, Coord = coordinates:ConvertMapCoordinate(2025, 51.19, 43.39), RaidIcon = 207962, Zone = 2025, _index = 9 },
        { Done = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2025, 51.21, 43.34), RaidIcon = 208649, Zone = 2025, _index = 10 },
        { Done = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2025, 51.21, 43.34), RaidIcon = 208649, Zone = 2025, _index = 11 },
        { RouteCompleted = true, _index = 12 },
    },
}

APR.RouteQuestStepList["Event-Dragonflight-7603"] = {
    label = L["Event - Dreamsurge - The Waking Shores - Weekly"],
    expansion = APR.EXPANSIONS.Dragonflight,
    category = APR.CATEGORIES.Events,
    mapID = 2022,
    schedule = { areaPoiID = 7603, reset = "weekly" },
    steps = {
        { PickUp = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2112, 50.64, 57.48), RaidIcon = 211031, Zone = 2112, _index = 1 },
        { Done = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2022, 58.39, 67.74), RaidIcon = 208649, Zone = 2022, _index = 2 },
        { PickUp = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2022, 58.39, 67.74), RaidIcon = 208649, Zone = 2022, _index = 3 },
        { PickUp = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2022, 58.39, 67.74), RaidIcon = 208649, Zone = 2022, _index = 4 },
        { Qpart = { [77414] = { 1 } }, Coord = coordinates:ConvertMapCoordinate(2022, 51.11, 42.66), Zone = 2022, _index = 5 },
        { Qpart = { [77414] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(2022, 51.11, 42.66), Zone = 2022, _index = 6 },
        { Qpart = { [77414] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2022, 41.14, 76.74), Zone = 2022, _index = 7 },
        { Qpart = { [77251] = { 1 } }, _index = 8 },
        { Qpart = { [77414] = { 4 } }, Coord = coordinates:ConvertMapCoordinate(2022, 58.43, 67.79), RaidIcon = 207962, Zone = 2022, _index = 9 },
        { Done = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2022, 58.39, 67.74), RaidIcon = 208649, Zone = 2022, _index = 10 },
        { Done = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2022, 58.39, 67.74), RaidIcon = 208649, Zone = 2022, _index = 11 },
        { RouteCompleted = true, _index = 12 },
    },
}

APR.RouteQuestStepList["Event-Dragonflight-7604"] = {
    label = L["Event - Dreamsurge - Ohn'ahran Plains - Weekly"],
    expansion = APR.EXPANSIONS.Dragonflight,
    category = APR.CATEGORIES.Events,
    mapID = 2023,
    schedule = { areaPoiID = 7604, reset = "weekly" },
    steps = {
        { PickUp = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2112, 50.64, 57.48), RaidIcon = 211031, Zone = 2112, _index = 1 },
        { Done = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2023, 64.11, 41.73), RaidIcon = 208649, Zone = 2023, _index = 2 },
        { PickUp = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2023, 64.11, 41.73), RaidIcon = 208649, Zone = 2023, _index = 3 },
        { PickUp = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2023, 64.11, 41.73), RaidIcon = 208649, Zone = 2023, _index = 4 },
        { Qpart = { [77414] = { 1 } }, _index = 5 },
        { Qpart = { [77414] = { 2 } }, _index = 6 },
        { Qpart = { [77414] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2023, 25.18, 60.95), Zone = 2023, _index = 7 },
        { Qpart = { [77251] = { 1 } }, _index = 8 },
        { Qpart = { [77414] = { 4 } }, Coord = coordinates:ConvertMapCoordinate(2023, 64.11, 41.73), RaidIcon = 207962, Zone = 2023, _index = 9 },
        { Done = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2023, 64.11, 41.73), RaidIcon = 208649, Zone = 2023, _index = 10 },
        { Done = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2023, 64.11, 41.73), RaidIcon = 208649, Zone = 2023, _index = 11 },
        { RouteCompleted = true, _index = 12 },
    },
}

APR.RouteQuestStepList["Event-Dragonflight-7605"] = {
    label = L["Event - Dreamsurge - The Azure Span - Weekly"],
    expansion = APR.EXPANSIONS.Dragonflight,
    category = APR.CATEGORIES.Events,
    mapID = 2024,
    schedule = { areaPoiID = 7605, reset = "weekly" },
    steps = {
        { PickUp = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2112, 50.64, 57.48), RaidIcon = 211031, Zone = 2112, _index = 1 },
        { Done = { 77423 }, Coord = coordinates:ConvertMapCoordinate(2024, 45.55, 39.81), RaidIcon = 208649, Zone = 2024, _index = 2 },
        { PickUp = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2024, 45.55, 39.81), RaidIcon = 208649, Zone = 2024, _index = 3 },
        { PickUp = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2024, 45.55, 39.81), RaidIcon = 208649, Zone = 2024, _index = 4 },
        { Qpart = { [77414] = { 1 } }, _index = 5 },
        { Qpart = { [77414] = { 2 } }, _index = 6 },
        { Qpart = { [77414] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2024, 32.68, 39.72), Zone = 2024, _index = 7 },
        { Qpart = { [77251] = { 1 } }, _index = 8 },
        { Qpart = { [77414] = { 4 } }, Coord = coordinates:ConvertMapCoordinate(2024, 45.57, 39.76), RaidIcon = 207962, Zone = 2024, _index = 9 },
        { Done = { 77251 }, Coord = coordinates:ConvertMapCoordinate(2024, 45.55, 39.81), RaidIcon = 208649, Zone = 2024, _index = 10 },
        { Done = { 77414 }, Coord = coordinates:ConvertMapCoordinate(2024, 45.55, 39.81), RaidIcon = 208649, Zone = 2024, _index = 11 },
        { RouteCompleted = true, _index = 12 },
    },
}

APR.RouteQuestStepList["Event-Dragonflight-7634"] = {
    label = L["Event - Superbloom - Weekly"],
    expansion = APR.EXPANSIONS.Dragonflight,
    category = APR.CATEGORIES.Events,
    mapID = 2200,
    schedule = { areaPoiID = 7634, reset = "weekly" },
    steps = {
        { PickUp = { 78319 }, Coord = coordinates:ConvertMapCoordinate(2200, 51.42, 59.61), RaidIcon = 208474, Zone = 2200, _index = 1 },
        { Qpart = { [78319] = { 2 } }, Coord = coordinates:ConvertMapCoordinate(2200, 51.42, 59.61), Zone = 2200, _index = 2 },
        { Qpart = { [78319] = { 3 } }, Coord = coordinates:ConvertMapCoordinate(2200, 51.42, 59.61), Zone = 2200, _index = 3 },
        { Done = { 78319 }, Coord = coordinates:ConvertMapCoordinate(2200, 44.62, 71.96), RaidIcon = 208474, Zone = 2200, _index = 4 },
        { RouteCompleted = true, _index = 5 },
    },
}

APR.RouteQuestStepList["Event-Dragonflight-7657"] = {
    label = L["Event - The Big Dig - Traitor's Rest - Weekly"],
    expansion = APR.EXPANSIONS.Dragonflight,
    category = APR.CATEGORIES.Events,
    mapID = 2024,
    schedule = { areaPoiID = 7657, reset = "weekly" },
    steps = {
        { PickUp = { 79226 }, Coord = coordinates:ConvertMapCoordinate(2024, 26.96, 46.46), RaidIcon = 209134, Zone = 2024, _index = 1 },
        { DoScenario = { mapID = 2024 }, Coord = coordinates:ConvertMapCoordinate(2024, 26.96, 46.46), Zone = 2024, _index = 2 },
        { Done = { 79226 }, Coord = coordinates:ConvertMapCoordinate(2024, 26.96, 46.46), RaidIcon = 209134, Zone = 2024, _index = 3 },
        { Done = { 77766 }, Coord = coordinates:ConvertMapCoordinate(2025, 61.53, 31.29), RaidIcon = 206107, IsQuestOnQuest = 77766, Zone = 2025, _index = 4 },
        { Done = { 77760 }, Coord = coordinates:ConvertMapCoordinate(2025, 61.53, 31.29), RaidIcon = 206107, IsQuestOnQuest = 77760, Zone = 2025, _index = 5 },
        { Done = { 77763 }, Coord = coordinates:ConvertMapCoordinate(2025, 61.53, 31.29), RaidIcon = 206107, IsQuestOnQuest = 77763, Zone = 2025, _index = 6 },
        { RouteCompleted = true, _index = 7 },
    },
}
