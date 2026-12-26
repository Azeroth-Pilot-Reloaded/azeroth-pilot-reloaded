-- Parse the exported Lua so counts alone cannot hide skipped or flattened steps.
local locale = {
    ERROR_MESSAGE = "Error %s",
    UI_CONVERTER_MISSING_ZONE = "Missing %d%s (%g, %g)",
    UI_CONVERTER_FAILED = "Failed %d%s on %d (%g, %g)",
    UI_CONVERTER_NO_ROUTE = "Missing route",
    UI_CONVERTER_WARNING = "Warning %s",
    UI_CONVERTER_CYCLIC_TABLE = "Cycle",
}
function LibStub()
    return { GetLocale = function() return locale end }
end

APR = { RouteQuestStepList = {} }
function APR:NewModule() return {} end

function CreateVector2D(x, y) return { x = x, y = y } end

local projections = 0
C_Map = {
    GetWorldPosFromMapPos = function(zone, point)
        projections = projections + 1
        if zone == 90 then return nil end
        return 7, { x = zone * 100 + point.y * 100, y = -1000 - point.x * 100 }
    end,
    GetMapPosFromWorldPos = function(_, point)
        if point.x > 8000 then return 80 end
    end,
    GetMapInfo = function(zone)
        if zone == 81 then return { parentMapID = 80 } end
    end,
}

dofile("APR-Core/features/navigation/WorldCoordinateConverter.lua")

local function export(route, expectedCount, expectedErrors, expectedProjections)
    APR.RouteQuestStepList.sample = route
    projections = 0
    local output, count, errors = APR.worldCoordinateConverter:ConvertRoute("sample")
    assert(count == expectedCount and errors == expectedErrors, output)
    assert(projections == expectedProjections, "Each point with a zone gets one projection")
    local env = { APR = { RouteQuestStepList = {} } }
    setfenv(assert(loadstring(output)), env)()
    assert(APR.RouteQuestStepList.sample == route)
    return assert(env.APR.RouteQuestStepList.sample), output
end

local function check(point, x, y)
    assert(point.x == x and point.y == y)
end

local route = {
    mapID = 23,
    steps = { { Coord = { x = 10, y = 12 } } },
    parallelSteps = {
        { conditions = { MinLevel = 42 }, steps = { { Coord = { x = 10, y = 12 } } } },
        { steps = { { Note = "No point" }, { Zone = 81, Coord = { x = 40, y = 50 } } } },
    },
}
local result = export(route, 3, 0, 3)
check(result.steps[1].Coord, -1010, 2312)
check(result.parallelSteps[1].steps[1].Coord, -1010, 2312)
assert(result.parallelSteps[1].conditions.MinLevel == 42)
check(result.parallelSteps[2].steps[2].Coord, -1040, 8150)
assert(result.parallelSteps[2].steps[2].Zone == 80)
check(route.steps[1].Coord, 10, 12)
check(route.parallelSteps[1].steps[1].Coord, 10, 12)
check(route.parallelSteps[2].steps[2].Coord, 40, 50)
assert(route.parallelSteps[2].steps[2].Zone == 81)

-- A reused table can be projected on different maps. The second projection
-- must start from the original percentages, even when the first one succeeds.
local shared = { x = 25, y = 50 }
local repeated = {
    steps = { { Zone = 32, Coord = shared } },
    parallelSteps = { { steps = { { Zone = 42, Coord = shared } } } },
}
local separate = export(repeated, 2, 0, 2)
check(separate.steps[1].Coord, -1025, 3250)
check(separate.parallelSteps[1].steps[1].Coord, -1025, 4250)
check(shared, 25, 50)
assert(repeated.steps[1].Coord == shared and repeated.parallelSteps[1].steps[1].Coord == shared)

repeated.self = repeated
local cyclic, warning = export(repeated, 2, 1, 2)
assert(cyclic.self == nil and warning:find("-- Warning Cycle", 1, true))
assert(repeated.self == repeated)

for _, field in ipairs({ "scenarios", "steps" }) do
    local source = {
        mapID = 32,
        [field] = {
            { scenarioID = 1, steps = { { Coord = { x = 0, y = 100 } } } },
            { scenarioID = 2, steps = { { Coords = {
                { x = 10, y = 20 }, { mapID = 81, Coord = { x = 30, y = 40 } },
            } } } },
        },
    }
    local exported = export(source, 3, 0, 3)
    assert(exported[field][1].scenarioID == 1 and exported[field][2].scenarioID == 2)
    check(exported[field][1].steps[1].Coord, -1000, 3300)
    local entries = exported[field][2].steps[1].Coords
    check(entries[1], -1010, 3220)
    check(entries[2].Coord, -1030, 8140)
    assert(entries[2].mapID == 80)
    check(source[field][1].steps[1].Coord, 0, 100)
    local original = source[field][2].steps[1].Coords
    check(original[1], 10, 20)
    check(original[2].Coord, 30, 40)
    assert(original[2].mapID == 81)
end

local broken = {
    scenarios = { { scenarioID = 3, steps = { { Coord = { x = 9, y = 8 } } } } },
    parallelSteps = { { steps = {
        { Zone = 90, Coord = { x = 7, y = 6 } },
        { Zone = 43, Coord = { x = 5, y = 4 } },
    } } },
}
local partial, output = export(broken, 1, 2, 2)
assert(output:find("Missing", 1, true) and output:find("scenarios[1].steps[1].Coord", 1, true))
assert(output:find("Failed", 1, true) and output:find("parallelSteps[1].steps[1].Coord", 1, true))
check(partial.scenarios[1].steps[1].Coord, 9, 8)
check(partial.parallelSteps[1].steps[1].Coord, 7, 6)
check(partial.parallelSteps[1].steps[2].Coord, -1005, 4304)
check(broken.parallelSteps[1].steps[2].Coord, 5, 4)

local plain = export({ { Zone = 24, Coord = { x = 15, y = 25 } } }, 1, 0, 1)
check(plain[1].Coord, -1015, 2425)
local missing, count, errors = APR.worldCoordinateConverter:ConvertRoute("absent")
assert(missing == locale.UI_CONVERTER_NO_ROUTE and count == 0 and errors == 1)
