-- Declarative travel data. Names are resolved through the game client.
-- The two halls overlap along this flat stretch. Its lower floor can only
-- be followed from the independently identifiable foot of the stairs.
local lowerGallery = {x1 = 1477, y1 = -4479, x2 = 1462.75, y2 = -4482, radius = 2.25}
-- Icecrown Citadel (UiMapGroup 394). The upper Acherus floor lies entirely
-- within the lower floor's footprint. The Frozen Throne is separate.
local lowerAcherus = { instanceID = 2147, mapID = 1681,
    minX = -873.5, maxX = -480.5, minY = 1973.75, maxY = 2563.25 }
local upperAcherus = { instanceID = 2147, mapID = 1682, observedOnly = true,
    minX = -863.5, maxX = -570.5, minY = 1988.75, maxY = 2428.25 }
local lowerCitadel = { instanceID = 2147, mapID = 1359,
    minX = -764.8400268554688, maxX = 138.8070068359375, minY = 1384.3297119140625, maxY = 2739.80029296875 }
local frozenThrone = { instanceID = 2147, mapID = 1360,
    minX = 410.2919921875, maxX = 605.7990112304688, minY = -2271.550048828125, maxY = -1978.2900390625 }
local function PortalRoomFloor(x1, y1, x2, y2, z, continuation)
    return {areaID = 11386, instanceID = 1, indoors = true, useMinimap = true,
        minX = x1, minY = y1, maxX = x2, maxY = y2, z = z, continuation = continuation}
end

LibStub("LibAPRNavigation-1.0"):RegisterData("retail", "geography", {
    config = {
        -- Scenario areas without a dedicated UiMapAssignment retain exterior
        -- art. Only part of the Nexus Vault lacks a map; The Beyond has one.
        UnmappedInstances = {
            [1539] = true, -- Tirisfal artifact acquisition
            [1583] = true, -- The Nexus Vault
            [1616] = true, -- Faronaar
            [2713] = true, -- The Burrows
        },
        TransportDestinations = {
            tram = {
                { instanceID = 369, x = 69.22769927979, y = 10.39319992065, radius = 150, mapID = 87 },
                { instanceID = 369, x = 45.09560012817, y = 2490.5200195312, radius = 150, mapID = 84 },
            },
        },
        -- These phased garrisons use Draenor's world coordinates, as in HBD's
        -- verified instance overrides. Keep ordinary dungeons/worlds separate.
        WorldInstanceOverrides = {
            [1152] = 1116,
            [1330] = 1116,
            [1153] = 1116,
            [1154] = 1116,
            [1158] = 1116,
            [1331] = 1116,
            [1159] = 1116,
            [1160] = 1116,
        },
        GarrisonPhases = {
            world = 1116,
            garrisonType = 2,
            Alliance = { mapID = 582, levels = { 1158, 1331, 1159 } },
            Horde = { mapID = 590, levels = { 1152, 1330, 1153 } },
        },
        HousingMaps = { [2351] = true, [2352] = true, [2401] = true, [2402] = true },
        -- Client 12.1.7.71423. UiMapAssignment and WMOAreaTable distinguish
        -- some rooms by AreaTable ID or by the name of their map group member.
        -- Resolve all labels on the live client. The rows are keyed by parent.
        SubmapAreaIDs = {
            [7] = { [818] = 8 },
            [18] = { [5511] = 19 },
            [27] = { [135] = 470, [5495] = 30 },
            [37] = { [34] = 426, [54] = 40 },
            [52] = { [113] = 53 },
            [388] = { [6311] = 389 },
            [390] = { [6495] = 395, [6496] = 395, [6497] = 395, [6503] = 395, [8620] = 392 },
            [525] = { [6939] = 527, [7209] = 526 },
            [550] = { [7203] = 553, [7204] = 553, [7267] = 552 },
            [650] = { [7806] = 657, [8096] = 658 },
            [864] = { [9585] = 1009, [9586] = 1009 },
            [1543] = { [13439] = 1823 },
            [2024] = { [13933] = 2132 },
            [2118] = { [13806] = 2109, [13809] = 2110 },
            [2151] = { [14535] = 2101, [14586] = 2101 },
            [2424] = { [17068] = 2649 },
        },
        SubmapGroups = {
            [36] = { [34] = 140 },
            [390] = { [392] = 192, [394] = 193 },
            [525] = { [528] = 217, [529] = 217, [532] = 221 },
            [619] = { [647] = 228, [648] = 228 },
            [1165] = { [1164] = 386 },
        },
        -- These map titles also occur in another room in the same area.
        -- They need independent evidence even when sibling map titles differ.
        SharedSubmapNames = {
            [2] = true, [5] = true, [381] = true, [536] = true, [537] = true,
            [540] = true, [541] = true, [660] = true, [682] = true, [686] = true,
            [687] = true, [688] = true, [689] = true, [690] = true, [1651] = true,
            [1652] = true, [1713] = true, [1714] = true, [1816] = true, [1819] = true,
            [1829] = true, [2006] = true, [2007] = true, [2028] = true, [2066] = true,
            [2100] = true, [2101] = true, [2110] = true, [2154] = true, [2253] = true,
            [2254] = true, [2583] = true, [2637] = true, [2638] = true, [2642] = true,
            [2643] = true, [2644] = true,
        },
        -- Both halls share the same area name. Only these portions of the
        -- stairs and corridor have one indoor floor in the client geometry.
        ObservedAreaFloors = {
            [85] = {
                -- The coarse grid includes the ceiling here. The 12.1.7.71423
                -- collision mesh has only the lower landing inside this strip.
                PortalRoomFloor(1476.16, -4480.85, 1478.75, -4477, -2.95, lowerGallery),
                PortalRoomFloor(1477, -4482, 1482, -4477, -2.95, lowerGallery),
                PortalRoomFloor(1476, -4473.75, 1478.75, -4470.25, -2),
                PortalRoomFloor(1475.75, -4470.5, 1478.75, -4467.5, 0),
                PortalRoomFloor(1475.5, -4469, 1480.75, -4466.25, 1),
                PortalRoomFloor(1475, -4466.25, 1480, -4463.5, 3),
                PortalRoomFloor(1475, -4465, 1480, -4462.25, 4),
                PortalRoomFloor(1473.25, -4459, 1479.75, -4454.75, 5.84),
                PortalRoomFloor(1461.5, -4522.75, 1470, -4516.75, 19.5),
                PortalRoomFloor(1435.5, -4443.25, 1437.5, -4441.25, 23),
                -- The corridor beyond the hall belongs to the city itself.
                {areaID = 1637, instanceID = 1, indoors = true, useZone = true,
                    minX = 1443.5, minY = -4428, maxX = 1453, maxY = -4425.5, z = 25.5},
            },
        },
        -- UiMapAssignment.Region Z bounds, client 12.1.7.71423. Keep the
        -- outer bounds of all assignments on a single world. A limit can
        -- exclude a floor, never supply the player's exact standing height.
        -- { world, minimum, maximum }
        MapHeightBounds = {
            [150] = {603, 250, 1000000}, [152] = {603, 0, 1000000}, [171] = {650, 200, 1000000},
            [173] = {649, 0, 1000000}, [182] = {654, 138, 1000000}, [183] = {632, 0, 1000000},
            [186] = {631, 0, 1000000}, [188] = {631, 525, 1000000}, [189] = {631, 202, 1000000},
            [190] = {631, 325, 1000000}, [191] = {631, 375, 1000000}, [192] = {631, 0, 1000000},
            [193] = {631, 0, 1000000}, [263] = {545, -28, 1000000}, [283] = {645, 0, 1000000},
            [293] = {670, 0, 1000000}, [322] = {643, 0, 1000000}, [323] = {643, 0, 1000000},
            [324] = {725, 0, 1000000}, [354] = {532, 105, 1000000}, [357] = {532, 140, 1000000},
            [372] = {870, 198, 1000000}, [383] = {870, 628, 1000000}, [438] = {962, 410, 1000000},
            [546] = {1116, -20, 1000000}, [548] = {1116, 190, 1000000}, [559] = {1136, -50, 1000000},
            [560] = {1136, 10, 1000000}, [607] = {1208, 26, 1000000}, [637] = {1220, 475, 1000000},
            [644] = {1220, 2, 1000000}, [675] = {1481, 116, 1000000}, [740] = {1607, 74, 1000000},
            [742] = {1600, 0, 1000000}, [792] = {1625, 187, 1000000}, [813] = {1651, 105, 1000000},
            [816] = {1651, 140, 1000000}, [831] = {1669, 750, 1000000}, [883] = {1669, 45, 1000000},
            [886] = {1669, -90, 1000000}, [893] = {1750, 140, 1000000}, [919] = {1712, 55, 1000000},
            [934] = {1763, 0, 1000000}, [940] = {1860, 750, 1000000}, [998] = {1760, -1000000, 10},
            [1018] = {1862, -1000000, 208}, [1031] = {0, 138, 1000000}, [1172] = {1643, 33, 1000000},
            [1179] = {1643, 7, 1000000}, [1185] = {1643, 63, 1000000}, [2074] = {2515, 470, 1000000},
            [2094] = {2521, 300, 1000000}, [2095] = {2521, -1000000, 300}, [2121] = {2522, 484, 1000000},
            [2123] = {2522, 408, 1000000}, [2213] = {2601, -1252, 5000}, [2216] = {2601, -3000, -1252},
            [2256] = {2601, -1000000, -1360}, [2270] = {2601, -1252, 5000}, [2291] = {2657, -1000000, -1284},
            [2296] = {2657, -982, 1000000}, [2433] = {2813, -25, 50}, [2434] = {2813, 51, 1000000},
            [2465] = {2810, -329, 1000000}, [2466] = {2810, -1000000, -330}, [2468] = {2810, 2625, 1000000},
            [2469] = {2810, 2525, 1000000}, [2493] = {2805, 120, 1000000}, [2496] = {2805, 120, 1000000},
            [2518] = {2811, 125, 1000000}, [2529] = {2912, -1000000, 499}, [2530] = {2912, 1100, 1215},
            [2557] = {1220, 336, 816.349975586}, [2558] = {1220, 311.940002441, 336}, [2589] = {2993, -67, -38.5},
            [2599] = {3047, -1000000, 150}, [2622] = {3047, -1000000, 150},
        },
        -- Alternate map art/ancestry for the same physical areas in the client.
        -- Keep their own projections, but share the canonical access rules.
        AccessMapAliases = {
            -- Alternate continent maps. UiMapAssignment gives these zones
            -- the same world, area and bounds as their native counterparts.
            -- Broken Isles, Zandalar and Kul Tiras
            [1187] = 630, [1188] = 641, [1189] = 650, [1190] = 634, [1191] = 680, [1192] = 646,
            [1193] = 862, [1194] = 863, [1195] = 864, [1196] = 895, [1197] = 896, [1198] = 942,
            -- Eastern Kingdoms
            [1244] = 14, [1245] = 15, [1246] = 17, [1247] = 18, [1248] = 21, [1249] = 22,
            [1250] = 23, [1251] = 25, [1252] = 26, [1253] = 27, [1254] = 32, [1255] = 36,
            [1256] = 37, [1257] = 42, [1258] = 47, [1259] = 48, [1260] = 49, [1261] = 51,
            [1262] = 52, [1263] = 56, [1264] = 84, [1265] = 87, [1266] = 90, [1267] = 94,
            [1268] = 95, [1269] = 110, [1270] = 122, [1271] = 179, [1272] = 203, [1273] = 217,
            [1274] = 224, [1275] = 241, [1276] = 244, [1277] = 245,
            -- Kalimdor
            [1305] = 1, [1306] = 7, [1307] = 10, [1308] = 57, [1309] = 62, [1310] = 63,
            [1311] = 64, [1312] = 65, [1313] = 66, [1314] = 69, [1315] = 70, [1316] = 71,
            [1317] = 76, [1318] = 77, [1319] = 78, [1320] = 80, [1321] = 81, [1322] = 83,
            [1323] = 88, [1324] = 89, [1325] = 97, [1326] = 103, [1327] = 106, [1328] = 198,
            [1329] = 199, [1330] = 249, [1331] = 775,
            -- Northrend
            [1396] = 114, [1397] = 115, [1398] = 116, [1399] = 117, [1400] = 118, [1401] = 119,
            [1402] = 120, [1403] = 121, [1404] = 123, [1405] = 127, [1406] = 170,
            -- Shadowlands campaign maps share the area's world, AreaID and
            -- footprint in UiMapAssignment. Separate scenario worlds do not.
            [1569] = 1533, -- Bastion
            [1734] = 1525, -- Revendreth
            [1738] = 1525,
            [1739] = 1565, -- Ardenweald
            [1740] = 1565,
            [1741] = 1536, -- Maldraxxus
            [1742] = 1525,
            [1813] = 1533,
            [1814] = 1536,
            -- Same area and world, but the standalone map uses its own projection.
            [1643] = 1565, -- Ardenweald
            -- Dragon Isles
            [2127] = 2022, [2128] = 2024, [2129] = 2023, [2130] = 2025, [2134] = 2112,
            [2175] = 2133, -- Zaralek Cavern
            [2241] = 2200, -- Emerald Dream
            [2268] = 2239, -- Amirdrassil
            [2270] = 2213, -- City of Threads (alternate Khaz Algar map)
            [2271] = 2248, -- Isle of Dorn
            [2272] = 2214, -- The Ringing Deeps
            [2273] = 2215, -- Hallowfall
            [2374] = 2346, -- Undermine
            [2398] = 2371, -- K'aresh
            -- Housing shares the same world and area, with separate projections.
            [2401] = 2352, -- Founder's Point
            [2402] = 2351, -- Razorwind Shores
            [2479] = 2405, -- Voidstorm
            [2480] = 2413, -- Harandar
            [2567] = 2395, [2568] = 2437, [2569] = 2424, -- Quel'Thalas
        },
        -- A parent or outdoor map can still be visible on entry. Only the
        -- observed instance and its UiMapAssignment bounds identify the phase.
        MapRemaps = {
            [23] = {
                { instanceID = 609, mapID = 124,
                    minX = 979.1666259765625, maxX = 3087.5, minY = -7210.41650390625, maxY = -4047.91650390625 },
            },
            -- Azshara scenario
            [76] = {
                { instanceID = 1515, mapID = 697,
                    minX = 1704.1700439453125, maxX = 5381.25, minY = -8887.5, maxY = -3372.919921875 },
            },
            [114] = {
                { instanceID = 1583, mapID = 736,
                    minX = 3626.820068359375, maxX = 4361.009765625, minY = 6656.60791015625, maxY = 7757.89208984375 },
            },
            [118] = {
                lowerAcherus, upperAcherus, lowerCitadel, frozenThrone,
                { instanceID = 2297, mapID = 1602,
                    minX = 410.2919921875, maxX = 605.7990112304688, minY = -2271.55029296875, maxY = -1978.289794921875 },
                { instanceID = 1480, mapID = 700,
                    minX = 4002.40673828125, maxX = 4768.2333984375, minY = 2216.06005859375, maxY = 3364.800048828125 },
            },
            -- Helheim, Stormheim and Helmouth Shallows have distinct scenario worlds.
            [634] = {
                { instanceID = 1463, mapID = 649,
                    minX = -66.66600036621094, maxX = 706.25, minY = -41.66600036621094, maxY = 1116.6700439453125 },
                { instanceID = 1495, mapID = 696,
                    minX = 4443.75, maxX = 5193.75, minY = -354.166015625, maxY = 770.8330078125 },
                { instanceID = 1511, mapID = 694,
                    minX = 1308.3299560546875, maxX = 5177.080078125, minY = -768.75, maxY = 5033.330078125 },
            },
            -- Vault of the Wardens floors overlap in the same world.
            [672] = {
                { instanceID = 1468, mapID = 677, observedOnly = true,
                    minX = 3893.749755859375, maxX = 4575.00048828125, minY = -809.375, maxY = 212.50100708007812 },
                { instanceID = 1468, mapID = 678, observedOnly = true,
                    minX = 4094.989990234375, maxX = 4782.330078125, minY = -1000.3800048828125, maxY = 30.630399703979492 },
                { instanceID = 1468, mapID = 679, observedOnly = true,
                    minX = 4083.330078125, maxX = 4535, minY = -963.75244140625, maxY = -286.24755859375 },
            },
            -- The Broken Isles projection assigned to the artifact scenario.
            [680] = {
                { instanceID = 1498, mapID = 619,
                    minX = -533.2999877929688, maxX = 2133.300048828125, minY = 3733.300048828125, maxY = 5866.7001953125 },
            },
            -- The outdoor Tol Dagor map covers both interior floors.
            [895] = {
                { instanceID = 2134, mapID = 1349,
                    minX = -118.75, maxX = 364.5840148925781, minY = -3097.919921875, maxY = -2372.919921875 },
                { instanceID = 2134, mapID = 1350, observedOnly = true,
                    minX = 55, maxX = 225, minY = -2817.5, maxY = -2562.5 },
                { instanceID = 2134, mapID = 1351, observedOnly = true,
                    minX = 72.98938751220703, maxX = 247.7628173828125, minY = -2817.340087890625, maxY = -2555.179931640625 },
            },
            [1359] = { frozenThrone },
            [1360] = { lowerAcherus, upperAcherus, lowerCitadel },
            [1543] = {
                { instanceID = 2364, mapID = 1648,
                    minX = 2972.919921875, maxX = 5733.330078125, minY = 4527.080078125, maxY = 8666.669921875 },
                { instanceID = 2456, mapID = 1960,
                    minX = 2972.919921875, maxX = 5733.330078125, minY = 4527.080078125, maxY = 8666.669921875 },
            },
            [1681] = { frozenThrone },
            [1682] = { frozenThrone },
        },
        ContinentMapOverrides = { [2509] = 13, [2537] = 13 },
        LocalRegions = {
            [85] = {
                -- The lower portal room extends under the entrance hall.
                -- Its stairs are represented by explicit passage endpoints.
                {
                    key = "orgrimmar-lower-portal-room",
                    bounds = { instanceID = 1, minX = 1404, maxX = 1485, minY = -4530, maxY = -4453,
                        minZ = -10, maxZ = 17 },
                },
            },
        },
        -- Permanent whole-map restrictions. Phased maps keep their own IDs.
        -- IsolatedAreas separately describes entrances that still constrain flight.
        GroundOnlyAreas = {
            [90] = true,
            [94] = true, -- Eversong Woods (Burning Crusade)
            [95] = true, -- Ghostlands
            [97] = true, -- Azuremyst Isle
            [103] = true, -- The Exodar
            [106] = true, -- Bloodmyst Isle
            [110] = true, -- Silvermoon City (Burning Crusade)
            [122] = true, -- Isle of Quel'Danas (Burning Crusade)
            [244] = true, -- Tol Barad
            [245] = true, -- Tol Barad Peninsula
            [338] = true, -- Molten Front
            [407] = true,
            [504] = true, -- Isle of Thunder
            [507] = true, -- Isle of Giants
            [554] = true, -- Timeless Isle
            [695] = true, -- Skyhold
            [709] = true, -- The Wandering Isle (monk order hall)
            [717] = true, -- Dreadscar Rift
            [718] = true, -- Dreadscar Rift
            [725] = true, -- The Maelstrom (shaman order hall)
            [734] = true, -- Hall of the Guardian
            [735] = true, -- Hall of the Guardian
            [773] = true, -- Tol Barad (battle)
            [905] = true, -- Argus
            [1543] = true, -- The Maw (including Korthia)
            [1648] = true, -- The Maw
            [1670] = true,
            [1671] = true,
            [1672] = true, -- Oribos
            [1673] = true, -- Oribos
            [1960] = true, -- The Maw
            [1971] = true, -- Skyhold
            [2266] = true,
            [2346] = true,
            [2509] = true,
            [2541] = true,
            [2599] = true, -- Val
            [2600] = true, -- Naigtal
            [2622] = true, -- Val
            [2623] = true, -- Naigtal
        },
        IsolatedAreas = {
            [2] = "floor:2",
            [3] = "floor:3",
            [4] = "floor:4",
            [5] = "floor:5",
            [6] = "floor:6",
            [8] = "floor:8",
            [9] = "floor:9",
            [11] = "floor:11",
            [16] = "floor:16",
            [19] = "floor:19",
            [20] = "floor:20",
            [24] = "floor:24",
            [28] = "floor:28",
            [29] = "floor:29",
            [30] = "floor:30",
            [31] = "floor:31",
            [33] = "floor:33",
            [34] = "floor:34",
            [35] = "floor:35",
            [38] = "floor:38",
            [39] = "floor:39",
            [40] = "floor:40",
            [54] = "floor:54",
            [55] = "floor:55",
            [57] = "area:57",
            [58] = "floor:58",
            [59] = "floor:59",
            [60] = "floor:60",
            [61] = "floor:61",
            [67] = "floor:67",
            [68] = "floor:68",
            [72] = "floor:72",
            [73] = "floor:73",
            [82] = "floor:82",
            [89] = "area:57",
            [90] = "area:90",
            [94] = "area:94",
            [95] = "area:94",
            [97] = "area:97",
            [98] = "floor:98",
            [99] = "floor:99",
            [103] = "area:97",
            [106] = "area:97",
            [110] = "area:94",
            [122] = "area:122",
            [175] = "floor:175",
            [176] = "floor:176",
            [180] = "floor:180",
            [181] = "floor:181",
            [182] = "floor:182",
            [195] = "floor:195",
            [196] = "floor:196",
            [197] = "floor:197",
            [201] = "area:201",
            [203] = "area:201",
            [204] = "area:201",
            [205] = "area:201",
            [208] = "floor:208",
            [244] = "area:244",
            [245] = "area:244",
            [380] = "floor:380",
            [381] = "floor:381",
            [382] = "floor:382",
            [383] = "floor:383",
            [385] = "floor:385",
            [386] = "floor:386",
            [387] = "floor:387",
            [389] = "floor:389",
            [395] = "floor:395",
            [407] = "area:407",
            [419] = "floor:419",
            [420] = "floor:420",
            [421] = "floor:421",
            [428] = "floor:428",
            [434] = "floor:434",
            [464] = "floor:464",
            [466] = "floor:466",
            [470] = "floor:470",
            [504] = "area:504",
            [505] = "floor:505",
            [506] = "floor:506",
            [517] = "floor:517",
            [555] = "floor:555",
            [640] = "floor:640",
            [647] = "floor:647",
            [648] = "floor:648",
            [681] = "floor:681",
            [686] = "floor:686",
            [687] = "floor:687",
            [715] = "area:715",
            [833] = "floor:833",
            [1171] = "floor:1171",
            [1172] = "floor:1172",
            [1184] = "floor:1184",
            [1185] = "floor:1185",
            [1355] = "area:1355",
            [1525] = "area:1525",
            [1533] = "area:1533",
            [1536] = "area:1536",
            [1543] = "area:1543",
            [1565] = "area:1565",
            [1579] = "floor:1579",
            [1603] = "area:1565",
            [1648] = "area:1543",
            [1649] = "floor:1649",
            [1650] = "floor:1650",
            [1670] = "area:1670",
            [1671] = "area:1670",
            [1672] = "area:1670",
            [1673] = "area:1670",
            [1688] = "area:1525",
            [1689] = "area:1536",
            [1709] = "area:1565",
            [1713] = "floor:1713",
            [1714] = "floor:1714",
            [1820] = "floor:1820",
            [1821] = "floor:1821",
            [1822] = "floor:1822",
            [1823] = "floor:1823",
            [1911] = "area:1543",
            [1941] = "area:94",
            [1942] = "area:94",
            [1943] = "area:97",
            [1947] = "area:97",
            [1950] = "area:97",
            [1954] = "area:94",
            [1957] = "area:122",
            [1960] = "area:1543",
            [1961] = "area:1543",
            [1970] = "area:1970",
            [2005] = "area:1565",
            [2006] = "floor:2006",
            [2007] = "floor:2007",
            [2016] = "area:2016",
            [2027] = "floor:2027",
            [2028] = "floor:2028",
            [2029] = "floor:2029",
            [2030] = "floor:2030",
            [2031] = "floor:2031",
            [2066] = "floor:2066",
            [2100] = "floor:2100",
            [2101] = "floor:2101",
            [2102] = "floor:2102",
            [2132] = "floor:2132",
            [2133] = "area:2133",
            [2150] = "floor:2150",
            [2154] = "floor:2154",
            [2184] = "floor:2184",
            [2200] = "area:2200",
            [2253] = "floor:2253",
            [2254] = "floor:2254",
            [2266] = "area:2266",
            [2351] = "area:2351",
            [2352] = "area:2352",
            [2405] = "area:2405",
            [2413] = "area:2413",
            [2477] = "floor:2477",
            [2509] = "area:2509",
            [2522] = "floor:2522",
            [2523] = "floor:2523",
            [2526] = "floor:2526",
            [2527] = "floor:2527",
            [2541] = "area:2541",
            [2579] = "floor:2579",
            [2581] = "floor:2581",
            [2582] = "floor:2582",
            [2583] = "floor:2583",
            [2584] = "floor:2584",
            [2613] = "floor:2613",
            [2620] = "floor:2620",
            [2621] = "floor:2621",
            [2638] = "floor:2638",
            [2639] = "floor:2639",
            [2640] = "floor:2640",
            [2641] = "floor:2641",
            [2642] = "floor:2642",
            [2643] = "floor:2643",
            [2644] = "floor:2644",
            [2645] = "floor:2645",
            [2646] = "floor:2646",
            [2649] = "area:2649",
        },
        IsolatedContinents = { [2274] = true },
        MapTypeOverrides = {
            [125] = { mapType = 3 },
            -- Outdoor subzones marked as Orphans in UiMap. Keep the parent
            -- walking region, including its access rules and cave boundaries.
            [218] = { mapType = 3 }, -- Ruins of Gilneas City
            [427] = { mapType = 3 }, -- Coldridge Valley
            [750] = { mapType = 3 }, -- Thunder Totem
            [2199] = { mapType = 3 }, -- Tyrhold Reservoir
            [2262] = { mapType = 3 }, -- Traitor's Rest
            -- The phased garrison maps are Orphans with outdoor access to their parent zones.
            [582] = { mapType = 3 }, -- Lunarfall
            [590] = { mapType = 3 }, -- Frostwall
            -- Native Orphan maps, but both cities share Draenor's outdoor
            -- space. Their portal endpoints may resolve to the parent map.
            [622] = { mapType = 3 }, -- Stormshield
            [624] = { mapType = 3 }, -- Warspear
            [627] = { mapType = 3 },
            [1670] = { mapType = 3 },
            [1671] = { mapType = 3 },
            [1672] = { mapType = 3 },
            [1673] = { mapType = 3 },
            [2305] = { mapType = 3 },
            -- The Coreway minimap is a local part of the Ringing Deeps.
            [2431] = { mapType = 5 },
            [2537] = { mapType = 3 },
        },
        actionLoadingSeconds = 5,
        defaultItemCastSeconds = 10,
        defaultSpellCastSeconds = 10,
        skyridingThreshold = 10000,
        threshold = 2000,
    },
}, 47)
