-- Declarative travel data. Names are resolved through the game client.
local elwynn, duskwood = 1429, 1431

-- Forever 1.60.1.71427. Only use a flat WMO footprint where one elevation
-- matches the city, indoor state and walkable terrain. WMO areas that force
-- outdoors share the city's terrain class with enclosed rooms.
local function cityFloor(world, area, indoors, minX, maxX, minY, maxY, z)
    return {
        instanceID = world, areaID = area, useZone = true, checkIndoors = true, indoors = indoors,
        minX = minX, maxX = maxX, minY = minY, maxY = maxY, z = z,
    }
end

LibStub("LibAPRNavigation-1.0"):RegisterData("forever", "geography", {
    -- Zone information used by the walking preview and its danger model.
    walkingZones = {
        [1411] = { name = "Durotar", c = 1, top = 1808.333, bottom = -1716.667, left = -1962.5, right = -7250, minimumLevel = 1 },
        [1412] = { name = "Mulgore", c = 1, top = 266.666, bottom = -3835.416, left = 2479.167, right = -3675, minimumLevel = 3 },
        [1413] = { name = "The Barrens", c = 1, top = 1612.5, bottom = -5143.75, left = 2622.917, right = -7510.417, minimumLevel = 8 },
        [1416] = { name = "Alterac Mountains", c = 0, top = 1500, bottom = -366.667, left = 783.333, right = -2016.667, minimumLevel = 30 },
        [1417] = { name = "Arathi Highlands", c = 0, top = -133.333, bottom = -2533.333, left = -866.667, right = -4466.667, minimumLevel = 31 },
        [1418] = { name = "Badlands", c = 0, top = -5889.583, bottom = -7547.917, left = -2079.167, right = -4566.667, minimumLevel = 36 },
        [1419] = { name = "Blasted Lands", c = 0, top = -10566.666, bottom = -12800, left = -1241.667, right = -4591.667, minimumLevel = 45 },
        [1420] = { name = "Tirisfal Glades", c = 0, top = 3837.5, bottom = 825, left = 3033.333, right = -1485.417, minimumLevel = 1 },
        [1421] = { name = "Silverpine Forest", c = 0, top = 1666.667, bottom = -1133.333, left = 3450, right = -750, minimumLevel = 11 },
        [1422] = { name = "Western Plaguelands", c = 0, top = 3366.667, bottom = 500, left = 416.667, right = -3883.333, minimumLevel = 51 },
        [1423] = { name = "Eastern Plaguelands", c = 0, top = 3691.667, bottom = 825, left = -2256.25, right = -6558.334, minimumLevel = 54 },
        [1424] = { name = "Hillsbrad Foothills", c = 0, top = 400, bottom = -1733.333, left = 1066.667, right = -2133.333, minimumLevel = 21 },
        [1425] = { name = "The Hinterlands", c = 0, top = 1466.667, bottom = -1100, left = -1575, right = -5425, minimumLevel = 42 },
        [1426] = { name = "Dun Morogh", c = 0, top = -3877.083, bottom = -7160.417, left = 1802.083, right = -3122.917, minimumLevel = 2 },
        [1427] = { name = "Searing Gorge", c = 0, top = -6100, bottom = -7587.5, left = -322.917, right = -2554.167, minimumLevel = 45 },
        [1428] = { name = "Burning Steppes", c = 0, top = -7031.25, bottom = -8983.333, left = -266.667, right = -3195.833, minimumLevel = 50 },
        [1429] = { name = "Elwynn Forest", c = 0, top = -7939.583, bottom = -10254.166, left = 1535.417, right = -1935.417, minimumLevel = 1 },
        [1430] = { name = "Deadwind Pass", c = 0, top = -9866.666, bottom = -11533.333, left = -833.333, right = -3333.333, minimumLevel = 55 },
        [1431] = { name = "Duskwood", c = 0, top = -9716.666, bottom = -11516.666, left = 833.333, right = -1866.667, minimumLevel = 21 },
        [1432] = { name = "Loch Modan", c = 0, top = -4487.5, bottom = -6327.083, left = -1993.75, right = -4752.083, minimumLevel = 10 },
        [1433] = { name = "Redridge Mountains", c = 0, top = -8575, bottom = -10022.916, left = -1681.25, right = -3852.084, minimumLevel = 16 },
        [1434] = { name = "Stranglethorn Vale", c = 0, top = -11168.75, bottom = -15422.916, left = 2220.833, right = -4160.417, minimumLevel = 32 },
        [1435] = { name = "Swamp of Sorrows", c = 0, top = -9620.833, bottom = -11150, left = -2222.917, right = -4516.667, minimumLevel = 36 },
        [1436] = { name = "Westfall", c = 0, top = -9400, bottom = -11733.333, left = 3016.667, right = -483.333, minimumLevel = 10 },
        [1437] = { name = "Wetlands", c = 0, top = -2147.917, bottom = -4904.167, left = -389.583, right = -4525, minimumLevel = 21 },
        [1438] = { name = "Teldrassil", c = 1, top = 11831.25, bottom = 8437.5, left = 3814.583, right = -1277.083, minimumLevel = 1 },
        [1439] = { name = "Darkshore", c = 1, top = 8333.333, bottom = 3966.667, left = 2941.667, right = -3608.333, minimumLevel = 10 },
        [1440] = { name = "Ashenvale", c = 1, top = 4672.917, bottom = 829.167, left = 1700, right = -4066.667, minimumLevel = 19 },
        [1441] = { name = "Thousand Needles", c = 1, top = -3966.667, bottom = -6900, left = -433.333, right = -4833.333, minimumLevel = 25 },
        [1442] = { name = "Stonetalon Mountains", c = 1, top = 2916.667, bottom = -339.583, left = 3245.833, right = -1637.5, minimumLevel = 16 },
        [1443] = { name = "Desolace", c = 1, top = 452.083, bottom = -2545.833, left = 4233.333, right = -262.5, minimumLevel = 31 },
        [1444] = { name = "Feralas", c = 1, top = -2366.667, bottom = -7000, left = 5441.667, right = -1508.333, minimumLevel = 41 },
        [1445] = { name = "Dustwallow Marsh", c = 1, top = -2033.333, bottom = -5533.333, left = -975, right = -6225, minimumLevel = 36 },
        [1446] = { name = "Tanaris", c = 1, top = -5875, bottom = -10475, left = -218.75, right = -7118.75, minimumLevel = 42 },
        [1447] = { name = "Azshara", c = 1, top = 5341.667, bottom = 1960.417, left = -3277.083, right = -8347.916, minimumLevel = 47 },
        [1448] = { name = "Felwood", c = 1, top = 7133.333, bottom = 3300, left = 1641.667, right = -4108.333, minimumLevel = 48 },
        [1449] = { name = "Un'Goro Crater", c = 1, top = -5966.667, bottom = -8433.333, left = 533.333, right = -3166.667, minimumLevel = 49 },
        [1450] = { name = "Moonglade", c = 1, top = 8491.666, bottom = 6952.083, left = -1381.25, right = -3689.583, minimumLevel = 23 },
        [1451] = { name = "Silithus", c = 1, top = -5958.334, bottom = -8281.25, left = 2537.5, right = -945.834, minimumLevel = 55 },
        [1452] = { name = "Winterspring", c = 1, top = 8533.333, bottom = 3800, left = -316.667, right = -7416.667, minimumLevel = 54 },
        [1453] = { name = "Stormwind City", c = 0, top = -7995.83, bottom = -9154.17, left = 1722.92, right = -14.584 },
        [1454] = { name = "Orgrimmar", c = 1, top = 2273.877, bottom = 1338.461, left = -3680.601, right = -5083.206 },
        [1455] = { name = "Ironforge", c = 0, top = -4569.241, bottom = -5096.846, left = -713.591, right = -1504.216 },
        [1456] = { name = "Thunder Bluff", c = 1, top = -850, bottom = -1545.833, left = 516.667, right = -527.083 },
        [1457] = { name = "Darnassus", c = 1, top = 10238.316, bottom = 9532.587, left = 2938.363, right = 1880.03 },
        [1458] = { name = "Undercity", c = 0, top = 1877.945, bottom = 1237.841, left = 873.193, right = -86.182 },
        [2482] = { minimumLevel = 56 },
        [2521] = { name = "Zephras Isle", c = 2991, top = 4956.25, bottom = 1247.917, left = 4231.25, right = -1331.25, minimumLevel = 2 },
        [2548] = { name = "Riverglades", c = 0, top = -6466.666, bottom = -9700, left = -1891.666, right = -6741.666, minimumLevel = 37 },
    },
    previewOpenBorders = {
        elwynn, duskwood, 0,
        1431, 1436, 0,
        1411, 1413, 0,
        1416, 1424, 0,
    },
    wildWalkingMaps = { 2482, 2652 },
    walkingAreas = {
        { id = "rutheran-village", name = "Rut'theran Village", map = 1438, c = 1, top = 9065.3, bottom = 8437.5, left = 1523.3, right = 352.3 },
        { id = "wizards-sanctum-chamber", name = "Wizard's Sanctum", map = 1453, c = 0, top = -8975, bottom = -9030, left = 900, right = 840, zmin = 10, zmax = 50 },
        { id = "rohashi-spires", name = "Rohashi Spires", map = 2521, c = 2991, top = 3157.7, bottom = 2935.2, left = 448.7, right = -24.1, zmin = 1100, zmax = 1300, subzone = 16630 },
    },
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
            [elwynn] = { [duskwood] = true, [1436] = true },
            [duskwood] = { [elwynn] = true },
            [1436] = { [elwynn] = true },
        },
        -- The live client can expose the overlapping map artwork while
        -- UnitPosition supplies only XY. Use the native area names then.
        ObservedAreaMaps = {
            [1412] = { [1638] = 1456 },
            [1420] = { [1497] = 1458 },
            [1456] = { [215] = 1412 },
            [1458] = { [153] = 1420 },
        },
        -- Forever's city maps are siblings of the surrounding zones. Require
        -- a localized city or district name and matching world coordinates.
        ProjectedAreaMaps = {
            [1411] = { [1637] = 1454 },
            [1412] = { [1639] = 1456, [1640] = 1456, [1641] = 1456, [2197] = 1456 },
            [1426] = { [1537] = 1455 },
            [1429] = { [1519] = 1453, [1617] = 1453, [17203] = 1453 },
            [1438] = {
                [1657] = 1457, [1658] = 1457, [1659] = 1457,
                [1660] = 1457, [1661] = 1457, [1662] = 1457,
            },
        },
        ObservedAreaFloors = {
            -- The tunnel junction and the terrain above it share world XY.
            [1448] = {
                {
                    areaID = 1769, instanceID = 1, indoors = true, z = 586.4,
                    minX = 6964, maxX = 6970, minY = -2261, maxY = -2255,
                },
            },
            [1453] = {
                cityFloor(0, 1519, false, -8949, -8926, 942, 970, 117.37),
                cityFloor(0, 1519, false, -8724, -8717, 421, 454, 97.67),
                cityFloor(0, 1519, false, -8620, -8596, 846, 858, 96.99),
                cityFloor(0, 1519, true, -8562, -8538, 363, 383, 108.89),
                cityFloor(0, 1519, false, -8508, -8484, 538, 554, 97.71),
                cityFloor(0, 1519, false, -8495, -8476, 555, 566, 97.3),
                cityFloor(0, 1519, false, -8454, -8438, 580, 604, 94.39),
                cityFloor(0, 1519, false, -8433, -8380, 613, 629, 95.11),
                cityFloor(0, 1519, false, -8395, -8388, 630, 670, 95.14),
                cityFloor(0, 1519, false, -8379, -8355, 621, 645, 95.24),
                cityFloor(0, 1519, true, -8333, -8305, 551, 579, 100.37),
            },
            [1454] = {
                cityFloor(1, 1637, true, 1617, 1620, -4379, -4367, 12.2),
                cityFloor(1, 1637, true, 1663, 1687, -4458, -4442, 19.12),
                cityFloor(1, 1637, true, 1667, 1683, -4441, -4438, 19.24),
                cityFloor(1, 1637, true, 1688, 1691, -4454, -4442, 19.12),
            },
            [1455] = {
                cityFloor(0, 1537, false, -5012, -4976, -1212, -1163, 501.47),
                cityFloor(0, 1537, false, -4966, -4934, -1266, -1213, 501.47),
                cityFloor(0, 1537, false, -4933, -4921, -1262, -1226, 501.65),
                cityFloor(0, 1537, false, -4916, -4896, -1129, -1109, 501.93),
                cityFloor(0, 1537, false, -4874, -4863, -1133, -1096, 502.34),
                cityFloor(0, 1537, false, -4862, -4817, -1279, -1267, 502.17),
                cityFloor(0, 1537, false, -4837, -4780, -1170, -1163, 502.15),
                cityFloor(0, 1537, false, -4766, -4742, -1162, -1138, 501.34),
                cityFloor(0, 1537, false, -4754, -4692, -987, -980, 501.58),
                cityFloor(0, 1537, false, -4745, -4726, -1191, -1167, 501.95),
                cityFloor(0, 1537, false, -4741, -4717, -1299, -1251, 502.52),
                cityFloor(0, 1537, false, -4741, -4730, -1133, -1071, 502.31),
                cityFloor(0, 1537, false, -4724, -4692, -1229, -1196, 501.67),
                cityFloor(0, 1537, false, -4691, -4676, -949, -892, 501.26),
                cityFloor(0, 1537, false, -4674, -4655, -937, -917, 502.2),
                cityFloor(0, 1537, false, -4670, -4621, -1216, -1196, 502.51),
                cityFloor(0, 1537, false, -4658, -4613, -1008, -971, 501.85),
                cityFloor(0, 1537, false, -4645, -4626, -1108, -1067, 500.82),
                cityFloor(0, 1537, true, -4637, -4617, -1324, -1305, 502.69),
            },
            -- The Pools of Vision have an outdoor flag below the mesa.
            -- Require their own minimap area to distinguish the two levels.
            [1456] = {
                {
                    instanceID = 1, areaID = 2197, useMinimap = true, checkIndoors = true, indoors = false,
                    minX = -1024, maxX = -1021, minY = 230, maxY = 245, z = 107.18,
                },
                {
                    instanceID = 1, areaID = 2197, useMinimap = true, checkIndoors = true, indoors = false,
                    minX = -1024, maxX = -1017, minY = 209, maxY = 212, z = 109.17,
                },
            },
            [1457] = {
                cityFloor(1, 1657, true, 10055, 10058, 2567, 2579, 1283.1),
            },
            [1458] = {
                -- Exclude the surface ruins and the slime channel beside the bank.
                {
                    areaID = 1497, instanceID = 0, useZone = true, indoors = false, z = -48.113,
                    minX = 1608.6, maxX = 1610, minY = 419.5, maxY = 420,
                },
                cityFloor(0, 1497, false, 1413, 1420, 221, 262, -62.18),
                cityFloor(0, 1497, false, 1459, 1462, 217, 270, -62.18),
                cityFloor(0, 1497, false, 1588, 1604, 101, 108, -62.18),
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
}, 43)
