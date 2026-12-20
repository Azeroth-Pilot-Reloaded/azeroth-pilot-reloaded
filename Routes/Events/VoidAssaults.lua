local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-VoidAssaults-8718"] = {
    label = L["Event - Void Incursion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8718, reset = "repeatable", scenarioID = 3173 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 50.53, 34.43), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8719"] = {
    label = L["Event - Void Rift - Tranquil Repose - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8719, reset = "repeatable", scenarioID = 3153 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 50.99, 50.48), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8720"] = {
    label = L["Event - Umbral Assault - Farstrider Enclave - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8720, reset = "repeatable", scenarioID = 3332 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 59.69, 70.80), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8721"] = {
    label = L["Event - Void Rift - South Eversong Woods - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8721, reset = "repeatable", scenarioID = 3249 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 51.33, 80.67), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8722"] = {
    label = L["Event - Cryptic Operations - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8722, reset = "repeatable", scenarioID = 3295 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 54.89, 87.39), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8723"] = {
    label = L["Event - Void Ritual - Croaker - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8723, reset = "repeatable", scenarioID = 3195 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 56.01, 77.22), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8724"] = {
    label = L["Event - Swarming Skies - Windrunner Spire - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8724, reset = "repeatable", scenarioID = 3322 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 35.24, 78.93), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8726"] = {
    label = L["Event - Twilight Purge Twilight Scourge - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8726, reset = "repeatable", scenarioID = 3269 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 43.74, 86.54), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8727"] = {
    label = L["Event - A Reinforced Ritual - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8727, reset = "repeatable", scenarioID = 3180 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 45.32, 72.17), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8729"] = {
    label = L["Event - Void Rift - Sunset Strand - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8729, reset = "repeatable", scenarioID = 3308 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 36.48, 52.11), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8730"] = {
    label = L["Event - Arcane Construct Warfare - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8730, reset = "repeatable", scenarioID = 3253 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 36.35, 64.40), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8731"] = {
    label = L["Event - A Sea Voidage - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8731, reset = "repeatable", scenarioID = 3170 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 34.52, 44.12), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8733"] = {
    label = L["Event - Pylon Strike - Sunstrider Isle - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8733, reset = "repeatable", scenarioID = 3333 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 41.60, 18.82), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8766"] = {
    label = L["Event - Void Ritual - Springclaw - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8766, reset = "repeatable", scenarioID = 3388 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 53.20, 39.46), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8701"] = {
    label = L["Event - Power Vacuum - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8701, reset = "repeatable", scenarioID = 3291 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 28.14, 37.26), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8702"] = {
    label = L["Event - Void Rift - Bitter Bark - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8702, reset = "repeatable", scenarioID = 3238 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 29.44, 42.11), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8704"] = {
    label = L["Event - Wayward Waygate - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8704, reset = "repeatable", scenarioID = 3316 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 40.39, 40.19), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8706"] = {
    label = L["Event - Defiled Relics of the Sedge - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8706, reset = "repeatable", scenarioID = 3234 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 24.65, 61.94), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8707"] = {
    label = L["Event - Battery Rush - Downstream - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8707, reset = "repeatable", scenarioID = 3294 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 30.32, 66.35), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8708"] = {
    label = L["Event - Void Ritual - Grizzly - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8708, reset = "repeatable", scenarioID = 3251 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 31.65, 71.35), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8709"] = {
    label = L["Event - While We're Down - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8709, reset = "repeatable", scenarioID = 3233 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 45.00, 68.52), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8711"] = {
    label = L["Event - Rage Machines - Spiritpaw - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8711, reset = "repeatable", scenarioID = 3321 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 38.10, 81.08), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8712"] = {
    label = L["Event - Swarming Skies - Akil'zon - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8712, reset = "repeatable", scenarioID = 3261 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 52.18, 80.48), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8714"] = {
    label = L["Event - Swarming Skies - Jan'alai - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8714, reset = "repeatable", scenarioID = 3240 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 54.22, 19.60), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8715"] = {
    label = L["Event - Battery Rush - Maisara Deeps - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8715, reset = "repeatable", scenarioID = 3316 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 47.24, 41.83), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-VoidAssaults-8717"] = {
    label = L["Event - Void Incursion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8717, reset = "repeatable", scenarioID = 3174 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 35.87, 70.36), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}
