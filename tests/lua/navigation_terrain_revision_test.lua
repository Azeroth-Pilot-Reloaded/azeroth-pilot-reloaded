local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local lib = F.load()
dofile("APR-Core/libs/LibAPRNavigation-1.0/Search.lua")
function GetBuildInfo() return "99.0.0", "1", nil, 990000 end
assert(lib:MatchesGeneratedTerrain("retail", "99.0.0.1"))

local function point(x, world)
    local p = F.point(x, 1, 0)
    p.instanceID, p.region, p.uiMapID = world or p.instanceID, "camp", 1
    return p
end
local start, goal = point(1), point(6)
local world = start.instanceID
local function register(id, revision, data)
    data = data or F.map()
    data.format = 3
    lib:RegisterTerrainData("retail", id, data, revision, true)
end
local function wall()
    return F.map({ wall = true, disconnected = true })
end
register(world, 2)
local owner = setmetatable({ profile = "retail", env = {} }, lib.Instance)
local provider = assert(owner:GetWalkingProvider())
local function search(options)
    options = options or {}
    options.start, options.goal = options.start or start, options.goal or goal
    options.walkingProvider = options.walkingProvider or provider
    options.walkingSpeedCeiling = options.walkingSpeedCeiling or 7
    options.batchTerrainWork = options.batchTerrainWork ~= false
    return lib.Engine:CreateSearch(options)
end
local function pause(job, reached)
    for _ = 1, 10000 do
        local status, result = job:Step(1, 10)
        assert(status == "planning" and not result and (job.workLastStep or 0) <= 1, status)
        if reached(job) then return end
    end
    error("Search did not reach the requested suspension point")
end
local function proved(job)
    return job.walkingProofs and job.walkingProofs[1]
end
local function openWalk(job)
    local status, result = F.finish(job, 1)
    assert(status == "ready" and #result.segments == 1, status)
    local segment = result.segments[1]
    assert(segment.kind == "walk" and segment.path and #segment.path >= 2)
    F.near(result.totalSeconds, 5 * F.cellSize / 7)
    return segment.path
end

-- An ignored declaration or an unrelated world must preserve the suspended
-- worker as well as a completed proof awaiting materialization.
do
    local job = search()
    pause(job, function(s) return s.terrainJob and s.terrainJob.workLastStep > 0 end)
    local active = job.terrainJob
    register(world, 1, wall())
    register(world + 1, 1, wall())
    pause(job, proved)
    assert(active.status == "ready")
    local path = proved(job).path
    register(world, 2, wall())
    register(world + 1, 2)
    assert(openWalk(job) == path, "The original proof should still be used")
end

-- Audit 06. Replace the tile after pricing, then again while the new
-- search is still computing its first cost. Both searches must finish.
do
    local elapsed = 0
    local function clock()
        elapsed = elapsed + 0.125
        return elapsed
    end
    local job = search({ clock = clock })
    pause(job, proved)
    register(world, 3, wall())
    assert(job:Step(0, 10) == "planning" and job.workLastStep == 0)
    assert(job:Step(10, 0) == "planning" and job.workLastStep == 0)
    assert(job:Step(1, 10) == "planning" and job.workLastStep == 1)
    elapsed = 0
    assert(job:Step(1000, 1) == "planning" and elapsed <= 1.125 and job.workLastStep <= 8)
    assert(F.finish(job, 1) == "no_path" and not job:GetResult())
    assert(F.finish(search()) == "no_path")
    register(world, 4, wall())
    job = search({ batchTerrainWork = false })
    pause(job, function(s) return s.terrainJob and s.terrainJob.workLastStep > 0 end)
    local old = job.terrainJob
    register(world, 5)
    openWalk(job)
    assert(old.status == "cancelled" and not old.co)
end

-- A complete provisional route can survive the underlying search. The
-- controller retries a cancelled planner with fresh inputs, including when
-- replacement happens while the final queue is being assembled.
do
    APR = {}
    dofile("APR-Core/features/navigation/NavigationPlanner.lua")
    local boat = { kind = "boat", from = start, to = goal, seconds = 90 }
    local function plan()
        return APR.NavigationPlanner:Create({
            engine = lib.Engine, start = start, goal = goal, walkingProvider = provider,
            walkSpeed = 7, walkingSpeedCeiling = 14, batchTerrainWork = true, allowIncumbent = true,
            data = { profile = "retail", BuildEdges = function() return { boat }, {} end },
            taxiData = { BuildEdges = function() return {}, {} end },
            prepareSegment = function(segment) return segment end,
        })
    end
    local pending, preview, queued = plan(), plan(), plan()
    pause(pending, function(h) return h.phase == "search" and proved(h.active) end)
    pause(preview, function(h) return h.completePreview end)
    for _ = 1, 10000 do
        assert(queued:Step(1, 10) == "planning")
        if queued.phase == "queue" then break end
    end
    assert(queued.phase == "queue")
    assert(preview.completePreview.segments[1].kind == "walk")
    assert(queued.result.segments[1].kind == "walk")
    register(world + 1, 3, wall())
    assert(preview:Step(1, 10) == "planning" and preview.completePreview)
    register(world, 6, wall())
    for _, job in ipairs({ pending, preview, queued }) do
        local status, result = job:Step(1, 10)
        assert(status == "cancelled" and not result and not job:GetResult())
        assert(not job.active and not job.completePreview and not job.travelPreview)
    end
    local host = plan()
    local status, result
    for _ = 1, 10000 do
        status, result = host:Step(1, 10)
        if status ~= "planning" then break end
    end
    assert(status == "ready" and #result.queue == 1 and result.queue[1].kind == "boat")
    assert(result.totalSeconds == 90)
end

-- A synchronous callback can replace the tile inside the last grant.
-- Do not return the old path even when the grant could finish the search.
do
    local id = world + 4
    register(id, 1)
    local changed = false
    local function speed()
        if not changed then
            changed = true
            register(id, 2, wall())
        end
        return 7
    end
    local job = search({ start = point(1, id), goal = point(6, id), walkSpeedFor = speed })
    assert(job:Step(10000, 10) == "planning" and changed and not job:GetResult())
    assert(F.finish(job, 1) == "no_path")
end

-- Shared previews cache refusals too. A positive proof must keep its
-- identity within a revision, and neither answer may survive replacement.
do
    local evidence = { rows = {}, count = 0, points = 0 }
    local options = { walkingEvidence = evidence, previewRoute = true }
    assert(F.finish(search(options)) == "no_path" and evidence.count == 1 and evidence.points == 0)
    register(world, 7)
    local path = openWalk(search(options))
    assert(evidence.count == 1 and evidence.points == #path)
    options.previewRoute = false
    register(world + 1, 4, wall())
    assert(openWalk(search(options)) == path)
    local early = { path = path, score = 5 * F.cellSize / 7, seconds = 5 * F.cellSize / 7 }
    assert(openWalk(search({ earlyWalkingProof = early })) == path)
    local exit = { kind = "walk", from = start, to = goal, path = path, seconds = early.seconds }
    local resumed = { resumedExit = exit, edges = { exit }, canWalk = function() return false end }
    assert(openWalk(search(resumed)) == path)
    register(world, 8, wall())
    assert(F.finish(search(options)) == "no_path")
    assert(F.finish(search({ earlyWalkingProof = early })) == "no_path")
    assert(F.finish(search(resumed)) == "no_path")
    options.provenTimeUpperBound = early.score
    options.edges = { { kind = "boat", from = start, to = goal, seconds = 90 } }
    local status, result = F.finish(search(options))
    assert(status == "ready" and result.totalSeconds == 90, "The preview's bound expired with its path")
end

-- Replacing the departure world retires both an approach to a portal
-- and a complete candidate still being compared in another search.
do
    local id = world + 3
    register(id, 1)
    local a, b = point(1, id), point(6, id)
    a.region, b.region = "port", "port"
    local comparison = search({ start = a, goal = b, allowIncumbent = true, walkingSpeedCeiling = 14 })
    pause(comparison, function(s) return s.incumbent end)
    local departure = search({ start = a, previewEntryWalk = true,
        edges = { { kind = "portal", from = b, to = goal, seconds = 2 } } })
    pause(departure, function(s) return s.entryWalkProof and s.entryWalkPreview end)
    register(id, 2, wall())
    for _, job in ipairs({ comparison, departure }) do
        assert(job:Step(1, 10) == "planning" and not job.incumbent and not job.entryWalkPreview)
        assert(F.finish(job, 1) == "no_path")
    end
end

-- The first declaration can retire a cached estimate. Completing a partial
-- pack is also a real replacement even at the same declared revision.
do
    local id = world + 2
    local options = { start = point(1, id), goal = point(6, id) }
    local job = search(options)
    pause(job, function(s) return s.assembly end)
    register(id, 1, wall())
    assert(F.finish(job, 1) == "no_path")
    Enum = { CompressionMethod = { Zlib = 1 } }
    C_EncodingUtil = { DecompressString = function(bytes) return bytes end }
    local partial = F.map()
    partial.partialTerrain, partial.blocks = true, "zlib"
    partial.packed, partial.grid = { grid = { { partial.grid[1] } } }, nil
    register(id, 2, partial)
    job = search(options)
    pause(job, proved)
    register(id, 2, wall())
    assert(F.finish(job, 1) == "no_path")
end

-- Providers without revision support keep their existing sharing contract.
do
    local calls = 0
    local custom = { proveCandidatePaths = true, RequiresWalkingProof = function() return true end }
    function custom:CreatePathJob(from, to)
        calls = calls + 1
        return { Step = function() return "ready", { path = { from, to }, seconds = 5 * F.cellSize / 7 } end }
    end
    local options = { walkingProvider = custom, previewRoute = true,
        walkingEvidence = { rows = {}, count = 0, points = 0 } }
    local path = openWalk(search(options))
    register(world, 9)
    options.previewRoute = false
    assert(openWalk(search(options)) == path and calls == 1)
end
