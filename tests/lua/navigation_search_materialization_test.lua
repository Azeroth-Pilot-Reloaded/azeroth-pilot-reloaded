local engine = dofile("tests/lua/navigation_engine_fixture.lua").Engine
local environment = getfenv(engine.CreateSearch)
local originalPairs, tracked, copies = environment.pairs, {}, 0
environment.pairs = function(value)
    if tracked[value] then copies = copies + 1 end
    return originalPairs(value)
end
local function point(world, x)
    return { instanceID = world, x = x or 0, y = 0, noAutoconnect = true }
end
local function edge(id, from, to, seconds)
    local value = {
        id = id,
        from = from,
        to = to,
        seconds = seconds,
        kind = "portal",
        instruction = "Synthetic transport " .. id,
        verifiedBuild = "fixture",
    }
    tracked[value] = true
    return value
end
local function finish(search)
    local work = 0
    while search.status == "planning" do
        local before = copies
        search:Step(1)
        assert(copies - before <= 1, "One assembly operation cannot materialize a whole itinerary")
        work = work + 1
        assert(work < 20000)
    end
    return search:GetResult()
end

local start, goal = point(0), point(1001)
local edges = {}
for i = 1, 500 do
    edges[i] = edge("unused-" .. i, start, point(i), 1)
end
edges[501] = edge("winner", start, goal, 2)
local request = { start = start, goal = goal, edges = edges }
local search = engine:CreateSearch(request)
assert(copies == 0)
while search.ingestedEdges < #edges do
    search:Step(1)
end
assert(copies == 0, "Reading a catalogue must not copy metadata for unused transports")
local result = finish(search)
assert(result.totalSeconds == 2 and #result.segments == 1 and result.segments[1].id == "winner")
assert(copies == 1, "Only the selected transport needs an independently writable segment")
local selected = result.segments[1]
assert(selected ~= edges[501] and selected.mandatory and selected.verifiedBuild == "fixture")
selected.instruction, selected.seconds = "Consumer label", 100
assert(
    edges[501].instruction == "Synthetic transport winner" and edges[501].seconds == 2,
    "Result edits cannot modify the shared catalogue"
)
print("Search materialization: 501 candidate transports, 1 selected transport copied")

copies = 0
search = engine:CreateSearch(request)
search:Step(20)
search:Cancel()
assert(
    search:Step(100) == "cancelled" and not search:GetResult() and copies == 0,
    "An abandoned search never materializes its speculative transports"
)

local intermediate = point(2)
local crossing = edge("crossing", start, intermediate, 1)
local action = edge("restricted-action", start, goal, 3)
action.sourceFree, action.action = true, { type = "spell", data = 71 }
action.canStart = function(position) return position.instanceID == 2 end
copies = 0
search = engine:CreateSearch({ start = start, goal = goal, edges = { crossing, action } })
result = finish(search)
assert(result.totalSeconds == 4 and #result.segments == 2 and copies == 2)
assert(
    result.segments[2].from == intermediate
        and result.segments[2].to == goal
        and result.segments[2].action.data == 71
        and result.segments[2].mandatory,
    "A selected personal action uses its actual departure after a prior transport"
)
assert(action.from == start and action.to == goal, "Rebinding a result leaves the input action intact")

local a = { x = 0, y = 0, instanceID = 1, region = "outside" }
local b = { x = 14, y = 0, instanceID = 1, region = "outside" }
result = finish(engine:CreateSearch({ start = a, goal = b, walkSpeed = 7 }))
assert(
    result.totalSeconds == 2
        and #result.segments == 1
        and result.segments[1].kind == "walk"
        and result.segments[1].seconds == 2
        and result.segments[1].copper == 0
        and not result.segments[1].mandatory
        and result.segments[1].from == a
        and result.segments[1].to == b,
    "Deferred automatic walks keep their duration, endpoints and optional guidance contract"
)
environment.pairs = originalPairs

do
    local start, entrance, goal = point(4), point(4), point(5)
    start.indoors = false
    local crossing = edge("recorded-entrance", entrance, goal, 2)
    local provider = {}
    local options = { start = start, goal = goal, edges = { crossing }, walkingProvider = provider }
    assert(not finish(engine:CreateSearch(options)), "Unknown floors keep their observed indoor states distinct")
    start.z, entrance.z = 8, 8
    local result = finish(engine:CreateSearch(options))
    assert(result and result.totalSeconds == 2 and result.segments[1].id == crossing.id,
        "Matching observed XYZ connects to the recorded entrance without a zero-length terrain check")
end

do
    local first, last = point(3, 0), point(3, 7)
    first.region, last.region = "street", "terrace"
    local crossing = edge("stairs", first, last, 1)
    crossing.kind, crossing.measureWalkingCost = "walk", true
    local transport = edge("lift", first, last, 6)
    local checks = 0
    local provider = { RequiresWalkingProof = function() return true end }
    function provider:CreatePassageJob(from, to)
        checks = checks + 1
        return { Step = function() return "ready", { seconds = 9, path = { from, to } } end }
    end
    local options = { start = first, goal = last, edges = { crossing, transport }, walkingProvider = provider }
    result = finish(engine:CreateSearch(options))
    assert(result.totalSeconds == 6 and result.segments[1].id == "lift" and checks == 1,
        "A measured crossing gives the faster alternative a chance to win")
    transport.seconds = 12
    result = finish(engine:CreateSearch(options))
    assert(result.totalSeconds == 9 and result.segments[1].seconds == 9 and result.segments[1].path[2] == last
        and crossing.seconds == 1 and checks == 2,
        "The selected crossing reports the measured walk without modifying catalogue data")
    crossing.seconds, options.provenTimeUpperBound = 40, 10
    result = finish(engine:CreateSearch(options))
    assert(result and result.totalSeconds == 9 and result.segments[1].id == "stairs",
        "A measured route may improve a known itinerary even when its crossing estimate is higher")
    crossing.seconds, options.provenTimeUpperBound = 1, nil
    crossing.measureWalkingCost = nil
    result = finish(engine:CreateSearch(options))
    assert(result.totalSeconds == 1 and result.segments[1].path[2] == last,
        "A crossing with an explicit duration still receives geometry and retains its duration")
end

do
    local from = { x = 0, y = 0, instanceID = 1, region = "start" }
    local entrance = { x = 7, y = 0, instanceID = 1, region = "start" }
    local exit = { x = 0, y = 0, instanceID = 2, region = "end" }
    local goal = { x = 7, y = 0, instanceID = 2, region = "end" }
    local transfer = edge("transfer", entrance, exit, 1)
    local provider = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
    local pathJobs = 0
    function provider:CreatePathJob(first, last)
        pathJobs = pathJobs + 1
        return {
            Step = function() return "ready", { seconds = 3, path = { first, last } } end,
        }
    end
    for _, shortcut in ipairs({ false, true }) do
        local options = {
            start = from, goal = goal, edges = { transfer }, walkingSpeedCeiling = 7,
            walkingProvider = provider, batchTerrainWork = true,
        }
        if shortcut then options.edges[2] = edge("shortcut", from, goal, 6) end
        local search = engine:CreateSearch(options)
        local restart, restarts = search.RestartLabels, 0
        function search:RestartLabels()
            restarts = restarts + 1
            return restart(self)
        end
        local result = finish(search)
        assert(restarts == 1, "Both changed walking costs should share one graph restart")
        assert(result.totalSeconds == (shortcut and 6 or 7))
        assert(shortcut and result.segments[1].id == "shortcut"
            or not shortcut and result.segments[2].id == "transfer"
                and result.segments[1].path and result.segments[3].path)
    end

    pathJobs = 0
    local options = {
        start = from, goal = goal, edges = { transfer }, walkingSpeedCeiling = 7,
        walkingProvider = provider, batchTerrainWork = true, previewRoute = true,
        walkingEvidence = { rows = {}, count = 0, points = 0 },
    }
    local preview = finish(engine:CreateSearch(options))
    assert(preview.totalSeconds == 7 and pathJobs == 2)
    options.previewRoute = false
    local full = finish(engine:CreateSearch(options))
    assert(full.totalSeconds == 7 and full.segments[1].path and full.segments[3].path)
    assert(pathJobs == 3, "Reuse the onward proof. The early departure used a different walking context.")
    options.edges[2] = edge("faster-alternative", from, goal, 6)
    local faster = finish(engine:CreateSearch(options))
    assert(faster.totalSeconds == 6 and faster.segments[1].id == "faster-alternative")

    options.allowIncumbent, options.walkingEvidence = true, nil
    local comparing = engine:CreateSearch(options)
    repeat
        comparing:Step(1)
    until comparing.incumbent or comparing.status ~= "planning"
    local incumbent = comparing.incumbent
    assert(comparing.status == "planning" and incumbent and incumbent.totalSeconds == 7
        and incumbent.segments[1].path and incumbent.segments[2].id == "transfer" and incumbent.segments[3].path,
        "A fully repriced itinerary is available with its geometry before the comparison ends")
    assert(finish(comparing).totalSeconds == 6 and incumbent.segments[3].path,
        "A faster candidate can still win without replacing the original geometry")

    local originalPath = provider.CreatePathJob
    function provider:CreatePathJob(first, last)
        if last ~= goal then return originalPath(self, first, last) end
        return { Step = function()
            return "ready", { seconds = 3, path = {first, last}, partial = true }
        end }
    end
    comparing = engine:CreateSearch(options)
    assert(finish(comparing).totalSeconds == 6 and not comparing.incumbent,
        "A partial proof cannot set an end-to-end cost bound or be exposed as a complete itinerary")
    provider.CreatePathJob = originalPath

    local disconnected, randomStop = point(3), point(3, 7)
    disconnected.region, randomStop.region = "detour", "detour"
    disconnected.noAutoconnect, randomStop.noAutoconnect = nil, nil
    local originalCreate, detourChecks = provider.CreatePathJob, 0
    function provider:CreatePathJob(first, last)
        if first.region == "detour" then detourChecks = detourChecks + 1 end
        return originalCreate(self, first, last)
    end
    options.edges[3] = edge("one-way-detour", from, disconnected, 0)
    options.edges[4] = edge("detour-loop", randomStop, disconnected, 0)
    options.provenTimeUpperBound = 7
    local bounded = finish(engine:CreateSearch(options))
    assert(bounded.totalSeconds == 6 and detourChecks == 0,
        "A faster alternative wins without pricing any walking in a dead-end component")
end

do
    local origin = { x = 0, y = 0, instanceID = 1, indoors = true }
    local gate = { x = 7, y = 0, z = 0, instanceID = 1 }
    local landing = { x = 0, y = 0, z = 0, instanceID = 2 }
    local goal = { x = 7, y = 0, z = 0, instanceID = 2 }
    local transfer = edge("transfer", gate, landing, 1)
    local teleport = edge("teleport", origin, goal, 8)
    teleport.sourceFree = true
    local downstreamChecks = 0
    local provider = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
    function provider:CreatePathJob(first, last)
        return { Step = function()
            if first == origin then
                return "unavailable", { unresolvedFrom = true, unresolvedSurface = true }
            end
            downstreamChecks = downstreamChecks + 1
            return "ready", { seconds = 2, path = { first, last } }
        end }
    end
    local search = engine:CreateSearch({ start = origin, goal = goal, edges = { transfer, teleport },
        walkingProvider = provider, walkingSpeedCeiling = 7, batchTerrainWork = true })
    local result = finish(search)
    assert(result.totalSeconds == 8 and result.segments[1].id == "teleport")
    assert(downstreamChecks == 0, "An ambiguous indoor departure rejects the candidate before any onward walk")
end
