-- Give each fake operation a known CPU cost. The pipeline must spend one shared
-- allowance, including preparation and row conversion, before yielding again.
APR = {}
dofile("APR-Core/features/navigation/NavigationPlanner.lua")
local now, calls, created = 0, {}, {}
local function clock() return now end
local function Work(name, output, metadata)
    created[name] = (created[name] or 0) + 1
    local job = { remaining = 20 }
    function job:Step(maxOperations, milliseconds)
        local deadline = now + milliseconds
        calls[name] = (calls[name] or 0) + 1
        for _ = 1, maxOperations do
            if now + 0.25 > deadline then return "planning" end
            now = now + 0.25
            self.remaining = self.remaining - 1
            if self.remaining == 0 then return "ready", output, metadata end
        end
        return "planning"
    end
    function job:Cancel() self.cancelled = true end
    return job
end

local catalogueEdges, taxiEdges = { { id = "catalogue" } }, { { id = "taxi" } }
local result = { segments = {}, totalSeconds = 100 }
for index = 1, 30 do
    result.segments[index] = { id = index }
end
local request = {
    clock = clock,
    contextKey = "new-objective",
    canWalk = function() return true end,
    adapter = { CreatePreparation = function() return Work("prepare") end },
    data = { CreateEdgeBuild = function() return Work("catalogue", catalogueEdges, { resources = {} }) end },
    taxiData = {
        SetProbeContext = function(self, contextKey) self.probeContext = contextKey end,
        CreateEdgeBuild = function(self)
            assert(
                self.probeContext == "new-objective",
                "A new objective clears old taxi refusals before graph filtering"
            )
            return Work("taxi", taxiEdges, { waitingData = true })
        end,
        CreateProbeSearch = function() return Work("probe") end,
    },
    engine = {
        CreateSearch = function(_, options)
            assert(
                options.edgeGroups[1] == catalogueEdges and options.edgeGroups[2] == taxiEdges,
                "The planner passes graph groups without flattening or copying the taxi network"
            )
            return Work("search", result)
        end,
    },
    prepareSegment = function(segment)
        now = now + 0.25
        return { id = segment.id }
    end,
}
local job = APR.NavigationPlanner:Create(request)
assert(next(created) == nil and now == 0, "Creating a plan does not build any provider graph")
local iterations = 0
while job.status == "planning" do
    local started = now
    job:Step(64, 1)
    assert(now - started <= 1.000001, "Preparation, search and publication share the slice allowance")
    iterations = iterations + 1
    assert(iterations < 200)
end
assert(
    job.status == "ready" and #job:GetResult().queue == 30 and job.waitingData,
    "The resumable pipeline publishes all rows and preserves provider coverage"
)
assert(
    created.prepare == 1 and created.catalogue == 1 and created.taxi == 1 and created.search == 1 and created.probe == 1,
    "Resuming a phase never recreates its job"
)
assert(
    job.totalSliceMilliseconds == 32.5 and job.elapsedMilliseconds == 32.5,
    "The report distinguishes total computation from elapsed scheduling time"
)
local completedAt = now
assert(job:Step(64, 1) == "ready" and now == completedAt, "Completed planning performs no more clock or API work")

local delayed = APR.NavigationPlanner:Create(request)
repeat
    delayed:Step(64, 1)
    if delayed.status == "planning" then now = now + 10 end
until delayed.status ~= "planning"
assert(
    delayed.status == "ready" and delayed.totalSliceMilliseconds == 32.5 and delayed.elapsedMilliseconds > 42.5,
    "Time waiting between frames is not charged as CPU computation"
)

job = APR.NavigationPlanner:Create(request)
job:Step(1, 1)
local active = job.active
job:Cancel()
assert(active.cancelled and job:Step(64, 1) == "cancelled", "Cancelling propagates to unfinished preparation")

request.adapter.CreatePreparation = function()
    return { Step = function() return "cancelled" end }
end
job = APR.NavigationPlanner:Create(request)
assert(job:Step(64, 1) == "cancelled", "An invalidated provider cannot publish a graph from stale inputs")

request.adapter = nil
request.engine.CreateSearch = function()
    return { Step = function() return "no_path" end, GetResult = function() end }
end
request.taxiData.CreateProbeSearch = function(_, _, _, baseline)
    assert(baseline == math.huge, "A graph failure leaves room for an unpriced flight-master offer")
    return { Step = function() return "ready", { id = "check-master", estimatedSeconds = 120 } end }
end
request.probeSegments = function(probe) return { probe } end
job = APR.NavigationPlanner:Create(request)
while job:Step(64, 1) == "planning" do
end
assert(
    job.status == "ready" and job:GetResult().queue[1].id == "check-master" and job:GetResult().totalSeconds == 120,
    "Missing taxi data can lead to bounded exploration even when the known graph has no route"
)
request.taxiData.CreateProbeSearch = function()
    return { Step = function() return "ready" end }
end
job = APR.NavigationPlanner:Create(request)
while job:Step(64, 1) == "planning" do
end
assert(job.status == "no_path", "A graph failure remains a failure when exploration finds no candidate")

-- A valid nearby route needs no flight-master exploration when boarding alone
-- takes longer. A failed search still allows a provider to offer its fallback.
local probes, baseline = 0, nil
request.engine.CreateSearch = function()
    return { Step = function() return "ready", { segments = {}, totalSeconds = 3 } end }
end
request.taxiData.CanProbeBeat = function(_, seconds)
    baseline = seconds
    return seconds > 15
end
request.taxiData.CreateProbeSearch = function()
    probes = probes + 1
    return { Step = function() return "ready" end }
end
job = APR.NavigationPlanner:Create(request)
while job:Step(64, 1) == "planning" do
end
assert(
    job.status == "ready" and baseline == 3 and probes == 0,
    "A provider lower bound skips a provably useless probe without scanning its network"
)
request.engine.CreateSearch = function()
    return { Step = function() return "no_path" end, GetResult = function() end }
end
job = APR.NavigationPlanner:Create(request)
while job:Step(64, 1) == "planning" do
end
assert(
    job.status == "no_path" and baseline == math.huge and probes == 1,
    "The same lower bound preserves exploration when the known graph has no path"
)
request.allowTaxiProbes = false
job = APR.NavigationPlanner:Create(request)
while job:Step(64, 1) == "planning" do end
assert(job.status == "no_path" and probes == 1, "Service guidance cannot substitute unknown-flight exploration for a usable path")
request.allowTaxiProbes = nil
print(
    "Navigation planner: shared 1 ms allowance, incremental providers/publication, zero graph copies and cancellation passed"
)

local locked = { id = "locked", blockedRequirements = { quest = 84957 } }
local diagnostics = { segments = {}, totalSeconds = 50 }
for index = 1, 40 do
    diagnostics.segments[index] = locked
end
request.taxiData.CanProbeBeat = function() return false end
request.data.CreateEdgeBuild = function()
    return Work("catalogue", {}, { resources = {}, blockedEdges = { locked } })
end
request.engine.CreateSearch = function(_, options)
    if options.edgeGroups[3] then return Work("explain", diagnostics) end
    return { Step = function() return "no_path" end, GetResult = function() end }
end
request.prepareSegment = function() error("Diagnostic routes cannot publish guidance rows") end
job = APR.NavigationPlanner:Create(request)
while job:Step(2, 1) == "planning" do
    if job.phase == "explain_collect" then
        assert(not job.blockers or #job.blockers <= 40)
        local before = #job.blockers
        job:Step(2, 1)
        assert(#job.blockers - before <= 2, "Failure explanation also obeys the shared operation budget")
    end
end
assert(job.status == "no_path" and #job.blockers == 40)
job = APR.NavigationPlanner:Create(request)
while job.phase ~= "explain_collect" do
    job:Step(2, 1)
end
job:Cancel()
assert(
    job.status == "cancelled" and not job.blockers and not job.diagnosticSegments,
    "Cancelled diagnostics release their partial result and cannot report obsolete gates"
)

do
    local function point(x, map) return { x = x, y = 0, instanceID = 1, uiMapID = map } end
    local start, boarding, goal = point(0, 1), point(10, 1), point(1000, 2)
    local ferry = { kind = "boat", from = boarding, to = point(900, 2), seconds = 10, instruction = "Board the test ferry" }
    local edges = {
        { kind = "boat", from = boarding, to = point(999, 3), seconds = 1 },
        { kind = "boat", from = boarding, to = point(999, 2), seconds = 200 },
        ferry,
    }
    local plan = APR.NavigationPlanner:Create({
        start = start, goal = goal, walkSpeed = 10, budget = 0,
        progressiveTravel = true, walkingGoalApproach = 20, allowEarlyWalkingApproach = true,
        canWalk = function() return true end,
        data = { CreateEdgeBuild = function() return Work("catalogue", edges) end },
        walkingProvider = { CreatePathJob = function(_, from, to)
            assert(from == start and to == boarding)
            local job = Work("access", { path = { from, to }, seconds = 1, yards = 10 })
            job.walkingPreview = {{path = { from, point(5, 1) }}}
            return job
        end },
        taxiData = { CreateEdgeBuild = function() return Work("taxi", {}) end },
        engine = { CreateSearch = function(_, options)
            assert(options.walkingGoalApproach == 20, "The distant pin can use an approach in its first search")
            return Work("search", { segments = {}, totalSeconds = 40 })
        end },
        prepareSegment = function(segment) return segment end,
    })
    local sawApproach
    for _ = 1, 100 do
        if plan:Step(64, 1) == "ready" then break end
        if plan.phase == "transport" and plan.walkingPreview then
            sawApproach = true
            assert(plan.walkingPreview.instruction == ferry.instruction, "The first boarding path names the selected ferry")
        end
    end
    assert(sawApproach and plan.status == "ready" and plan.travelPreview[1].path[2] == boarding and plan.travelPreview[2] == ferry,
        "Early guidance uses a proven boarding path and a competitive transport to the requested map")
end

do
    local engine = dofile("tests/lua/navigation_engine_fixture.lua").Engine
    local function point(x, map) return { x = x, y = 0, z = 0, instanceID = 1, region = "outside", uiMapID = map } end
    local start, bend, entrance = point(0, 1), point(6, 1), point(14, 1)
    local landing, goal = point(30, 2), point(44, 2)
    local portal = { id = "portal", kind = "portal", from = entrance, to = landing, seconds = 3,
        instructionDeferred = true, instructionKey = "TEST_PORTAL" }
    local instruction, resolutions = "Use the portal to the test harbor", 0
    local terrain = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
    function terrain:CreatePathJob(from, to, context)
        return { Step = function(pathJob)
            if from == start and to == entrance and context.previewDeparture and not pathJob.walkingPreview then
                pathJob.walkingPreview = {{path = { from, bend }}}
                return "planning"
            end
            return "ready", { path = { from, to }, seconds = 2 }
        end }
    end
    local plan = APR.NavigationPlanner:Create({
        start = start, goal = goal, walkSpeed = 7, walkingSpeedCeiling = 7, budget = 0,
        previewEntryWalk = true, batchTerrainWork = true, walkingProvider = terrain, engine = engine,
        canWalk = function(from, to) return from.uiMapID == to.uiMapID end,
        data = {
            CreateEdgeBuild = function() return Work("catalogue", { portal }) end,
            GetEdgeInstruction = function(_, edge)
                assert(edge.id == portal.id and edge.instructionKey == "TEST_PORTAL")
                resolutions = resolutions + 1
                return instruction
            end,
        },
        taxiData = { CreateEdgeBuild = function() return Work("taxi", {}) end },
        prepareSegment = function(segment) return segment end,
    })
    local sawBend, sawEntrance
    for _ = 1, 500 do
        if plan:Step(1, 1) ~= "planning" then break end
        local preview = plan.entryWalkPreview
        if preview then
            assert(preview.instruction == instruction, "The preview carries the localized action while the route is pending")
            sawBend = sawBend or preview[1].path[2] == bend
            sawEntrance = sawEntrance or preview[1].path[2] == entrance
        end
    end
    assert(sawBend and sawEntrance and plan.status == "ready", "The action survives both stages of the portal approach")
    assert(resolutions == 1 and portal.instructionDeferred, "Resolve the selected action once without changing the catalogue")
end

do
    local function point(x, region) return { x = x, y = 0, instanceID = 1, region = region } end
    local start, threshold = point(0, "island"), point(10, "island")
    local harbor, pier = point(20, "harbor"), point(30, "harbor")
    local coast, goal = point(40, "coast"), point(1000, "coast")
    local portal = { id = "fixture-portal", kind = "portal", from = threshold, to = harbor, seconds = 5 }
    local ferry = { id = "fixture-ferry", kind = "boat", from = pier, to = coast, seconds = 10 }
    local walk = { kind = "walk", from = start, to = threshold, path = { start, threshold }, seconds = 1 }
    local approach = { kind = "walk", from = harbor, to = pier, path = { harbor, pier }, seconds = 1 }
    local candidate = { segments = { walk, portal, approach, ferry, { kind = "walk", from = coast, to = goal } } }
    local proof = { segments = { walk, portal, approach, ferry } }
    for _, state in ipairs({ "ready", "no_path", "waiting_data" }) do
        local checked, full = false, false
        local provider = {}
        local plan = APR.NavigationPlanner:Create({
            start = start, goal = goal, walkSpeed = 10, budget = 0,
            walkingGoal = goal, walkingGoalXY = true, walkingGoalApproach = 20,
            walkingProvider = provider, previewAccess = true,
            data = {
                CreateEdgeBuild = function() return Work("catalogue", { portal, ferry }) end,
                CreateZoneRoute = function(_, context)
                    assert(context.walkingProvider == false and context.goal == goal)
                    return Work("access", candidate)
                end,
            },
            taxiData = { CreateEdgeBuild = function() return Work("taxi", {}) end },
            engine = { CreateSearch = function(_, options)
                if options.goal == coast then
                    assert(options.walkingGoal == coast and not options.walkingGoalXY and not options.walkingGoalApproach)
                    assert(#options.edgeGroups == 1 and #options.edgeGroups[1] == 2)
                    assert(options.edgeGroups[1][1] == portal and options.edgeGroups[1][2] == ferry)
                    assert(options.walkingProvider == provider)
                    checked = true
                    return { Step = function() return state, proof end }
                end
                assert(options.goal == goal and options.walkingGoal == goal and options.walkingGoalXY)
                full = true
                return Work("search", { segments = {}, totalSeconds = 40 })
            end },
            prepareSegment = function(segment) return segment end,
        })
        for _ = 1, 100 do
            if plan:Step(64, 1) == "ready" then break end
        end
        assert(checked and full and plan.status == "ready", "The final objective still uses the full search")
        assert(plan.travelPreview == (state == "ready" and proof.segments or nil),
            "Only the terrain-verified chain can guide before the full result")
    end
end

do
    local engine = dofile("tests/lua/navigation_engine_fixture.lua").Engine
    local function point(x, z, region, access, floor, map)
        return { x = x, y = 0, z = z, instanceID = 1, uiMapID = map, region = region, accessKey = access, floor = floor }
    end
    local approach, gate = point(0, 20, "outside", nil, nil, 1), point(10, 20, "outside", nil, nil, 1)
    local hall = point(15, 20, "outside", "hall", "upper", 1)
    local platform = point(30, 20, "outside", "hall", "upper", 1)
    local wrongHeight = point(30, 5, "outside", "hall", "upper", 1)
    local landing, goal = point(30, -12, "city", nil, "lower", 2), point(45, -12, "city", nil, "lower", 2)
    local gatePassage = { id = "gate", kind = "passage", from = gate, to = hall, seconds = 1, mandatory = true }
    local connector = { id = "hall", kind = "passage", from = hall, to = platform, seconds = 4, mandatory = true }
    local wrongConnector = { id = "wrong-height", kind = "passage", from = hall, to = wrongHeight, seconds = 1 }
    local lift = { id = "lift", kind = "elevator", from = platform, to = landing, seconds = 8, mandatory = true }
    for _, scenario in ipairs({ "approach", "at gate", "blocked connector", "blocked landing", "faster alternative" }) do
        local start = scenario == "at gate" and gate or approach
        local fallback = { id = "other", kind = "portal", from = start, to = goal,
            seconds = scenario == "faster alternative" and 1 or 90, sourceFree = true }
        local edges = { gatePassage, lift, wrongConnector, fallback }
        if scenario ~= "blocked connector" then edges[#edges + 1] = connector end
        local estimate = { segments = {
            { kind = "walk", from = start, to = gate }, gatePassage,
            { kind = "walk", from = hall, to = point(30, 20, "outside", "hall", "upper", 1) }, lift,
            { kind = "walk", from = landing, to = goal },
        } }
        local approaches, shortcuts = 0, 0
        local terrain = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
        function terrain:CreatePathJob(from, to)
            if from == start and to == gate then
                approaches = approaches + 1
                return Work("lift-approach", { path = { from, to }, seconds = 2 })
            end
            if from == landing and to == goal and scenario ~= "blocked landing" then
                return Work("lift-landing", { path = { from, to }, seconds = 3 })
            end
            if from == hall and to == platform then shortcuts = shortcuts + 1 end
            return { Step = function() return "no_path" end }
        end
        local plan = APR.NavigationPlanner:Create({
            start = start, goal = goal, walkSpeed = 7, walkingSpeedCeiling = 7, budget = 0,
            previewAccess = true, previewEntryWalk = true, batchTerrainWork = true,
            walkingProvider = terrain, engine = engine,
            canWalk = function(from, to)
                return from.region == to.region and from.accessKey == to.accessKey and from.floor == to.floor
            end,
            data = {
                CreateEdgeBuild = function() return Work("lift-catalogue", edges) end,
                CreateZoneRoute = function() return Work("lift-estimate", estimate) end,
            },
            taxiData = { CreateEdgeBuild = function() return Work("lift-taxi", {}) end },
            prepareSegment = function(segment) return segment end,
        })
        local first, preview
        for slice = 1, 200 do
            if plan:Step(4, 1) ~= "planning" then break end
            if plan.entryWalkPreview then first = first or slice end
            if plan.travelPreview and not preview then
                preview = { slice = slice, segments = plan.travelPreview, shortcuts = shortcuts }
            end
        end
        assert(plan.status == "ready", scenario)
        local queue = plan.result.queue
        if scenario == "blocked connector" or scenario == "blocked landing" then
            assert(not preview and #queue == 1 and queue[1].id == fallback.id,
                "Unproved geometry or an unavailable connector must leave the full search free to recover")
        else
            assert(preview and preview.slice < plan.slices and preview.shortcuts == 0,
                "The reduced route avoids the fake shortcut and can guide while the full search runs")
            local segments = preview.segments
            local offset = start == gate and 0 or 1
            assert(#segments == offset + 4)
            assert(segments[offset + 1].id == gatePassage.id and segments[offset + 2].id == connector.id
                and segments[offset + 3].id == lift.id and segments[offset + 3].to.z == -12
                and segments[offset + 4].path[2] == goal, "Publish the ordered passage, lift and proved onward walk")
            if start ~= gate then
                assert(first and first < preview.slice and approaches == 1, "The first walk guides early and its proof is reused")
            end
            assert(queue[1].id == (scenario == "faster alternative" and fallback.id or segments[1].id),
                "The final comparison can still replace the reduced route")
        end
    end
end

do
    local function point(x, world, region)
        return { x = x, y = 0, instanceID = world, region = region }
    end
    local start, gate = point(0, 1, "outdoor"), point(100, 1, "outdoor")
    local near, destination = point(2, 1, "outdoor"), point(102, 1, "outdoor")
    local landing, goal = point(0, 2, "far"), point(5, 2, "far")
    local crossing = { id = "crossing", kind = "portal", from = gate, to = landing, seconds = 5 }
    local shortcut = { id = "local", kind = "portal", from = near, to = destination, seconds = 5 }
    local remote = { id = "remote", kind = "portal", from = landing, to = goal, seconds = 1 }
    local action = { id = "action", kind = "portal", from = near, to = destination, sourceFree = true, seconds = 1 }
    local edges = { crossing, shortcut, remote, action }
    local preview = { segments = { shortcut, crossing } }
    local proved, full
    local plan = APR.NavigationPlanner:Create({
        start = start, goal = goal, walkSpeed = 7, budget = 0, previewAccess = true,
        walkingProvider = {},
        data = {
            profile = "retail",
            CreateEdgeBuild = function() return Work("catalogue", edges) end,
            CreateZoneRoute = function() return Work("access", { segments = { crossing } }) end,
        },
        taxiData = { CreateEdgeBuild = function() return Work("taxi", {}) end },
        engine = { CreateSearch = function(_, options)
            if options.goal == landing then
                local reduced = options.edgeGroups[1]
                assert(#reduced == 2 and reduced[1] == crossing and reduced[2] == shortcut,
                    "Proof can use the available local portal without expanding later regions or personal actions")
                proved = true
                return Work("proof", preview)
            end
            assert(options.goal == goal and options.edgeGroups[1] == edges)
            full = true
            return Work("search", { segments = {}, totalSeconds = 20 })
        end },
        prepareSegment = function(segment) return segment end,
    })
    for _ = 1, 150 do
        if plan:Step(1, 1) == "ready" then break end
    end
    assert(plan.status == "ready" and proved and full and plan.travelPreview == preview.segments,
        "Reaching the crossing with the shortcut still leaves the full journey to the main planner")
end

do
    local start = { x = 0, y = 0, instanceID = 1, uiMapID = 10, region = "start" }
    local landing = { x = 0, y = 0, instanceID = 2, uiMapID = 20, region = "goal" }
    local hop = { x = 90, y = 0, instanceID = 2, uiMapID = 20, region = "goal" }
    local goal = { x = 100, y = 0, instanceID = 2, uiMapID = 21, region = "goal" }
    local crossing = { id = "crossing", kind = "portal", from = start, to = landing, seconds = 5 }
    local transfer = { id = "hop", kind = "portal", from = landing, to = hop, seconds = 5 }
    local walk = { kind = "walk", from = hop, to = goal, path = {hop, goal}, seconds = 2 }
    local complete = { segments = {crossing, transfer, walk}, totalSeconds = 12, scoredSeconds = 14 }
    local prefix = { segments = {crossing}, totalSeconds = 5 }
    for _, outcome in ipairs({"faster", "unproved", "exhausted"}) do
        local allowExact = outcome ~= "unproved"
        local proofCalls, exhaustiveSearch = 0, false
        local plan = APR.NavigationPlanner:Create({
            start = start, goal = goal, walkSpeed = 7, budget = 0, previewAccess = true,
            planWaypointLanding = true, walkingProvider = {}, walkingGoalXY = true,
            data = {
                profile = "retail",
                GetPositionRegion = function(_, point) return point.region end,
                CreateEdgeBuild = function() return Work("catalogue", {crossing, transfer}) end,
                CreateZoneRoute = function() return Work("access", prefix) end,
            },
            taxiData = { CreateEdgeBuild = function() return Work("taxi", {}) end },
            engine = { CreateSearch = function(_, options)
                if #options.edgeGroups == 2 then
                    exhaustiveSearch = true
                    assert(options.provenTimeUpperBound == (allowExact and 14 or nil))
                    if outcome == "exhausted" then return { Step = function() return "no_path" end } end
                    return Work("full", { segments = {}, totalSeconds = 1 })
                end
                proofCalls = proofCalls + 1
                if options.previewRoute then
                    assert(options.goal == goal and options.walkingGoalXY == true)
                    assert(options.edgeGroups[1][2] == transfer, "The landing's local routes reach the exact goal")
                    return Work("proof", allowExact and complete or {segments = {crossing, {
                        kind = "walk", from = landing, to = goal, seconds = 2,
                    }}})
                end
                assert(options.goal == landing and options.walkingGoalXY == nil)
                return Work("fallback", prefix)
            end },
            prepareSegment = function(segment) return segment end,
        })
        for _ = 1, 150 do
            if plan:Step(1, 1) == "ready" then break end
        end
        if allowExact then
            assert(plan.travelPreview == complete.segments and proofCalls == 1)
        else
            assert(plan.travelPreview == prefix.segments and proofCalls == 2,
                "An unproved last walk falls back to a proven crossing")
        end
        assert(plan.status == "ready" and exhaustiveSearch
            and plan.result.totalSeconds == (outcome == "exhausted" and 12 or 1),
            "The fully timed comparison may still replace a provisional route")
    end
end

do
    local function point(x, map, indoors)
        return { x = x, y = 0, z = 12, indoors = indoors, instanceID = 1, uiMapID = map, region = "shared" }
    end
    local start, interior, exterior = point(0, 10, true), point(5, 10, true), point(20, 10, false)
    local gate, goal = point(300, 10, false), point(800, 11, false)
    local exit = { id = "exit", kind = "walk", from = interior, to = exterior, seconds = 2 }
    local transfer = { id = "gate", kind = "portal", from = gate, to = goal, seconds = 6 }
    local other = { id = "unrelated", kind = "portal", from = gate, to = point(10, 30, false), seconds = 4 }
    local edges = { exit, transfer, other }
    local checked
    local job = APR.NavigationPlanner:Create({
        start = start, goal = goal, allowIncumbent = true, walkingProvider = {},
        canWalk = function() return true end,
        data = { CreateEdgeBuild = function() return Work("catalogue", edges) end },
        taxiData = { CreateEdgeBuild = function() return Work("taxi", {}) end },
        engine = { CreateSearch = function(_, options)
            if options.previewRoute then
                local reduced = options.edgeGroups[1]
                assert(#reduced == 2 and reduced[1] == exit and reduced[2] == transfer,
                    "A portal between the requested map layers can join a declared exit in the same region")
                assert(not options.canWalk(start, gate) and not options.canWalk(interior, gate))
                checked = true
            else
                assert(options.edgeGroups[1] == edges and options.canWalk(interior, gate),
                    "An unsuccessful first candidate leaves every approach and portal available")
            end
            return { Step = function() return "no_path" end, GetResult = function() end }
        end },
    })
    for _ = 1, 150 do
        if job:Step(1, 1) ~= "planning" then break end
    end
    assert(checked and job.status == "no_path")
end

do
    local engine = dofile("tests/lua/navigation_engine_fixture.lua").Engine
    local function point(x, indoors)
        return { x = x, y = 0, z = 12, indoors = indoors, instanceID = 1, uiMapID = 10, region = "area" }
    end
    local start, goal = point(0, true), point(400, false)
    local nearDoor, nearOutside = point(10, true), point(300, false)
    local nextDoor, nextOutside = point(30, true), point(200, false)
    local function crossing(id, from, to)
        return { id = id, kind = "walk", from = from, to = to, seconds = 1, measureWalkingCost = true }
    end
    local edges = { crossing("first-door", nearDoor, nearOutside), crossing("second-door", nextDoor, nextOutside),
        { id = "available-shortcut", kind = "portal", from = start, to = goal, seconds = 5 } }
    local provider = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
    local seen, requests = {}, {}
    function provider:CreatePassageJob() error("Same-floor connections use a walking path") end
    function provider:CreatePathJob(from, to)
        local state, points = "ready", { from, to }
        if from == nearOutside and to == goal then
            -- This inexpensive estimate is not an end-to-end proof. The
            -- reduced graph still contains a second directed entrance.
            points.flight = { estimated = true }
        elseif from == nextOutside and to == goal then
            state = self.refuseSecond and "no_path" or state
        end
        seen[from] = (seen[from] or 0) + 1
        return { Step = function(job, maxOperations, milliseconds)
            assert(maxOperations == 1 and milliseconds <= 1)
            job.workLastStep = 1
            return state, { seconds = 3, path = points }
        end }
    end
    local function canWalk(from, to)
        return from == start and (to == nearDoor or to == nextDoor)
            or to == goal and (from == nearOutside or from == nextOutside)
    end
    local request = {
        start = start, goal = goal, walkingProvider = provider, walkingSpeedCeiling = 10,
        batchTerrainWork = true, allowIncumbent = true, canWalk = canWalk,
        data = { CreateEdgeBuild = function() return Work("catalogue", edges) end },
        taxiData = { CreateEdgeBuild = function() return Work("taxi", {}) end },
        engine = { CreateSearch = function(_, options)
            requests[#requests + 1] = options
            return engine:CreateSearch(options)
        end },
        prepareSegment = function(segment) return segment end,
    }
    for _, refuseSecond in ipairs({ false, true }) do
        provider.refuseSecond, seen, requests = refuseSecond, {}, {}
        local plan = APR.NavigationPlanner:Create(request)
        for _ = 1, 500 do
            if plan:Step(1, 1) ~= "planning" then break end
        end
        assert(#requests == 2 and #requests[1].edgeGroups[1] == 2 and requests[2].edgeGroups[1] == edges,
            "Only declared exits enter the first proof search, while all transports enter the comparison")
        assert(seen[nearOutside] and seen[nextOutside], "An unproved cheap approach leaves the next exit eligible")
        assert(plan.status == "ready" and plan.result.segments[1].id == "available-shortcut"
            and plan.result.totalSeconds == 5, "The full comparison can find a shorter route after either outcome")
        if refuseSecond then
            assert(not plan.completePreview and not requests[2].provenTimeUpperBound,
                "Estimated flight and a refused exit cannot set a time bound")
        else
            assert(plan.completePreview and plan.completePreview.segments[2].id == "second-door"
                and #plan.completePreview.segments[3].path == 2 and requests[2].provenTimeUpperBound == 9,
                "A proved alternate exit publishes the complete geometry and bounds only the comparison")
        end
    end
end

do
    local engine = dofile("tests/lua/navigation_engine_fixture.lua").Engine
    local function point(x, world, region)
        return { x = x, y = 0, instanceID = world, region = region }
    end
    local start, entrance = point(0, 1, "outdoor"), point(70, 1, "outdoor")
    local landing, goal = point(630, 1, "outdoor"), point(700, 1, "outdoor")
    start.uiMapID, entrance.uiMapID, landing.uiMapID, goal.uiMapID = 1, 1, 2, 2
    local platform, farPlatform = point(1000, 2, "west"), point(1100, 2, "east")
    local function link(id, kind, from, to, seconds)
        return { id = id, kind = kind, from = from, to = to, seconds = seconds, transitGroup = "fixture" }
    end
    local enter = link("enter", "passage", entrance, platform, 2)
    local ride = link("ride", "tram", platform, farPlatform, 20)
    local exit = link("exit", "passage", farPlatform, landing, 2)
    local shortcut = { id = "shortcut", kind = "portal", from = start, to = goal, seconds = 5 }
    local ferry = { id = "ferry", kind = "boat", from = entrance, to = goal, seconds = 40 }

    for _, case in ipairs({ "faster", "slower", "closed", "missing_exit", "other_transport", "bordered" }) do
        local bordered = case == "bordered"
        goal.uiMapID = bordered and 3 or 2
        local crossing = { id = "border", kind = "walk", from = landing, to = goal, seconds = 12, mandatory = true }
        enter.mandatory = bordered or nil
        ride.seconds = (case == "slower" or case == "other_transport") and 150 or 20
        local edges = { enter, ride, shortcut }
        if case ~= "missing_exit" then edges[#edges + 1] = exit end
        if case == "other_transport" then edges[#edges + 1] = ferry end
        if bordered then edges[#edges + 1] = crossing end
        local terrain = { proveCandidatePaths = true }
        function terrain:RequiresWalkingProof(from, to)
            return from.instanceID == 1 and to.instanceID == 1
        end
        function terrain:CreatePathJob(from, to)
            local seconds
            if from == start and to == goal then seconds = 100 end
            if from == start and to == entrance then seconds = 7 end
            if from == landing and to == goal and case ~= "closed" then seconds = 7 end
            return { Step = function()
                if seconds then return "ready", { path = { from, to }, seconds = seconds } end
                return "no_path"
            end }
        end
        local taxiStarted, preview, status, result
        local function canWalk(from, to)
            return from.instanceID == to.instanceID and from.region == to.region
        end
        local plan = APR.NavigationPlanner:Create({
            start = start, goal = goal, walkSpeed = 10, walkingSpeedCeiling = 10, budget = 0,
            walkingProvider = terrain, batchTerrainWork = true,
            progressiveTravel = true, previewSameWorldTransit = true,
            walkingBorders = bordered,
            data = {
                CreateEdgeBuild = function() return Work("catalogue", edges) end,
                CanWalk = function(_, from, to) return canWalk(from, to) end,
            },
            taxiData = { CreateEdgeBuild = function()
                taxiStarted = true
                return Work("taxi", {})
            end },
            engine = engine,
            canWalk = function(from, to)
                return canWalk(from, to) and (not bordered or from.uiMapID == to.uiMapID)
            end,
            prepareSegment = function(segment) return segment end,
        })
        for _ = 1, 2000 do
            status, result = plan:Step(3, 1)
            if plan.travelPreview and not preview then
                assert(taxiStarted and plan.phase == "taxi", "Publish the proved trip before the full search")
                preview = plan.travelPreview
            end
            if status ~= "planning" then break end
        end
        assert(status == "ready" and result.totalSeconds == 5 and result.segments[1].id == shortcut.id,
            "The complete search can still select a faster alternative")
        if case == "faster" or bordered then
            assert(preview and #preview == 4 and preview[1].path[2] == entrance)
            assert(preview[2].id == enter.id and preview[3].id == ride.id and preview[4].id == exit.id)
            assert(preview[4].to == landing, "The preview ends after leaving the station world")
            if bordered then
                assert(plan.entryWalkPreview[1].path[2] == entrance, "Guide to the verified entrance during border proof")
            end
        elseif case == "other_transport" then
            assert(preview and #preview == 2 and preview[2] == ferry, "Keep the early boat fallback")
        else
            assert(not preview, "No tram guidance for " .. case)
        end
    end
end
