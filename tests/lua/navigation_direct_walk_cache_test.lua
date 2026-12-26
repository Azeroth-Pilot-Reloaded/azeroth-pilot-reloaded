local engine = dofile("tests/lua/navigation_engine_fixture.lua").Engine
local function point(x, region)
    return { x = x, y = 0, instanceID = 1, region = region or "coast" }
end

local start, pier, landing, goal = point(0), point(2), point(5), point(10)
-- The boat only adds a landing. Its departure is unreachable.
local boat = { kind = "boat", from = point(20, "island"), to = landing, seconds = 100 }

local function search(costs, options)
    local provider, queried, batch = {}, {}, 0
    function provider:CreateCostJob(from, targets)
        batch = batch + 1
        local rows = {}
        for i, to in ipairs(targets) do
            local key = from.x .. ":" .. to.x
            assert(not queried[key], "Repeated terrain cost or refusal for " .. key)
            queried[key] = batch
            local seconds = costs[key]
            rows[i] = seconds and { state = "ready", seconds = seconds } or { state = "no_path" }
        end
        return { Step = function() return "ready", { costs = rows } end }
    end
    function provider:CreatePathJob(from, to)
        local seconds = assert(costs[from.x .. ":" .. to.x], "Cannot materialize a refused walk")
        return { Step = function() return "ready", { path = { from, to }, seconds = seconds } end }
    end

    local job = engine:CreateSearch({
        start = start, goal = goal, edges = options.edges or { boat }, walkingProvider = provider,
        directWalkingLegs = options.directWalkingLegs, walkingSpeedCeiling = options.walkingSpeedCeiling,
    })
    for _ = 1, 1000 do
        local status, result = job:Step(1)
        if status ~= "planning" then return status, result, queried end
    end
    error("Walking search did not finish")
end

local bridge = { ["0:5"] = 5, ["5:10"] = 5 }
local status, result, queried = search(bridge, {})
assert(status == "ready" and result.totalSeconds == 10 and queried["0:5"] == queried["0:10"])

-- A speed ceiling prices the direct walk before expansion. The restricted
-- row then has no new targets, while the ordinary case has a nonempty batch.
for _, options in ipairs({
    { directWalkingLegs = true },
    { directWalkingLegs = true, walkingSpeedCeiling = 1 },
}) do
    status, result, queried = search(bridge, options)
    assert(status == "ready", "Reopening must find the two walks through the landing, got " .. status)
    assert(result.totalSeconds == 10 and #result.segments == 2)
    assert(result.segments[1].to == landing and result.segments[2].from == landing)
    assert(queried["0:10"] == 1 and queried["0:5"] == 2, "Only the missing walk belongs in the second batch")
end

status, result, queried = search({ ["0:5"] = 5 }, { directWalkingLegs = true })
assert(status == "no_path" and result == nil and queried["0:5"] == 2 and queried["5:10"],
    "A dead end is confirmed only after checking the onward walk")

-- The pier has a departure, so the first pass measures its approach. The
-- second pass needs that cost and the previously skipped walk to the landing.
local ferry = { kind = "boat", from = pier, to = start, seconds = 20 }
status, result, queried = search({ ["0:2"] = 4, ["2:5"] = 3, ["5:10"] = 5 },
    { directWalkingLegs = true, edges = { boat, ferry } })
assert(status == "ready" and result.totalSeconds == 12 and #result.segments == 3)
assert(queried["0:2"] == 1 and queried["0:10"] == 1 and queried["0:5"] == 2)
assert(result.segments[1].to == pier and result.segments[1].seconds == 4)

status, result, queried = search({ ["0:10"] = 15, ["0:5"] = 5, ["5:10"] = 5 }, { directWalkingLegs = true })
assert(status == "ready" and result.totalSeconds == 15 and #result.segments == 1)
assert(queried["0:10"] == 1 and not queried["0:5"], "A successful first pass must leave the landing unpriced")
