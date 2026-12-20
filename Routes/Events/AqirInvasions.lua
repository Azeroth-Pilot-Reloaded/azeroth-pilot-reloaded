local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local coordinates = APR.worldCoordinateConverter

APR.RouteQuestStepList["Event-AqirInvasions-8740"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8740, locationIndex = 1, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 57.06, 40.29), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8743"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8743, locationIndex = 2, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 50.63, 44.04), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8746"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8746, locationIndex = 3, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 40.41, 39.70), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8747"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8747, locationIndex = 4, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8748"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8748, locationIndex = 5, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 49.52, 56.88), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8749"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8749, locationIndex = 6, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 59.52, 68.58), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8750"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8750, locationIndex = 7, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 51.60, 75.96), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8751"] = {
    label = L["Event - Aqir Invasion - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8751, locationIndex = 8, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 48.16, 87.48), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8752"] = {
    label = L["Event - Aqir Monstrosity - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8752, locationIndex = 1, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 45.59, 70.30), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8753"] = {
    label = L["Event - Aqir Monstrosity - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8753, locationIndex = 2, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 39.26, 55.11), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8754"] = {
    label = L["Event - Aqir Monstrosity - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8754, locationIndex = 3, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2395 }, Coord = coordinates:ConvertMapCoordinate(2395, 49.37, 42.85), Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8810"] = {
    label = L["Event - Aqir Monstrosity - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8810, locationIndex = 4, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2395 }, Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8811"] = {
    label = L["Event - Aqir Monstrosity - Eversong Woods"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2395,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8811, locationIndex = 5, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2395 }, Zone = 2395, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8801"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8801, locationIndex = 1, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 29.85, 29.15), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8802"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8802, locationIndex = 2, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 38.03, 32.67), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8803"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8803, locationIndex = 3, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 51.84, 31.51), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8804"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8804, locationIndex = 4, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8805"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8805, locationIndex = 5, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 41.49, 44.65), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8806"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8806, locationIndex = 6, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 51.20, 60.08), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8807"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8807, locationIndex = 7, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 33.60, 65.33), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8808"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8808, locationIndex = 8, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 42.71, 81.76), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8809"] = {
    label = L["Event - Aqir Monstrosity - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8809, locationIndex = 1, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 26.88, 63.95), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8904"] = {
    label = L["Event - Aqir Monstrosity - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8904, locationIndex = 2, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 50.60, 22.27), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8905"] = {
    label = L["Event - Aqir Monstrosity - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8905, locationIndex = 3, reset = "repeatable", scenarioID = 3369 },
    steps = {
        { DoScenario = { mapID = 2437 }, Coord = coordinates:ConvertMapCoordinate(2437, 46.41, 73.48), Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}

APR.RouteQuestStepList["Event-AqirInvasions-8909"] = {
    label = L["Event - Aqir Invasion - Zul'Aman"],
    expansion = APR.EXPANSIONS.Midnight,
    category = APR.CATEGORIES.Events,
    mapID = 2437,
    conditions = { InterfaceVersion = 120000 },
    schedule = { areaPoiID = 8909, locationIndex = 9, reset = "repeatable" },
    steps = {
        { DoScenario = { mapID = 2437 }, Zone = 2437, _index = 1 },
        { RouteCompleted = true, _index = 2 },
    },
}
