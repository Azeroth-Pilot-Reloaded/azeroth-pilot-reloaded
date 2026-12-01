-- Declarative travel data. Names are resolved through the game client.
local function World(instanceID, uiMapID, x, y, z, noAutoconnect)
    return {
        space = "world",
        instanceID = instanceID,
        uiMapID = uiMapID,
        x = x,
        y = y,
        z = z,
        noAutoconnect = noAutoconnect,
    }
end

local function Passage(id, from, to, seconds, requirements)
    return {
        id = id,
        kind = "passage",
        from = from,
        to = to,
        requirements = requirements,
        seconds = seconds,
        costMode = not seconds and "ground" or nil,
    }
end

local function Lift(id, from, to, seconds)
    return {
        id = id,
        kind = "elevator",
        bidirectional = true,
        from = from,
        to = to,
        seconds = seconds,
        arrivalRadius = 16,
        arrivalZTolerance = 8,
        durationSource = "estimated-wait-and-ride",
        reviewStatus = "confirmed",
    }
end

-- Recorded bends from the road, through the gate and throne room, to the
-- upper lift hall. The terrain grid has stacked surfaces at the gate.
local undercityApproach = {
    World(0, 1420, 1884, 241, 58),
    World(0, 1420, 1877.57, 240.75, 61, true),
    World(0, 1420, 1749.54, 239.14, 62),
    World(0, 1420, 1724.7, 255.64, 64, true),
    World(0, 1420, 1706.97, 240.68, 63, true),
    World(0, 1420, 1660.12, 241.06, 63, true),
    World(0, 1420, 1623.38, 257.08, 63, true),
    World(0, 1420, 1598.73, 244.51, 60.925),
}
local undercitySouthUpper = World(0, 1420, 1552.8, 241.1, 55.49)
local undercitySouthLower = World(0, 1458, 1544.24, 240.773, -41.309)
local undercityLifts = {
    { "west", World(0, 1420, 1596.1, 280.8, 62), World(0, 1458, 1596.15, 291.8, -40.784) },
    { "east", World(0, 1420, 1595.3, 198.3, 63), World(0, 1458, 1595.26, 188.644, -40.783) },
    { "south", undercitySouthUpper, undercitySouthLower },
}
-- The entrance follows the slope into the sewer and reaches a dry bank.
-- The ledge on the hill and the slime channel below are separate surfaces.
local undercitySewerBank = World(0, 1458, 1609.009, 419.603, -47.597)
local undercitySewer = {
    World(0, 1420, 1661.6, 637.333, 19.692),
    World(0, 1420, 1672.8, 630.933, 12.759, true),
    World(0, 1420, 1679.733, 621.867, 6.892, true),
    World(0, 1420, 1682.933, 606.133, 0.225, true),
    World(0, 1420, 1667.733, 539.467, -11.508, true),
    World(0, 1420, 1664, 512, -12.841, true),
    World(0, 1420, 1662.667, 485.867, -11.775, true),
    World(0, 1420, 1659.2, 480.8, -11.775, true),
    World(0, 1420, 1632.267, 477.333, -22.708, true),
    World(0, 1420, 1631.2, 473.867, -22.708, true),
    World(0, 1420, 1627.467, 444.8, -34.175, true),
    World(0, 1420, 1626.667, 439.733, -34.175, true),
    World(0, 1420, 1599.2, 435.467, -46.109, true),
    World(0, 1420, 1598.4, 432.533, -46.109, true),
    World(0, 1420, 1599.2, 425.067, -46.109, true),
    undercitySewerBank,
}
-- The southern lift connects to the occupied city through the lower ramps.
local undercitySouthRamp = {
    undercitySewerBank,
    World(0, 1458, 1574.4, 424.267, -55.443, true),
    World(0, 1458, 1573.333, 424, -56.509, true),
    World(0, 1458, 1553.6, 417.6, -61.576, true),
    World(0, 1458, 1514.667, 405.333, -62.109, true),
    World(0, 1458, 1498.667, 392, -62.109, true),
    World(0, 1458, 1498.133, 390.667, -59.976, true),
    World(0, 1458, 1499.733, 390.667, -58.909, true),
    World(0, 1458, 1508.267, 390.667, -57.043, true),
    World(0, 1458, 1509.867, 388.8, -55.976, true),
    World(0, 1458, 1523.2, 364.267, -55.976, true),
    World(0, 1458, 1524, 362.667, -56.776, true),
    World(0, 1458, 1520.267, 353.867, -58.909, true),
    World(0, 1458, 1522.4, 354.133, -61.309, true),
    World(0, 1458, 1559.467, 369.067, -61.576, true),
    World(0, 1458, 1564.8, 370.4, -61.576, true),
    World(0, 1458, 1585.6, 369.867, -62.109, true),
    World(0, 1458, 1590.933, 359.467, -62.109, true),
    World(0, 1458, 1590.4, 317.067, -62.109, true),
    World(0, 1458, 1585.333, 316.8, -62.109, true),
    World(0, 1458, 1560.533, 289.067, -62.109, true),
    World(0, 1458, 1559.467, 287.2, -60.509, true),
    World(0, 1458, 1557.333, 277.333, -60.776, true),
    World(0, 1458, 1584.533, 260, -61.843, true),
    World(0, 1458, 1592.533, 258.133, -56.243, true),
    World(0, 1458, 1593.867, 257.6, -56.509, true),
    World(0, 1458, 1594.133, 252.533, -52.776, true),
    World(0, 1458, 1593.067, 250.133, -51.709, true),
    World(0, 1458, 1582.667, 244, -51.176, true),
    World(0, 1458, 1564.533, 234.667, -42.643, true),
    World(0, 1458, 1537.333, 217.333, -42.909, true),
    World(0, 1458, 1531.733, 218.933, -42.909, true),
    World(0, 1458, 1530.933, 220.267, -42.909, true),
    World(0, 1458, 1528.8, 234.667, -41.309, true),
    World(0, 1458, 1530.933, 239.733, -41.309, true),
    undercitySouthLower,
}

local function AddPassageChain(connections, id, points, radius, first, transitGroup)
    for index = (first or 1) + 1, #points do
        local edge = Passage(id .. ":" .. (index - 1), points[index - 1], points[index])
        edge.bidirectional, edge.arrivalRadius, edge.transitGroup = true, radius, transitGroup
        connections[#connections + 1] = edge
    end
end

-- Each platform has its own walking region inside the tram instance.
local alliance = { faction = "Alliance" }
local tramGroup = "deeprun-tram"
local ironforgeStation = World(369, 499, 69.228, 10.393, -4.297)
local stormwindStation = World(369, 499, 67.761, 2490.98, -4.296)
local ironforgeExit = World(369, 499, 76.027, 10.504, -4.297)
local stormwindExit = World(369, 499, 80.163, 2490.88, -1.857)
local ironforgeBoarding = World(369, 499, 4.6296, 28.139, -3.4569)
local stormwindBoarding = World(369, 499, 4.6294, 2510.42, -3.2704)
local stormwindArrival = World(369, 499, 45.0956, 2490.52, -4.2965)
-- The portal lips only connect to the street through the declared walks.
local stormwindEntrance = World(0, 1453, -8346.46, 514.031, 92, true)
local stormwindLanding = World(0, 1453, -8354.23, 524.068, 91.797, true)
local stormwindStreet = World(0, 1453, -8384, 580, 91.38)
local stormwindGate = { space = "map", uiMapID = 1453, x = 0.7333, y = 0.9069, z = 93 }
local function TramPassage(id, from, to)
    local edge = Passage(id, from, to, 5, alliance)
    edge.transitGroup = tramGroup
    return edge
end

local function Tram(id, from, to)
    return {
        id = id,
        kind = "tram",
        from = from,
        to = to,
        requirements = alliance,
        transitGroup = tramGroup,
        seconds = 160,
        arrivalRadius = 16,
    }
end

local catalogue = {
    connections = {
        -- AreaTrigger 78 starts at the walkable lip of its trigger volume.
        -- AreaTrigger 119 returns to a different point outside the instance.
        Passage(
            "passage-westfall-to-deadmines",
            World(0, 1436, -11208.63, 1679.55, 24.54),
            World(36, nil, -14.5732, -385.475, 62.4561),
            5,
            { minLevel = 10 }
        ),
        Passage(
            "passage-deadmines-to-westfall",
            World(36, nil, -14.3628, -393.38, 64.5605),
            World(0, 1436, -11208.7, 1675.9, 24.5733),
            5
        ),
        -- Classic AreaTrigger 2534/2530 and their server return landings.
        -- Exit-only: entering the PvP halls has additional access conditions.
        {
            id = "passage-champions-hall-to-stormwind",
            kind = "passage",
            from = { instanceID = 449, space = "world", x = -0.358041, y = -1.97986, z = -0.255884 },
            to = { instanceID = 0, space = "world", uiMapID = 1453, x = -8762.45, y = 403.062, z = 103.902 },
            seconds = 5,
        },
        {
            id = "passage-hall-of-legends-to-orgrimmar",
            kind = "passage",
            from = { instanceID = 450, space = "world", x = 215.194, y = 71.157, z = 30.1276 },
            to = { instanceID = 1, space = "world", uiMapID = 1454, x = 1637.32, y = -4242.7, z = 56.1827 },
            seconds = 5,
        },
        Lift(
            "elevator-great-lift",
            World(1, 1413, -4661.428, -1836.135, 86),
            World(1, 1441, -4673.929, -1836.135, -44),
            45
        ),
        {
            id = "walk-feralas-road:1",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1441, x = 0.2304, y = 0.38365000000000005 },
            to = { space = "map", uiMapID = 1444, x = 0.8924, y = 0.4117 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "walk-tanaris-road:1",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1441, x = 0.7544, y = 0.9737 },
            to = { space = "map", uiMapID = 1446, x = 0.516, y = 0.2544 },
            seconds = 0,
            costMode = "ground",
        },
        -- Mesa Elevator 11899 has a 30-second cycle. Both approach points
        -- are on the walking mesh beside the platform at its respective stops.
        Lift(
            "elevator-freewind-post",
            World(1, 1441, -5367.5, -2489.42, -40.962),
            World(1, 1441, -5385.2, -2485.333, 89.43),
            25
        ),
        {
            id = "forever-border-1",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1440, x = 0.1902, y = 0.183 },
            to = { space = "map", uiMapID = 1439, x = 0.3755, y = 0.9626 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-2",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1440, x = 0.2919, y = 0.15 },
            to = { space = "map", uiMapID = 1439, x = 0.4312, y = 0.9363 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-3",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1440, x = 0.4229, y = 0.7106 },
            to = { space = "map", uiMapID = 1442, x = 0.7823, y = 0.427 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-4",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1440, x = 0.5575, y = 0.2928 },
            to = { space = "map", uiMapID = 1448, x = 0.5482, y = 0.9117 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-5",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1440, x = 0.6862, y = 0.8648 },
            to = { space = "map", uiMapID = 1413, x = 0.4816, y = 0.0432 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-6",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1440, x = 0.9474, y = 0.4777 },
            to = { space = "map", uiMapID = 1447, x = 0.1056, y = 0.7509 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-7",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1457, x = 0.8626, y = 0.3556, z = 1328 },
            to = { space = "map", uiMapID = 1438, x = 0.3616, y = 0.5439, z = 1327 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-8",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1443, x = 0.4093, y = 0.9068 },
            to = { space = "map", uiMapID = 1444, x = 0.4555, y = 0.0309 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-9",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1443, x = 0.5338, y = 0.0568 },
            to = { space = "map", uiMapID = 1442, x = 0.3018, y = 0.7595 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-10",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1411, x = 0.4553, y = 0.1212, z = 26 },
            to = { space = "map", uiMapID = 1454, x = 0.5252, y = 0.8477, z = 25 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-11",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1445, x = 0.288, y = 0.4715 },
            to = { space = "map", uiMapID = 1413, x = 0.4963, y = 0.7841 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-12",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1448, x = 0.6511, y = 0.0803 },
            to = { space = "map", uiMapID = 1448, x = 0.654, y = 0.0702 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-13",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1450, x = 0.3573, y = 0.7246 },
            to = { space = "map", uiMapID = 1450, x = 0.3545, y = 0.7424 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-14",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1452, x = 0.2791, y = 0.3445 },
            to = { space = "map", uiMapID = 1448, x = 0.6794, y = 0.0515 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-15",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1412, x = 0.6443, y = 0.6367 },
            to = { space = "map", uiMapID = 1413, x = 0.4192, y = 0.5862 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-16",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1449, x = 0.2931, y = 0.2236 },
            to = { space = "map", uiMapID = 1451, x = 0.8404, y = 0.1393 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-17",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1442, x = 0.8338, y = 0.9772 },
            to = { space = "map", uiMapID = 1413, x = 0.3572, y = 0.275 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-19",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1441, x = 0.7419, y = 0.9334 },
            to = { space = "map", uiMapID = 1446, x = 0.5075, y = 0.2413 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-20",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1446, x = 0.2705, y = 0.5684 },
            to = { space = "map", uiMapID = 1449, x = 0.7161, y = 0.7744 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-21",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1429, x = 0.3249, y = 0.5006, z = 92 },
            to = stormwindGate,
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-22",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1431, x = 0.4491, y = 0.7981 },
            to = { space = "map", uiMapID = 1434, x = 0.393, y = 0.0562 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-23",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1431, x = 0.8861, y = 0.4102 },
            to = { space = "map", uiMapID = 1430, x = 0.3565, y = 0.356 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-24",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1430, x = 0.5911, y = 0.4116 },
            to = { space = "map", uiMapID = 1435, x = 0.1037, y = 0.5022 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-25",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1435, x = 0.3564, y = 0.6207 },
            to = { space = "map", uiMapID = 1419, x = 0.5201, y = 0.0781 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-26",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1429, x = 0.9214, y = 0.7278 },
            to = { space = "map", uiMapID = 1433, x = 0.0431, y = 0.7186 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-27",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1433, x = 0.0188, y = 0.8962 },
            to = { space = "map", uiMapID = 1431, x = 0.9378, y = 0.1137 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-28",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1433, x = 0.4151, y = 0.0847 },
            to = { space = "map", uiMapID = 1428, x = 0.783, y = 0.776 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-29",
            kind = "walk",
            bidirectional = true,
            from = World(0, 1433, -8789.6, -2585.5, 131.012),
            to = World(0, 2548, -8722.012, -2651.632, 151.598),
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-30",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 2548, x = 0.321, y = 0.3065 },
            to = { space = "map", uiMapID = 1418, x = 0.5454, y = 0.8862 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-31",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 2548, x = 0.2537, y = 0.7221 },
            to = { space = "map", uiMapID = 1433, x = 0.6722, y = 0.2101, accessKey = "redridge_road" },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-32",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1433, x = 0.9715, y = 0.6667, accessKey = "redridge_road" },
            to = { space = "map", uiMapID = 1435, x = 0.6762, y = 0.1073 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-33",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1427, x = 0.6954, y = 0.5429 },
            to = { space = "map", uiMapID = 1418, x = 0.0418, y = 0.6156 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-34",
            kind = "walk",
            bidirectional = true,
            from = World(0, 1428, -8015.9, -1199, 146.425),
            to = World(0, 1427, -7345.6, -1099.6, 277.589),
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-35",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1418, x = 0.4925, y = 0.0742 },
            to = { space = "map", uiMapID = 1432, x = 0.4683, y = 0.7775 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-36",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1426, x = 0.8015, y = 0.5259 },
            to = { space = "map", uiMapID = 1432, x = 0.2234, y = 0.7001 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-37",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1426, x = 0.8438, y = 0.3104 },
            to = { space = "map", uiMapID = 1432, x = 0.1914, y = 0.1729, z = 355 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-38",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1432, x = 0.2557, y = 0.1029, z = 321 },
            to = { space = "map", uiMapID = 1437, x = 0.5388, y = 0.7033, z = 44 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-39",
            kind = "walk",
            bidirectional = true,
            -- The Thandol Span has stacked surfaces at both approaches.
            from = { space = "map", uiMapID = 1437, x = 0.5108, y = 0.117, z = 78 },
            to = { space = "map", uiMapID = 1417, x = 0.4546, y = 0.8918, z = 78 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-40",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1417, x = 0.2036, y = 0.2978 },
            to = { space = "map", uiMapID = 1424, x = 0.8216, y = 0.5708 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-41",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1424, x = 0.8439, y = 0.3227 },
            to = { space = "map", uiMapID = 1425, x = 0.1122, y = 0.5119 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-42",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1425, x = 0.2072, y = 0.4795 },
            to = { space = "map", uiMapID = 1422, x = 0.6528, y = 0.8679 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-43",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1416, x = 0.7991, y = 0.4263 },
            to = { space = "map", uiMapID = 1422, x = 0.4404, y = 0.8638 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-44",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1421, x = 0.658, y = 0.7945 },
            to = { space = "map", uiMapID = 1424, x = 0.1413, y = 0.462 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-45",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1420, x = 0.5488, y = 0.726 },
            to = { space = "map", uiMapID = 1421, x = 0.6603, y = 0.0765 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-border-46",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1420, x = 0.845, y = 0.7039 },
            to = { space = "map", uiMapID = 1422, x = 0.2899, y = 0.5748 },
            seconds = 0,
            costMode = "ground",
        },
        {
            id = "forever-dalaran-underbelly",
            kind = "walk",
            bidirectional = true,
            from = { space = "map", uiMapID = 1416, x = 0.1808, y = 0.7187 },
            to = { space = "map", uiMapID = 1416, x = 0.1806, y = 0.7203 },
            seconds = 0,
            costMode = "ground",
        },
        Lift(
            "elevator-thunder-bluff-west",
            World(1, 1412, -1281.6, 193.9, 69),
            World(1, 1456, -1284.7, 182.1, 130),
            39
        ),
        Lift(
            "elevator-thunder-bluff-west-south",
            World(1, 1412, -1314.7, 182, 69),
            World(1, 1456, -1306.8, 177.2, 130),
            18
        ),
        Lift(
            "elevator-thunder-bluff-north",
            World(1, 1412, -1037.3, -50.5, 61),
            World(1, 1456, -1053.3, -39.4, 141),
            16
        ),
        Lift(
            "elevator-thunder-bluff-north-east",
            World(1, 1412, -1022.5, -24, 69),
            World(1, 1456, -1037.2, -25.2, 141),
            14
        ),
        TramPassage("passage-stormwind-deeprun-tram", stormwindEntrance, stormwindStation),
        TramPassage(
            "passage-ironforge-deeprun-tram",
            World(0, 1455, -4840.26, -1330.46, 502, true),
            ironforgeStation
        ),
        TramPassage("passage-deeprun-tram-stormwind", stormwindExit, stormwindLanding),
        TramPassage(
            "passage-deeprun-tram-ironforge",
            ironforgeExit,
            World(0, 1455, -4839.51, -1317.74, 501.868)
        ),
        Tram("tram-stormwind-ironforge", stormwindBoarding, ironforgeStation),
        Tram("tram-ironforge-stormwind", ironforgeBoarding, stormwindArrival),
        -- Split the terrain search at the street so the detailed tram approach
        -- can connect to routes across the city, including the harbor and taxi.
        {
            id = "walk-stormwind-tram-entrance",
            kind = "walk",
            from = stormwindStreet,
            to = stormwindEntrance,
            requirements = alliance,
            transitGroup = tramGroup,
            costMode = "ground",
        },
        {
            id = "walk-stormwind-tram-landing",
            kind = "walk",
            from = stormwindLanding,
            to = stormwindStreet,
            requirements = alliance,
            transitGroup = tramGroup,
            costMode = "ground",
        },
    },
}

-- Walking thresholds checked on both sides of the native area boundaries.
AddPassageChain(catalogue.connections, "passage-deadmines-entry-approach", {
    World(0, 1436, -11208.7, 1675.9, 24.5733),
    World(0, 1436, -11208.63, 1679.55, 24.54),
}, 3)
AddPassageChain(catalogue.connections, "passage-deadmines-exit-approach", {
    World(36, nil, -14.5732, -385.475, 62.4561),
    World(36, nil, -14.3628, -393.38, 64.5605),
}, 3)
-- The upper ring, the low bridge and the climb to the spire share XY in
-- places. Keep the surveyed bends private so automatic walks cannot
-- enter the passage from the wrong level.
local blackrockRing = World(0, 1428, -7494.94, -1123.49, 265.987)
local blackrockBridge = World(0, 1428, -7538.51, -1063.45, 181.067)
local blackrockSpire = World(0, 1428, -7524.7, -1228.41, 285.867)
local blackrockDepths = World(0, 1427, -7178.41, -922.152, 166.411)
AddPassageChain(catalogue.connections, "passage-blackrock-ring-bridge", {
    blackrockRing,
    World(0, 1428, -7495.2, -1140.8, 265.6, true),
    World(0, 1428, -7502.934, -1152, 269.333, true),
    World(0, 1428, -7504, -1152.533, 269.333, true),
    World(0, 1428, -7505.333, -1152, 268.8, true),
    World(0, 1428, -7557.6, -1129.867, 258.4, true),
    World(0, 1428, -7583.2, -1116.533, 263.733, true),
    World(0, 1428, -7588.533, -1104, 259.2, true),
    World(0, 1428, -7590.133, -1103.2, 259.2, true),
    World(0, 1428, -7591.467, -1103.733, 259.2, true),
    World(0, 1428, -7594.667, -1109.333, 258.933, true),
    World(0, 1428, -7622.4, -1118.4, 254.667, true),
    World(0, 1428, -7622.667, -1121.067, 254.667, true),
    World(0, 1428, -7621.6, -1121.867, 254.667, true),
    World(0, 1428, -7611.733, -1120.533, 250.4, true),
    World(0, 1428, -7581.6, -1109.867, 250.4, true),
    World(0, 1428, -7579.467, -1110.134, 250.4, true),
    World(0, 1428, -7572.8, -1126.4, 245.867, true),
    World(0, 1428, -7567.733, -1128.267, 245.867, true),
    World(0, 1428, -7568, -1130.667, 245.333, true),
    World(0, 1428, -7570.667, -1133.6, 244, true),
    World(0, 1428, -7579.2, -1137.867, 240, true),
    World(0, 1428, -7589.333, -1136.8, 235.733, true),
    World(0, 1428, -7600.8, -1131.733, 230.4, true),
    World(0, 1428, -7606.4, -1119.467, 225.6, true),
    World(0, 1428, -7607.467, -1116.8, 225.333, true),
    World(0, 1428, -7607.733, -1109.333, 224, true),
    World(0, 1428, -7607.467, -1106.4, 223.467, true),
    World(0, 1428, -7604.533, -1101.6, 222.4, true),
    World(0, 1428, -7594.667, -1092.8, 218.933, true),
    World(0, 1428, -7577.6, -1100.8, 213.067, true),
    World(0, 1428, -7576.533, -1100.8, 212.8, true),
    World(0, 1428, -7536.534, -1069.867, 181.867, true),
    World(0, 1428, -7535.733, -1068, 181.067, true),
    blackrockBridge,
}, 3)
AddPassageChain(catalogue.connections, "passage-blackrock-ring-spire", {
    blackrockRing,
    World(0, 1428, -7494.667, -1148, 267.2, true),
    World(0, 1428, -7495.467, -1153.067, 263.733, true),
    World(0, 1428, -7509.333, -1173.333, 260.533, true),
    World(0, 1428, -7530.667, -1194.667, 254.667, true),
    World(0, 1428, -7606.667, -1233.333, 234.4, true),
    World(0, 1428, -7610.133, -1246.667, 236.533, true),
    World(0, 1428, -7611.467, -1252.267, 235.2, true),
    World(0, 1428, -7611.733, -1256.533, 236.267, true),
    World(0, 1428, -7609.867, -1264.267, 240, true),
    World(0, 1428, -7606.934, -1269.067, 241.333, true),
    World(0, 1428, -7605.333, -1270.4, 241.867, true),
    World(0, 1428, -7598.934, -1274.4, 244.533, true),
    World(0, 1428, -7594.667, -1275.467, 245.867, true),
    World(0, 1428, -7584.8, -1277.6, 246.933, true),
    World(0, 1428, -7571.733, -1278.933, 247.2, true),
    World(0, 1428, -7545.867, -1280, 250.667, true),
    World(0, 1428, -7543.2, -1282.933, 250.667, true),
    World(0, 1428, -7534.934, -1298.133, 261.867, true),
    World(0, 1428, -7530.667, -1297.867, 261.867, true),
    World(0, 1428, -7527.467, -1291.2, 265.867, true),
    World(0, 1428, -7527.733, -1288.533, 267.733, true),
    World(0, 1428, -7530.667, -1280, 273.333, true),
    World(0, 1428, -7570.4, -1278.133, 278.4, true),
    World(0, 1428, -7574.934, -1274.4, 278.4, true),
    World(0, 1428, -7578.133, -1253.867, 284.8, true),
    World(0, 1428, -7578.667, -1249.867, 284.8, true),
    World(0, 1428, -7578.4, -1248.267, 284.8, true),
    World(0, 1428, -7574.667, -1244, 284.8, true),
    World(0, 1428, -7531.733, -1229.067, 285.867, true),
    blackrockSpire,
}, 3)
AddPassageChain(catalogue.connections, "passage-blackrock-bridge-depths", {
    blackrockBridge,
    World(0, 1428, -7515.733, -1048.267, 182.4, true),
    World(0, 1428, -7514.4, -1048.267, 182.4, true),
    World(0, 1428, -7509.333, -1050.667, 182.667, true),
    World(0, 1428, -7507.467, -1050.667, 182.667, true),
    World(0, 1428, -7500.267, -1047.467, 182.133, true),
    World(0, 1428, -7466.667, -1024, 173.867, true),
    World(0, 1428, -7442.667, -1009.067, 171.076, true),
    World(0, 1428, -7421.6, -996, 172.409, true),
    World(0, 1428, -7402.667, -981.333, 170.809, true),
    World(0, 1428, -7386.933, -944.267, 169.476, true),
    World(0, 1428, -7381.333, -940.8, 169.209, true),
    World(0, 1428, -7371.733, -939.467, 167.876, true),
    World(0, 1428, -7360, -938.667, 168.409, true),
    World(0, 1428, -7331.733, -925.333, 167.076, true),
    World(0, 1428, -7317.333, -920.533, 166.276, true),
    World(0, 1428, -7303.733, -917.333, 165.476, true),
    World(0, 1427, -7226.133, -914.4, 167.876, true),
    World(0, 1427, -7225.333, -914.4, 165.476, true),
    World(0, 1427, -7217.066, -914.667, 168.142, true),
    World(0, 1427, -7193.066, -918.667, 166.276, true),
    blackrockDepths,
}, 3)
AddPassageChain(catalogue.connections, "passage-blackrock-depths-entrance", {
    blackrockDepths,
    World(0, 1427, -7176.63, -937.667, 165.591),
}, 3)

-- The Timbermaw tunnel sits below other walkable surfaces. Follow the native
-- walking mesh through its bends and keep those nodes private to the passage.
AddPassageChain(catalogue.connections, "passage-timbermaw", {
    World(1, 1448, 7025.616, -2121.133, 586.979),
    World(1, 1448, 7001.066, -2141.067, 587.418, true),
    World(1, 1448, 7000, -2142.933, 587.951, true),
    World(1, 1448, 6999.733, -2146.667, 589.551, true),
    World(1, 1448, 7002.133, -2150.933, 592.218, true),
    World(1, 1448, 7018.399, -2163.200, 596.485, true),
    World(1, 1448, 7019.100, -2182.658, 591.317, true),
    World(1, 1448, 7006.667, -2193.600, 587.951, true),
    World(1, 1448, 7004.266, -2195.733, 587.418, true),
    World(1, 1448, 6990.667, -2216.533, 585.818, true),
    World(1, 1448, 6976, -2240, 583.151, true),
    World(1, 1448, 6967.350, -2257.983, 586.956),
    World(1, 1448, 6954.667, -2261.333, 590.618, true),
    World(1, 1448, 6937.450, -2264.308, 590.234, true),
    World(1, 1448, 6933.333, -2262.133, 590.885, true),
    World(1, 1448, 6921.600, -2274.933, 590.770, true),
    World(1, 1448, 6905.066, -2292.533, 590.770, true),
    World(1, 1448, 6904, -2293.600, 590.237, true),
    World(1, 1448, 6902.399, -2293.600, 589.704, true),
    World(1, 1452, 6896.070, -2287.630, 588.119),
}, 4)
-- The temple and its approach overlap other model surfaces. The measured
-- route follows the temple floor and ramp into the public portal courtyard.
AddPassageChain(catalogue.connections, "passage-temple-of-the-moon", {
    World(1, 1457, 9654.678, 2537.255, 1331.6),
    World(1, 1457, 9688.267, 2529.333, 1336.798, true),
    World(1, 1457, 9712.7, 2530.3, 1335.9, true),
    World(1, 1457, 9741.8, 2531.5, 1330.5, true),
    World(1, 1457, 9770, 2532.7, 1320.3, true),
    World(1, 1457, 9799.9, 2533.9, 1321.3, true),
    World(1, 1457, 9829.9, 2535.1, 1321.9, true),
    World(1, 1457, 9859.8, 2536.3, 1321.5, true),
    World(1, 1457, 9889.6, 2537.5, 1319.5, true),
    World(1, 1457, 9899.733, 2538.667, 1313.865, true),
    World(1, 1457, 9920, 2560, 1313.865, true),
    World(1, 1457, 9941.333, 2602.667, 1316.532, true),
    World(1, 1457, 9946.25, 2612.97, 1316.49),
}, 6)
-- The upper platform in the Valley of Spirits reaches the road by the ramp.
-- Its model overlaps several lower floors in the navigation grid.
AddPassageChain(catalogue.connections, "passage-orgrimmar-valley-of-spirits-ramp", {
    World(1, 1454, 1472.225, -4217.799, 43),
    World(1, 1454, 1483.8, -4220.8, 43.2, true),
    World(1, 1454, 1495.5, -4222.8, 43.7, true),
    World(1, 1454, 1506.9, -4219.8, 45, true),
    World(1, 1454, 1511.7, -4209.7, 40.3, true),
    World(1, 1454, 1519, -4202.7, 40.3),
}, 5)
-- Follow the stairs out of the Forlorn Cavern and the ramp out of the
-- Cleft of Shadow. The terrain grid also sees the streets over both caves.
AddPassageChain(catalogue.connections, "passage-ironforge-forlorn-cavern", {
    World(0, 1455, -4646.799, -1119.973, 502),
    World(0, 1455, -4652.8, -1117.333, 505.168, true),
    World(0, 1455, -4653.067, -1119.467, 506.235, true),
    World(0, 1455, -4645.6, -1123.733, 508.635, true),
    World(0, 1455, -4638.934, -1129.067, 508.101, true),
    World(0, 1455, -4632.267, -1134.4, 504.101, true),
    World(0, 1455, -4632, -1135.467, 501.435, true),
    World(0, 1455, -4644.267, -1178.133, 501.701, true),
    World(0, 1455, -4659.467, -1182.2, 501.701, true),
    World(0, 1455, -4705.067, -1194.4, 501.701, true),
    World(0, 1455, -4738.222, -1178.4, 502.057, true),
    World(0, 1455, -4779.645, -1165.956, 502.774, true),
    World(0, 1455, -4821.78, -1155.44, 502.21),
}, 5)
AddPassageChain(catalogue.connections, "passage-orgrimmar-cleft-of-shadow", {
    World(1, 1454, 1847.327, -4356.656, -14.8),
    World(1, 1454, 1840, -4352, -14.704, true),
    World(1, 1454, 1798.4, -4315.2, -11.237, true),
    World(1, 1454, 1797.067, -4314.133, -7.504, true),
    World(1, 1454, 1776.533, -4302.4, 6.096, true),
    World(1, 1454, 1744.8, -4296, 14.096, true),
    World(1, 1454, 1740.267, -4274.667, 20.763, true),
    World(1, 1454, 1765.333, -4233.066, 41.609, true),
    World(1, 1454, 1760.267, -4224.8, 43.742, true),
    World(1, 1454, 1714.733, -4236.4, 49.275, true),
    World(1, 1454, 1674.933, -4255.2, 53.876, true),
    World(1, 1454, 1674.133, -4269.2, 53.186, true),
    World(1, 1454, 1672.8, -4317.067, 59.429, true),
    World(1, 1454, 1676.21, -4315.29, 61.5292),
}, 5)
-- The Cathedral approach uses the bridge and its stairs above the canal.
AddPassageChain(catalogue.connections, "passage-stormwind-cathedral", {
    World(0, 1453, -8519.4, 836.793, 106.5),
    World(0, 1453, -8546.133, 819.733, 107.248, true),
    World(0, 1453, -8561.866, 821.6, 106.715, true),
    World(0, 1453, -8566.133, 811.2, 106.982, true),
    World(0, 1453, -8582.133, 804.533, 106.715, true),
    World(0, 1453, -8623.533, 775.534, 100.515, true),
    World(0, 1453, -8661.333, 746.667, 96.848, true),
    World(0, 1453, -8697.6, 720.267, 97.382, true),
    World(0, 1453, -8704, 725.333, 97.115, true),
    World(0, 1453, -8711.732, 726.4, 97.648, true),
    World(0, 1453, -8713.066, 726.4, 100.315, true),
    World(0, 1453, -8739.732, 711.2, 98.982, true),
    World(0, 1453, -8771.199, 668.8, 103.515, true),
    World(0, 1453, -8764.266, 618.667, 98.982, true),
    World(0, 1453, -8789.066, 592.8, 97.382, true),
    World(0, 1453, -8824.932, 550.8, 95.915, true),
    World(0, 1453, -8849.066, 528.267, 106.448, true),
    World(0, 1453, -8855.732, 534.133, 106.448, true),
    World(0, 1453, -8863.466, 532.533, 106.982, true),
    World(0, 1453, -8853.333, 512, 109.648, true),
    World(0, 1453, -8832.77, 478.62, 109.62),
}, 5)
-- The gate ramp connects the lower city passage to the mountain road.
-- Keep the bends private, since the same XY also covers the roof.
AddPassageChain(catalogue.connections, "passage-ironforge-city-gate", {
    World(0, 1455, -4980, -881, 501.66),
    World(0, 1455, -4987, -874, 496.98, true),
    World(0, 1455, -4988, -870, 496.98, true),
    World(0, 1455, -5003, -854, 497.04, true),
    World(0, 1455, -5004, -852, 497.05, true),
    World(0, 1455, -5017, -838, 496.98, true),
    World(0, 1455, -5022, -833, 496.71, true),
    World(0, 1426, -5026, -828, 495.3),
}, 3, nil, "ironforge-city-gate")
-- The tram's arrival and departure triggers sit at different points on
-- the Forge approach. Give both directions a verified link to the city.
AddPassageChain(catalogue.connections, "passage-ironforge-tram-approach", {
    World(0, 1455, -4840.26, -1330.46, 502, true),
    World(0, 1455, -4829.867, -1288.267, 501.985),
    World(0, 1455, -4800, -1280, 501.968, true),
    World(0, 1455, -4748.533, -1265.6, 501.701, true),
    World(0, 1455, -4743.333, -1252.133, 501.701, true),
    World(0, 1455, -4727.733, -1211.733, 501.701, true),
    World(0, 1455, -4752, -1173.333, 502.235, true),
    World(0, 1455, -4779.645, -1165.956, 502.774, true),
    World(0, 1455, -4821.78, -1155.44, 502.21),
}, 5, nil, tramGroup)
AddPassageChain(catalogue.connections, "passage-ironforge-tram-arrival-approach", {
    World(0, 1455, -4839.51, -1317.74, 501.868),
    World(0, 1455, -4829.867, -1288.267, 501.985),
}, 5, nil, tramGroup)
-- The ramp from the canal to the bridge is missing from the walking grid.
-- Keep its turns on the measured surface and connect only at each end.
-- Follow the streets and bridge from the gate into the city.
local stormwindCityStreet = World(0, 1453, -8824.274734375, 665.6488334274236, 97.5)
stormwindCityStreet.indoors = false
AddPassageChain(catalogue.connections, "passage-stormwind-gate-city-streets", {
    stormwindGate,
    World(0, 1453, -9039.732, 465.867, 94.715, true),
    World(0, 1453, -9023.466, 478.933, 96.582, true),
    World(0, 1453, -9002.666, 493.067, 97.115, true),
    World(0, 1453, -8988.532, 506.667, 97.115, true),
    World(0, 1453, -8987.199, 506.933, 96.848, true),
    World(0, 1453, -8980.266, 512, 100.848, true),
    World(0, 1453, -8971.199, 523.2, 97.115, true),
    World(0, 1453, -8961.866, 556.267, 93.915, true),
    World(0, 1453, -8949.333, 555.733, 95.515, true),
    World(0, 1453, -8938.666, 554.667, 94.715, true),
    World(0, 1453, -8928.8, 550.933, 95.782, true),
    World(0, 1453, -8917.333, 554.667, 94.182, true),
    World(0, 1453, -8898.399, 572, 92.848, true),
    World(0, 1453, -8859.466, 608.8, 93.115, true),
    World(0, 1453, -8858.933, 612.267, 94.448, true),
    World(0, 1453, -8853.333, 618.667, 96.048, true),
    World(0, 1453, -8831.999, 640, 94.715, true),
    World(0, 1453, -8809.066, 653.6, 96.315, true),
    World(0, 1453, -8807.466, 659.2, 96.315, true),
    stormwindCityStreet,
}, 3)

AddPassageChain(catalogue.connections, "passage-stormwind-canal-bridge-ramp", {
    World(0, 1453, -8722.917, 568.750, 95.731),
    World(0, 1453, -8725.333, 554.667, 95.515, true),
    World(0, 1453, -8727.466, 572.267, 97.648, true),
    World(0, 1453, -8737.066, 579.733, 97.915, true),
    World(0, 1453, -8765.600, 608.800, 97.382, true),
    World(0, 1453, -8764.266, 618.667, 98.982, true),
    World(0, 1453, -8762.399, 635.733, 103.515),
}, 4, nil, tramGroup)

-- The Sanctum portal lands at the top of the tower's spiral stairs. Connect
-- that landing to the street using the stairs and ramp from the 71139 terrain.
AddPassageChain(catalogue.connections, "passage-stormwind-wizards-sanctum-ramp", {
    World(0, 1453, -9014.94, 873.326, 148.616),
    World(0, 1453, -9012, 870, 148.402, true),
    World(0, 1453, -9010, 868.5, 146.759, true),
    World(0, 1453, -9008, 867.5, 145.258, true),
    World(0, 1453, -9006, 868, 143.969, true),
    World(0, 1453, -9004, 870, 141.983, true),
    World(0, 1453, -9003.5, 872, 140.601, true),
    World(0, 1453, -9004, 874, 139.197, true),
    World(0, 1453, -9005.5, 876, 137.463, true),
    World(0, 1453, -9008.5, 876.5, 135.495, true),
    World(0, 1453, -9010.5, 874.5, 133.553, true),
    World(0, 1453, -9011.5, 872.5, 131.855, true),
    World(0, 1453, -9011, 870.5, 130.236, true),
    World(0, 1453, -9010, 869.5, 129.692, true),
    World(0, 1453, -9004, 866, 129.692, true),
    World(0, 1453, -8999.5, 862.5, 129.411, true),
    World(0, 1453, -8996.5, 862.5, 128.496, true),
    World(0, 1453, -8996, 862.5, 128.509, true),
    World(0, 1453, -8993, 862, 126.955, true),
    World(0, 1453, -8989.5, 862.5, 125.682, true),
    World(0, 1453, -8986.5, 865, 124.334, true),
    World(0, 1453, -8983.5, 869.5, 122.659, true),
    World(0, 1453, -8984, 875.5, 120.919, true),
    World(0, 1453, -8986, 880, 119.573, true),
    World(0, 1453, -8990.5, 884.5, 118.079, true),
    World(0, 1453, -8998.5, 887.5, 116.228, true),
    World(0, 1453, -9006, 886, 114.705, true),
    World(0, 1453, -9012, 880.5, 112.981, true),
    World(0, 1453, -9013.5, 878.5, 112.46, true),
    World(0, 1453, -9015, 872.5, 111.22, true),
    World(0, 1453, -9014, 865, 109.678, true),
    World(0, 1453, -9014, 864.5, 109.374, true),
    World(0, 1453, -9011.5, 850.5, 106.165, true),
    World(0, 1453, -9008.89, 845.37, 105.84),
}, 1.5)

-- The bridge and ramp from Spirit Rise cross terrain below the same XY.
-- The path rejoins the regular terrain graph at the foot of the tower.
AddPassageChain(catalogue.connections, "passage-thunder-bluff-spirit-rise", {
    World(1, 1456, -1000.3, 211.892, 136.2),
    World(1, 1456, -1012.5, 201.7, 136.6, true),
    World(1, 1456, -1024.9, 191.6, 136.4, true),
    World(1, 1456, -1038.4, 183.8, 139.6, true),
    World(1, 1456, -1050.3, 173.8, 138.9, true),
    World(1, 1456, -1062.3, 163.3, 139.6, true),
    World(1, 1456, -1074.3, 152.7, 140.1, true),
    World(1, 1456, -1085.4, 142.7, 143.9, true),
    World(1, 1456, -1096.9, 132.4, 147.4, true),
    World(1, 1456, -1107.8, 122.5, 152.6, true),
    World(1, 1456, -1111, 108.3, 152.1, true),
    World(1, 1456, -1119.7, 96.7, 148, true),
    World(1, 1456, -1124.3, 82.4, 143.6, true),
    World(1, 1456, -1126.3, 67.2, 143, true),
    World(1, 1456, -1139.5, 58.5, 144.9, true),
    World(1, 1456, -1152.7, 49.7, 145.1),
}, 5)
AddPassageChain(catalogue.connections, "passage-darkwhisper-gorge-hyjal", {
    World(1, 1452, 4802.083, -3967.812, 1020.261),
    World(1, 2482, 4802.083, -3965.521, 1020.408),
}, 6)
AddPassageChain(catalogue.connections, "passage-valley-of-bones-north", {
    World(1, 1443, -1965.521, 1352.084, 63.629),
    World(1, 2652, -1967.812, 1352.084, 63.632),
}, 6)
AddPassageChain(catalogue.connections, "passage-valley-of-bones-west", {
    World(1, 1443, -2165.521, 1547.917, 75.662),
    World(1, 2652, -2167.812, 1547.917, 75.852),
}, 6)
AddPassageChain(catalogue.connections, "passage-bristleback-retreat-mulgore", {
    World(1, 1412, -2193.749, 398.854, 186.600),
    World(1, 2652, -2193.749, 401.147, 186.611),
}, 6)
AddPassageChain(catalogue.connections, "passage-bristle-hills-burning-steppes", {
    World(0, 1428, -8565.521, -2793.749, 252.328),
    World(0, 2548, -8567.812, -2793.749, 252.234),
}, 6)

-- These platform corridors are inside an instance without a terrain pack.
-- Keep them usable even when the exterior walking legs require terrain proof.
AddPassageChain(
    catalogue.connections,
    "passage-deeprun-tram-stormwind-platform",
    { stormwindExit, stormwindStation, stormwindArrival, stormwindBoarding },
    8, nil, tramGroup
)
AddPassageChain(
    catalogue.connections,
    "passage-deeprun-tram-ironforge-platform",
    { ironforgeExit, ironforgeStation, ironforgeBoarding },
    8, nil, tramGroup
)

AddPassageChain(catalogue.connections, "passage-undercity-gate", undercityApproach, 8)
AddPassageChain(catalogue.connections, "passage-undercity-sewer", undercitySewer, 3)
-- Outside the sewer, reach the courtyard by the road through the ruins.
AddPassageChain(catalogue.connections, "passage-undercity-sewer-to-ruins", {
    undercitySewer[1],
    World(0, 1420, 1642.667, 640, 26.892, true),
    World(0, 1420, 1619.2, 654.667, 37.025, true),
    World(0, 1420, 1609.333, 661.333, 42.625, true),
    World(0, 1420, 1602.4, 670.133, 47.159, true),
    World(0, 1420, 1600, 676.267, 49.025, true),
    World(0, 1420, 1600, 691.733, 54.625, true),
    World(0, 1420, 1605.333, 716.8, 65.825, true),
    World(0, 1420, 1613.333, 720.8, 69.292, true),
    World(0, 1420, 1625.6, 724.533, 74.892, true),
    World(0, 1420, 1636.533, 726.933, 77.825, true),
    World(0, 1420, 1652, 725.333, 81.559, true),
    World(0, 1420, 1687.733, 717.067, 74.359, true),
    World(0, 1420, 1706.667, 704, 62.359, true),
    World(0, 1420, 1728, 682.667, 49.025, true),
    World(0, 1420, 1749.333, 618.667, 37.025, true),
    World(0, 1420, 1793.867, 573.6, 42.625, true),
    World(0, 1420, 1813.333, 533.333, 34.892, true),
    World(0, 1420, 1834.667, 490.667, 35.959, true),
    World(0, 1420, 1850.133, 488, 34.625, true),
    World(0, 1420, 1862.933, 475.2, 35.159, true),
    World(0, 1420, 1862.933, 469.333, 38.092, true),
    World(0, 1420, 1864.8, 456.8, 39.159, true),
    World(0, 1420, 1866.933, 456, 37.292, true),
    World(0, 1420, 1868.267, 453.067, 37.025, true),
    World(0, 1420, 1867.2, 384, 53.025, true),
    World(0, 1420, 1862.133, 362.667, 61.559, true),
    World(0, 1420, 1861.6, 362.133, 63.959, true),
    World(0, 1420, 1861.067, 342.667, 61.825, true),
    World(0, 1420, 1861.067, 340.8, 63.692, true),
    World(0, 1420, 1861.333, 338.667, 63.692, true),
    World(0, 1420, 1870.933, 332, 61.292, true),
    World(0, 1420, 1874.667, 308.267, 61.559, true),
    World(0, 1420, 1867.2, 291.467, 61.825, true),
    World(0, 1420, 1867.2, 282.667, 63.425, true),
    World(0, 1420, 1868, 254.133, 63.692, true),
    World(0, 1420, 1874.667, 250.667, 61.559, true),
    World(0, 1420, 1876.267, 243.2, 62.359, true),
    World(0, 1420, 1860, 230.4, 63.425, true),
    World(0, 1420, 1856.8, 230.133, 62.892, true),
    World(0, 1420, 1851.2, 234.4, 62.359, true),
    World(0, 1420, 1817.333, 234.133, 60.759, true),
    World(0, 1420, 1809.067, 232.533, 62.625, true),
    World(0, 1420, 1801.6, 232.533, 62.625, true),
    World(0, 1420, 1792, 234.667, 60.759, true),
    undercityApproach[3],
}, 3)

AddPassageChain(catalogue.connections, "passage-undercity-south-approach", undercitySouthRamp, 3)
for _, lift in ipairs(undercityLifts) do
    local side, upper, lower = lift[1], lift[2], lift[3]
    local approach = { undercityApproach[#undercityApproach], upper }
    if side == "south" then table.insert(approach, 2, World(0, 1420, 1586.4, 241.6, 60.29, true)) end
    AddPassageChain(
        catalogue.connections,
        "passage-undercity-" .. side .. "-lift",
        approach,
        8
    )
    catalogue.connections[#catalogue.connections + 1] =
        Lift("elevator-undercity-" .. side .. "-surface-to-city", upper, lower, 13)
end

LibStub("LibAPRNavigation-1.0"):RegisterData("forever", "passages", catalogue, 45)
