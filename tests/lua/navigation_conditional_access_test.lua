-- Controlled timelines, stacked access, events and rotating neighborhood links.
local fixture = dofile("tests/lua/navigation_fixture.lua")
for _, id in ipairs({ 101, 102, 103, 104, 105, 109 }) do
    fixture.maps[id] = { mapID = id, mapType = 3, parentMapID = 13 }
end
fixture.currentMap = 101
local function point(map, x, z, private)
    return { space = "world", instanceID = 0, uiMapID = map, x = x, y = 0, z = z, noAutoconnect = private }
end
local street, top, bottom, city, remote =
    point(101, 0, 50), point(101, 10, 50, true), point(102, 10, -50), point(102, 20, -50), point(103, 100, 0)
local past = { phase = { group = "fixture", phase = "past" } }
local data = fixture:Load({
    config = {
        AccessMapAliases = { [110] = 101 },
        SharedPhaseMaps = { [101] = 101, [104] = 101 },
        IsolatedAreas = { [102] = "city", [103] = "remote" },
        PhaseGroups = {
            fixture = {
                localMaps = { [101] = "past", [104] = "present" },
                sides = { { mapID = 101, artID = 11, phase = "past" }, { mapID = 104, artID = 22, phase = "present" } },
            },
            sharedArtwork = {
                localMaps = { [102] = "past" },
                sides = { { mapID = 105, artID = 33, phase = "past" }, { mapID = 105, artID = 44, phase = "present" } },
            },
        },
        MapRequirements = { [102] = past, [109] = { phase = past.phase, faction = "Horde" }, [119] = past },
    },
    connections = {
        {
            id = "approach",
            kind = "passage",
            from = street,
            to = top,
            seconds = 2,
            bidirectional = true,
            requirements = past,
        },
        {
            id = "lift",
            kind = "elevator",
            from = top,
            to = bottom,
            seconds = 13,
            bidirectional = true,
            requirements = past,
            arrivalZTolerance = 8,
        },
        { id = "city-portal", kind = "portal", from = city, to = remote, seconds = 3 },
        {
            id = "festival",
            kind = "portal",
            from = street,
            to = remote,
            seconds = 1,
            requirements = { holiday = "festival" },
        },
        {
            id = "rotating",
            kind = "portal",
            from = street,
            to = remote,
            seconds = 1,
            requirements = { housingInitiative = { id = 7 } },
        },
    },
    unlockRoutes = {
        {
            id = "observer",
            goal = { key = "phase", value = { group = "fixture", phase = "past" } },
            steps = {
                {
                    kind = "action",
                    actionType = "phase_past",
                    npcID = 9,
                    positions = {
                        { space = "world", instanceID = 0, uiMapID = 101, x = 30, y = 0, phaseAgnostic = true },
                        { space = "world", instanceID = 7, uiMapID = 104, x = 30, y = 0, phaseAgnostic = true },
                    },
                    completeWhen = past,
                },
            },
        },
    },
})
local art = { [101] = 11, [104] = 22 }
data.env.getMapArtID = function(id) return art[id] end
local holiday, initiative = false, { isLoaded = true, initiativeID = 0 }
data.env.isHolidayActive = function() return holiday end
data.env.getHousingInitiative = function() return initiative end
assert(data:GetWorldPhase("fixture") == "past")
assert(
    data:CheckRequirements(past, { mapID = 104 }) == true,
    "A simulated departure never changes the actual player's timeline"
)
assert(not data:CanWalk(street, city), "The underground city cannot connect through the surface")
do
    local config = data:GetConfig()
    config.UnmappedInstances = { [71] = true }
    config.SharedPhaseMaps[112], config.SharedPhaseMaps[109] = 112, 112
    config.MapRequirements[112] = past
    fixture.currentMap = 105
    local inside = { instanceID = 71, x = 1, y = 2 }
    local target = { instanceID = 71, uiMapID = 112, x = 3, y = 4 }
    assert(data:CanWalk(inside, target), "Outdoor artwork cannot require a timeline change inside a mapless scenario")
    target.instanceID = 0
    assert(data:GetEndpointAccessRequirements(target) == past, "The surface remains gated")
    target.instanceID, target.uiMapID = 71, 109
    assert(data:GetEndpointAccessRequirements(target).faction == "Horde", "Combined restrictions remain intact")
    target.uiMapID = 102
    assert(data:GetEndpointAccessRequirements(target).phase.phase == "past", "Only shared artwork qualifies")
    config.SharedPhaseMaps[112], config.SharedPhaseMaps[109] = nil, nil
    config.UnmappedInstances = nil
    fixture.currentMap = 101
end

local function search(start, goal, edges)
    local job = data:CreateSearch({
        start = start,
        goal = goal,
        edges = edges,
        canWalk = function(a, b) return data:CanWalk(a, b) end,
        walkSpeed = 10,
    })
    local status, route
    repeat
        status, route = job:Step(32)
    until status ~= "planning"
    return status, route
end
local edges = data:BuildEdges({ start = street, goal = remote })
assert(#edges == 5, "Only the physical approach, lift and city portal are available")
local status, route = search(street, remote, edges)
assert(status == "ready")
local kinds = {}
for _, edge in ipairs(route.segments) do
    if edge.kind ~= "walk" then kinds[#kinds + 1] = edge.kind end
end
assert(
    table.concat(kinds, ",") == "passage,elevator,portal",
    "A city portal requires the entire mandatory access chain"
)
assert(search(city, street, edges) == "ready", "The city exit uses the lift in reverse")
assert(search(street, remote, { edges[5] }) == "no_path", "A city portal alone cannot bypass the lift")

fixture.currentMap = 104
local blocked, metadata = data:BuildEdges({ start = street, goal = remote })
assert(#blocked == 0 and #metadata.blockedEdges == 7)
assert(edges[5].canStart(city, true) == false, "A retained portal rechecks a phase change live")
assert(not data:CanWalk(bottom, city), "Walking within an absent timeline is also rejected")
local sharedObserver = point(102, 25, -50)
sharedObserver.phaseAgnostic = true
assert(not data:CanWalk(city, sharedObserver), "A remote phase cannot supply a departure to a shared observer")
fixture.currentMap = 102
assert(data:CanWalk(city, sharedObserver), "A shared observer remains reachable from the observed map")
assert(not data:CanWalk(sharedObserver, city), "A shared observer cannot open the restricted endpoint in reverse")
fixture.maps[106] = { mapID = 106, mapType = 5, parentMapID = 101 }
fixture.maps[107] = { mapID = 107, mapType = 4, parentMapID = 101 }
fixture.maps[108] = { mapID = 108, mapType = 6, parentMapID = 101 }
fixture.currentMap = 106
assert(data:GetWorldPhase("fixture") == "past", "A native child map inherits its timeline identity")
fixture.currentMap = 110
assert(data:GetWorldPhase("fixture") == "past", "An alternate map observes the same timeline")
for _, mapID in ipairs({ 107, 108 }) do
    fixture.currentMap = mapID
    assert(data:GetWorldPhase("fixture") == nil, "A separate instance does not observe its parent's timeline")
end
fixture.maps[116] = { mapID = 116, mapType = 5, parentMapID = 102 }
fixture.maps[117] = { mapID = 117, mapType = 4, parentMapID = 102 }
fixture.maps[118] = { mapID = 118, mapType = 6, parentMapID = 102 }
fixture.maps[119] = { mapID = 119, mapType = 4, parentMapID = 102 }
fixture.currentMap = 116
assert(data:GetWorldPhase("sharedArtwork") == "past", "A local cave identifies its timeline without remote artwork")
fixture.currentMap = 117
assert(data:GetWorldPhase("sharedArtwork") == nil, "A separate instance cannot infer the outdoor timeline")
assert(data:GetMapAccessRequirements(116), "A local floor inherits access from its outdoor parent")
assert(not data:GetMapAccessRequirements(117) and not data:GetMapAccessRequirements(118),
    "A separate instance does not inherit outdoor access from its presentation parent")
assert(data:GetMapAccessRequirements(119), "A separate instance still honors its own explicit gate")
fixture.currentMap = 105
assert(data:GetWorldPhase("fixture") == nil, "Two matching static map artworks do not identify the selected timeline")
art[104] = 0
assert(data:GetWorldPhase("fixture") == nil, "One matching static artwork also cannot prove a remote phase")
art[104] = 22
art[105] = 33
assert(data:GetWorldPhase("sharedArtwork") == "past")
art[105] = 44
assert(data:GetWorldPhase("sharedArtwork") == "present", "Different artworks for one shared map report its phase")
local snapshot, departure = data:CreatePlanningSnapshot()
departure.mapID = 101
assert(
    snapshot:GetWorldPhase("fixture") == nil,
    "Physical graph departure simulation cannot overwrite the native phase snapshot"
)
local getCharacter = data.env.getCharacter
fixture.currentMap = 101
data.env.getCharacter = function() return { faction = "Horde" } end
local snapshotWithoutMap = data:CreatePlanningSnapshot()
fixture.currentMap = 104
assert(snapshotWithoutMap:GetWorldPhase("fixture") == "past",
    "A snapshot falls back to the native player map when character fields are still loading")
data.env.getCharacter = function() return { faction = "Horde", mapID = 101 } end
local snapshotWithStaleMap = data:CreatePlanningSnapshot()
assert(snapshotWithStaleMap:GetWorldPhase("fixture") == "present",
    "An older character map cannot override the native player map")
data.env.getCharacter = getCharacter
local restricted = point(109, 110, 0)
local open = point(105, 115, 0)
fixture.currentMap = 101
assert(not data:CanWalk(restricted, open) and not data:CanWalk(open, restricted),
    "The wrong faction cannot walk into or plan a departure from a restricted map")
fixture.faction = "Horde"
assert(data:CanWalk(restricted, open) and data:CanWalk(open, restricted))
fixture.currentMap = 104
assert(not data:CanWalk(restricted, open) and not data:CanWalk(open, restricted),
    "A faction match cannot authorize a different phase")
fixture.faction, fixture.currentMap = "Alliance", 105
data.env.getPlayerPosition = function()
    return {
        space = "world", instanceID = fixture.currentMap == 104 and 7 or 0,
        uiMapID = fixture.currentMap, x = 10, y = 0,
    }
end
local session =
    data:CreateUnlockSession({ blockers = { { from = street, blockedRequirements = past } }, destination = remote })
local action
for _ = 1, 1000 do
    status, action = session:Step(64)
    if status ~= "planning" then break end
end
assert(
    status == "action" and action.npcID == 9 and action.target.phaseAgnostic
        and action.target.uiMapID == 101 and action.target.instanceID == 0,
    "An unobserved reversible phase uses the observer's continental approach"
)
assert(data:CanWalk(data.env.getPlayerPosition(), action.target))
fixture.currentMap = 104
status, action = session:Step(64)
assert(status == "action" and action.target.uiMapID == 104 and action.target.instanceID == 7,
    "The observed active map selects the observer in that world without proving a phase switch")
assert(data:CanWalk(data.env.getPlayerPosition(), action.target))
fixture.currentMap = 101
assert(session:Step(64) == "resume", "Only native phase evidence resumes the original journey")

holiday = true
edges = data:BuildEdges({ start = street, goal = remote })
local festival
for _, edge in ipairs(edges) do
    if edge.id:find(":festival:", 1, true) then festival = edge end
end
assert(festival and festival.canStart(street, true))
holiday = false
assert(festival.canStart(street, true) == false)
holiday = nil
assert(festival.canStart(street, true) == nil, "Missing calendar data cannot authorize an event portal")
initiative = { isLoaded = true, initiativeID = 7, neighborhoodGUID = "one", currentCycleID = 3 }
assert(data:CheckRequirements({ housingInitiative = { id = 7, neighborhoodGUID = "one", cycleID = 3 } }, {}))
assert(data:CheckRequirements({ housingInitiative = { id = 8 } }, {}) == false)
assert(data:CheckRequirements({ housingInitiative = { id = 7, cycleID = 4 } }, {}) == false)
initiative = { isLoaded = false, initiativeID = 7 }
assert(data:CheckRequirements({ housingInitiative = { id = 7 } }, {}) == nil)
for _, invalid in ipairs({ { phase = {} }, { holiday = false }, { housingInitiative = { id = -1 } } }) do
    assert(data:CheckRequirements(invalid, {}) == false)
end

-- Different artworks can project into different worlds while showing the same
-- outdoor coordinates. A map pin can route to the surface before either phase
-- is observed, while a phase-specific objective retains its requirements.
data.config.MapRequirements[101] = past
data:InvalidatePositionCache()
data.env.mapToWorld = function(mapID, x, y) return mapID == 104 and 7 or 0, x * 1000, y * 1000 end
fixture.currentMap = 105
local outside = data:NormalizeLocation(point(105, 0, 0))
local pastPin = data:ResolveMapWaypoint(101, 0.6, 0)
local presentPin = data:ResolveMapWaypoint(104, 0.6, 0)
assert(not data:CanWalk(outside, pastPin) and not data:CanWalk(outside, presentPin))

function APR:NewModule() return {} end
dofile("APR-Core/features/navigation/Constants.lua")
assert(loadfile("APR-Core/features/navigation/Navigation.lua"))()
local nav = APR.navigation
nav.Cancel, nav.ForceRefresh, nav.Update = function() end, function() end, function() end
APR.settings = { profile = { enableAddon = true } }
dofile("APR-Core/features/navigation/Services.lua")
assert(APR.Services:StartWaypoint(presentPin))
local surface = APR.Services:GetStep().target
assert(surface.instanceID == 0 and surface.uiMapID == 104 and surface.x == pastPin.x and surface.y == pastPin.y)
assert(presentPin.instanceID == 7 and presentPin.phaseAgnostic == nil, "Normalizing a pin preserves the original projection")
assert(data:CanWalk(outside, data:NormalizePhaseWaypoint(pastPin)) and data:CanWalk(outside, surface))
assert(search(outside, surface, {}) == "ready", "An unobserved shared phase still permits direct travel")
assert(data:NormalizePhaseWaypoint(city) == nil and not data:CanWalk(outside, city), "City access remains phased")
APRNavigationCharacterSettings.waypoint.target = presentPin
APR.Services.active, APR.Services.waypointRestored = nil, false
assert(APR.Services:RestoreWaypoint())
assert(APR.Services:GetStep().target.instanceID == 0, "Restored pins also use the shared outdoor world")
presentPin.indoors = true
assert(data:NormalizePhaseWaypoint(presentPin) == nil, "Outdoor map equivalence cannot grant access to an indoor target")

local reached = nav._helpers.TargetMapReached
local outdoorArrival = data:NormalizeLocation(point(101, surface.x, 0))
assert(reached(outdoorArrival, surface), "Arrival accepts either observed artwork of the shared outdoor surface")
assert(not reached(outdoorArrival, presentPin), "A phase-specific target requires its own observed map")
outdoorArrival.instanceID = 7
assert(not reached(outdoorArrival, surface), "An alternate artwork does not prove arrival from another world")

-- A portal can land on the outdoor version of a world also used by a
-- scenario. Only the native map and live outdoor observations establish
-- which coordinate space the player is in.
dofile("APR-Core/utils/NavigationZones.lua")
function APR:IsValidMapID(id) return fixture.maps[id] ~= nil end
local kind, indoors, instance = "none", false, 7
function GetInstanceInfo() return "Fixture", kind, nil, nil, nil, nil, nil, instance end
function IsIndoors() return indoors end
fixture.currentMap, fixture.player = 104, {x = 100, y = 0, z = 12, instanceID = 7}
data.config.MapRequirements[104] = { phase = { group = "fixture", phase = "present" } }
data:InvalidatePositionCache()
local nativeProjection = data.env.mapToWorld
local available, reads = false, 0
data.env.mapToWorld = function(map, x, y)
    reads = reads + 1
    if available then return nativeProjection(map, x, y) end
end
assert(APR:GetNavigationPlayerPosition().instanceID == 7, "An incomplete projection must remain retryable")
available = true
local context = APR:GetNavigationPlayerContext()
assert(context.instanceID == 7 and context.outdoorWorld == 0 and context.uiMapID == 104)
local before = reads
local landed = APR:GetNavigationPlayerPosition()
assert(landed.instanceID == 0 and landed.uiMapID == 104 and landed.x == 100 and landed.y == 0 and landed.z == 12)
assert(reads == before and not landed.phaseAgnostic and data:GetWorldPhase("fixture") == "present")
local pin = data:NormalizePhaseWaypoint(pastPin)
local shortcut = {kind = "item", id = "recall", from = landed, sourceFree = true, to = pin, seconds = 90}
local state, onward = search(landed, pin, {shortcut})
assert(state == "ready" and #onward.segments == 1 and onward.segments[1].kind == "walk" and onward.totalSeconds == 50)
assert(not data:CanWalk(landed, pastPin) and not data:CanWalk(landed, city))
assert(not data:IsServiceArrival(landed, pin), "Reaching a portal does not complete a distant pin")
fixture.player.x = 600
local arrived = APR:GetNavigationPlayerPosition()
assert(reached(arrived, pin) and data:IsServiceArrival(arrived, pin))
kind = "scenario"
assert(APR:GetNavigationPlayerPosition().instanceID == 7 and not data:IsServiceArrival(APR:GetNavigationPlayerPosition(), pin))
kind, indoors = "none", true
assert(APR:GetNavigationPlayerPosition().instanceID == 7, "Interior coordinates stay in their own world")
indoors = nil
assert(APR:GetNavigationPlayerPosition().instanceID == 7)
indoors, instance = false, 9
assert(APR:GetNavigationPlayerPosition().instanceID == 7, "Mismatched loading observations cannot prove an outdoor phase")
fixture.player.instanceID = 9
assert(APR:GetNavigationPlayerPosition().instanceID == 9, "An unrelated world sharing XY is not the artwork's world")
instance, fixture.player.instanceID, fixture.currentMap = 7, 7, 105
assert(APR:GetNavigationPlayerPosition().instanceID == 7, "Only declared shared maps can change outdoor space")
print(
    "Conditional access: timelines, observer detours, mandatory lift, event boundaries and initiative rotation passed"
)
