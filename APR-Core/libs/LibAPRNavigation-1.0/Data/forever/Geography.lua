-- Declarative travel data. Names are resolved through the game client.
LibStub("LibAPRNavigation-1.0"):RegisterData("forever", "geography", {
    config = {
        -- Classic exposes world instance 369 in the tram, but no native UI map.
        -- Retain the legacy guide identity; coordinates remain world yards.
        UnmappedAreas = { [499] = { instanceID = 369, areaID = 2257 } },
        -- Vanilla PvP halls have world positions but no native/legacy UI map.
        UnmappedInstances = { [449] = true, [450] = true },
        -- Both platforms share the tram's world/UI map. Name the city served
        -- by each arrival platform, including nearby quest givers.
        TransportDestinations = {
            tram = {
                { instanceID = 369, x = 69.22769927979, y = 10.39319992065, radius = 150, mapID = 1455 },
                { instanceID = 369, x = 45.09560012817, y = 2490.5200195312, radius = 150, mapID = 1453 },
            },
        },
        ContinentMapOverrides = {},
        IsolatedAreas = {
            -- The city and the upper island share a walking surface. The
            -- harbor is a separate access region entered through the city portal.
            [1438] = "forever:teldrassil",
            [1457] = "forever:teldrassil",
            [1441] = "forever:thousand-needles",
            [1452] = "forever:winterspring",
            [1456] = "forever:thunder-bluff",
            [1458] = "forever:undercity",
            [2482] = "forever:hyjal",
            [2521] = "forever:zephras",
            [2548] = "forever:powderfuse",
            [2652] = "forever:shendralas",
        },
        IsolatedContinents = {},
        MapTypeOverrides = {},
        -- Route through the city gates and mountain passes declared in Passages.
        JourneyWalkingZones = {
            [1418] = true, [1426] = true, [1427] = true, [1428] = true, [1429] = true,
            [1432] = true, [1437] = true, [1453] = true, [1455] = true,
        },
        -- Elwynn Forest shares continuous walkable terrain with Duskwood and Westfall.
        JourneyOpenBorders = {
            [1429] = { [1431] = true, [1436] = true },
            [1431] = { [1429] = true },
            [1436] = { [1429] = true },
        },
        -- The live client can expose the overlapping map artwork while
        -- UnitPosition supplies only XY. Use the native area names then.
        ObservedAreaMaps = {
            [1412] = { [1638] = 1456 },
            [1420] = { [1497] = 1458 },
            [1456] = { [215] = 1412 },
            [1458] = { [153] = 1420 },
        },
        -- The tunnel junction and the terrain above it share world XY.
        ObservedAreaFloors = {
            [1448] = {
                {
                    areaID = 1769, instanceID = 1, indoors = true, z = 586.4,
                    minX = 6964, maxX = 6970, minY = -2261, maxY = -2255,
                },
            },
            -- Use the occupied city's name and the bank footprint to exclude
            -- the surface ruins and the slime channel beside the bank.
            [1458] = {
                {
                    areaID = 1497, instanceID = 0, useZone = true, indoors = false, z = -48.113,
                    minX = 1608.6, maxX = 1610, minY = 419.5, maxY = 420,
                },
            },
        },
        -- The city lies inside the mountain. Its real area distinguishes the
        -- interior from the outdoor terrain covered by the same map artwork.
        IndoorMapAreas = { [1455] = 1537 },
        actionLoadingSeconds = 5,
        defaultItemCastSeconds = 10,
        defaultSpellCastSeconds = 10,
        threshold = 2000,
        LocalRegions = {
            [499] = {
                {
                    key = "tram-ironforge",
                    bounds = { instanceID = 369, minX = -100, maxX = 160, minY = -130, maxY = 160 },
                },
                {
                    key = "tram-stormwind",
                    bounds = { instanceID = 369, minX = -100, maxX = 160, minY = 2340, maxY = 2650 },
                },
            },
            [1420] = {
                {
                    key = "undercity-lift-hall",
                    bounds = { instanceID = 0, minX = 1538, maxX = 1680, minY = 174, maxY = 310 },
                },
                {
                    key = "undercity-courtyard",
                    bounds = { instanceID = 0, minX = 1538, maxX = 1880, minY = 174, maxY = 310 },
                },
            },
            [1433] = {
                {
                    key = "redridge_road",
                    polygon = { { 0.6, 0 }, { 0.99, 0 }, { 0.99, 0.8 }, { 0.85, 0.6 }, { 0.8, 0.32 }, { 0.62, 0.22 } },
                },
            },
            [1438] = { { center = { 0.55, 0.92 }, key = "ruttheran", radius = 200 } },
            [1448] = {
                {
                    key = "timbermaw-junction",
                    bounds = {
                        instanceID = 1,
                        minX = 6963,
                        maxX = 6972,
                        minY = -2264,
                        maxY = -2252,
                        minZ = 582,
                        maxZ = 591,
                    },
                },
            },
            [1453] = {
                {
                    key = "wizards-sanctum",
                    bounds = {
                        instanceID = 0, minX = -9025, maxX = -8990, minY = 845, maxY = 894, minZ = 27, maxZ = 36,
                    },
                },
                {
                    key = "wizards-sanctum",
                    bounds = {
                        instanceID = 0, minX = -9022, maxX = -9011, minY = 867, maxY = 882, minZ = 146, maxZ = 154,
                    },
                },
            },
        },
        MapRemaps = {
            -- The Great Lift occupies both levels in the same map footprint.
            [1413] = {
                { instanceID = 1, mapID = 1441, minX = -4700, maxX = -4630, minY = -1885, maxY = -1790, maxZ = -20 },
            },
            [1441] = {
                { instanceID = 1, mapID = 1413, minX = -4700, maxX = -4630, minY = -1885, maxY = -1790, minZ = 75 },
            },
            -- Both client map records cover the same Skyborne island.
            [2665] = {
                { instanceID = 2991, mapID = 2521, minX = 1247.9, maxX = 4956.3, minY = -1331.3, maxY = 4231.3 },
            },
            -- The native city map can cover the upper ruins and the occupied
            -- city at the same XY. Keep each approach on its own level.
            [1458] = {
                { instanceID = 0, mapID = 1420, minX = 1538, maxX = 1880, minY = 174, maxY = 310, minZ = 45 },
                -- The city map extends over the open slope to the sewer mouth.
                { instanceID = 0, mapID = 1420, minX = 1630, maxX = 1730, minY = 580, maxY = 655, indoors = false },
            },
            [1420] = {
                { instanceID = 0, mapID = 1458, minX = 1538, maxX = 1700, minY = 174, maxY = 310, maxZ = 0 },
            },
            -- The footprint of the bluff spans both the mesa and its base.
            [1456] = {
                { instanceID = 1, mapID = 1412, minX = -1345, maxX = -990, minY = -80, maxY = 225, maxZ = 85 },
            },
            [1414] = {
                {
                    instanceID = 1,
                    mapID = 1450,
                    maxX = 7380.2001953125,
                    maxY = -2149.9001464844,
                    minX = 7111.6000976563,
                    minY = -2217.1000976563,
                },
                {
                    instanceID = 1,
                    mapID = 1444,
                    maxX = -3368.0380859375,
                    maxY = 1612.5491943359,
                    minX = -4531.5688476562,
                    minY = 682.98950195312,
                },
                {
                    instanceID = 1,
                    mapID = 1413,
                    maxX = -481.93762207031,
                    maxY = -1734.4168701172,
                    minX = -844,
                    minY = -2443.75,
                },
                {
                    instanceID = 1,
                    mapID = 1413,
                    maxX = -4125.3334960938,
                    maxY = -1276.0064697266,
                    minX = -4530.3623046875,
                    minY = -1762.8522949219,
                },
                {
                    instanceID = 1,
                    mapID = 1413,
                    maxX = -4582.068359375,
                    maxY = -2201.96484375,
                    minX = -4775.9653320312,
                    minY = -2542.3266601562,
                },
                {
                    instanceID = 1,
                    mapID = 1440,
                    maxX = 4370.810546875,
                    maxY = 1075.3408203125,
                    minX = 4036.9792480469,
                    minY = 622.20294189453,
                },
                {
                    instanceID = 1,
                    mapID = 1451,
                    maxX = -8169.6137695312,
                    maxY = 2033.1823730469,
                    minX = -8618.4921875,
                    minY = 1360.8060302734,
                },
                {
                    instanceID = 1,
                    mapID = 1443,
                    maxX = -691.6240234375,
                    maxY = 3207.9675292969,
                    minX = -1758.9799804688,
                    minY = 2398.7431640625,
                },
            },
            [1415] = {
                {
                    instanceID = 0,
                    mapID = 1436,
                    maxX = -11034.790039062,
                    maxY = 1741.1593017578,
                    minX = -11321.396484375,
                    minY = 1311.25,
                },
                {
                    instanceID = 0,
                    mapID = 1435,
                    maxX = -10132.08203125,
                    maxY = -3655.4799804688,
                    minX = -10545.963867188,
                    minY = -4123.0810546875,
                },
                {
                    instanceID = 0,
                    mapID = 1426,
                    maxX = -4721.1206054688,
                    maxY = 1252.9982910156,
                    minX = -5505.3076171875,
                    minY = 558.43389892578,
                },
                {
                    instanceID = 0,
                    mapID = 1420,
                    maxX = 2943.8537597656,
                    maxY = -615.70629882812,
                    minX = 2767.0622558594,
                    minY = -928.17529296875,
                },
                {
                    instanceID = 0,
                    mapID = 1418,
                    maxX = -6028.44921875,
                    maxY = -2917.7893066406,
                    minX = -6189.142578125,
                    minY = -3252.7543945312,
                },
                {
                    instanceID = 0,
                    mapID = 1418,
                    maxX = -6508.2651367188,
                    maxY = -3644.3022460938,
                    minX = -6736.8564453125,
                    minY = -3979.2670898438,
                },
                {
                    instanceID = 0,
                    mapID = 1427,
                    maxX = -7150.4682617188,
                    maxY = -880.25659179688,
                    minX = -7780.24609375,
                    minY = -1410.1198730469,
                },
                {
                    instanceID = 0,
                    mapID = 1428,
                    maxX = -7780.24609375,
                    maxY = -1000.25659179688,
                    minX = -8027.24609375,
                    minY = -1280.1198730469,
                },
                {
                    instanceID = 0,
                    mapID = 1422,
                    maxX = 1360.0352783203,
                    maxY = -2490.8962402344,
                    minX = 1193.6667480469,
                    minY = -2697.4860839844,
                },
                {
                    instanceID = 0,
                    mapID = 1423,
                    maxX = 3337.2485351562,
                    maxY = -3941.2150878906,
                    minX = 3076.5563964844,
                    minY = -4173.6611328125,
                },
                {
                    instanceID = 0,
                    mapID = 1423,
                    maxX = 3536.4562988281,
                    maxY = -3184.056640625,
                    minX = 3251.6638183594,
                    minY = -3532.9575195312,
                },
            },
        },
    },
}, 41)
