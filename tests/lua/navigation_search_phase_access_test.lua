local fixture = dofile("tests/lua/navigation_fixture.lua")

local function point(map, x, phaseAgnostic)
    return {
        space = "world", instanceID = 1, uiMapID = map, x = x, y = 0,
        region = "zone" .. map, phaseAgnostic = phaseAgnostic,
    }
end

local function search(nav, options, expected)
    local job = nav:CreateSearch(options)
    for _ = 1, 100 do
        local state, result = job:Step(32)
        if state ~= "planning" then
            assert(state == expected, "Expected " .. expected .. ", got " .. state)
            return result
        end
    end
    error("Search did not finish")
end

local start, observer = point(101, 0), point(102, 10, true)
local objective, offset = point(102, 10), point(102, 11)
for _, profile in ipairs({ "retail", "forever" }) do
    fixture.profile = profile
    fixture:Load({
        config = { MapRequirements = { [102] = { quest = 901 } } },
        connections = {
            { id = "observer", kind = "portal", from = start, to = observer, seconds = 2 },
        },
    })
    local completed = false
    local nav = LibStub("LibAPRNavigation-1.0"):New({
        profile = profile,
        environment = {
            getCharacter = function() return { mapID = 101, indoors = false } end,
            getMapInfo = function() return { mapType = 2, parentMapID = 0 } end,
            isQuestCompleted = function(id) return id == 901 and completed end,
        },
    })
    local edges = nav:BuildEdges({ start = start })
    local function route(goal, expected)
        return search(nav, { start = start, goal = goal, edges = edges, walkSpeed = 1 }, expected)
    end

    assert(route(observer, "ready").totalSeconds == 2)
    route(objective, "no_path")
    route(offset, "no_path")
    search(nav, { start = observer, goal = objective }, "no_path")

    -- Multi-goal searches insert both destinations before loading the portal.
    for index, goals in ipairs({ { observer, objective }, { objective, observer } }) do
        local result = search(nav, { start = start, goals = goals, edges = edges }, "ready")
        assert(result.goalIndex == index and result.totalSeconds == 2, "Only the observer is reachable")
    end

    completed = true
    assert(route(observer, "ready").totalSeconds == 2)
    assert(route(objective, "ready").totalSeconds == 2)
    assert(route(offset, "ready").totalSeconds == 3)

    -- Share preview evidence across searches. The synthetic terrain blocks
    -- only the walk between the two ordinary points, even with access granted.
    local evidence = { rows = {}, count = 0, points = 0 }
    local provider = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
    local checks = 0
    function provider:CreatePathJob(from, to)
        checks = checks + 1
        return { Step = function()
            if not from.phaseAgnostic and not to.phaseAgnostic then return "no_path" end
            return "ready", { seconds = 4, path = { from, to } }
        end }
    end
    local function walk(from, to, preview, expected)
        return search(nav, {
            start = from, goal = to, walkingProvider = provider, walkingSpeedCeiling = 7,
            batchTerrainWork = true, previewRoute = preview, walkingEvidence = evidence,
        }, expected)
    end
    assert(walk(observer, offset, true, "ready").totalSeconds == 4)
    assert(walk(observer, point(102, 11, false), false, "ready").totalSeconds == 4)
    assert(checks == 1, "An omitted phase flag and false must share the same proof")
    walk(objective, offset, true, "no_path")
    walk(objective, offset, false, "no_path")
    assert(checks == 2, "Only the identical walk can reuse the refusal")
    assert(walk(objective, point(102, 11, true), false, "ready").totalSeconds == 4)
    assert(checks == 3, "Changing either endpoint must isolate paths and refusals")
end
