-- Synthetic gates and a deterministic millisecond clock. One direct gate
-- observation costs one operation, independently of the discovery worker.
local fixture = dofile("tests/lua/navigation_fixture.lua")
fixture:Load({})
local Lib = LibStub("LibAPRNavigation-1.0")
local destination = { uiMapID = 30, instanceID = 1, x = 7, y = 8 }
local function gate(id)
    return { id = "gate" .. id, from = { uiMapID = 10 }, blockedRequirements = { quest = id } }
end
local function recipe(id)
    return {
        id = "source" .. id,
        goal = { key = "quest", value = id },
        steps = { { kind = "interact", npcID = id, positionOptional = true, completeWhen = { quest = id } } },
    }
end
local function start(count, cost, recipes)
    local probe = { time = 0, ticks = 0, reads = {}, done = {} }
    local function clock()
        probe.ticks = probe.ticks + 1
        return probe.time + probe.ticks * (probe.tickCost or 0)
    end
    local data = Lib:New({
        profile = "unlock-budget",
        environment = {
            getCharacter = function() return { mapID = 20 } end,
            isQuestCompleted = function(id)
                probe.time = probe.time + (cost or 0)
                table.insert(probe.reads, id)
                return probe.done[id] == true
            end,
        },
    })
    data.unlockRoutes = recipes or {}
    local blockers = {}
    for id = 1, count do blockers[id] = gate(id) end
    return data:CreateUnlockSession({
        blockers = blockers,
        destination = destination,
        clock = cost and clock,
    }), probe
end
local function finish(run, operations, milliseconds, limit)
    for _ = 1, limit do
        local status, action, original = run:Step(operations, milliseconds)
        if status ~= "planning" then return status, action, original end
    end
    error("Blocker observations starved unlock work")
end

do
    local run, probe = start(128, 0.05)
    local build = run.build
    assert(run:Step(0, 1) == "planning" and run:Step(4096, 0) == "planning")
    assert(run:Step(0.9, 1) == "planning" and run:Step(1, -1) == "planning")
    assert(probe.ticks == 0 and #probe.reads == 0)
    for index = 1, 2 do
        assert(run:Step(1, 1) == "planning")
        assert(#probe.reads == index and probe.reads[index] == index)
    end
    probe.time = 0
    assert(run:Step(4096, 1) == "planning")
    assert(#probe.reads == 22 and probe.reads[22] == 22, "Stop at the first elapsed deadline")
    run:Cancel()
    local ticks = probe.ticks
    assert(run:Step(4096, 1) == "cancelled" and probe.ticks == ticks and #probe.reads == 22)
    assert(build.status == "cancelled" and not build.worker)
end

for _, duringDiscovery in ipairs({ false, true }) do
    local run, probe = start(3, 0)
    local build = run.build
    if duringDiscovery then
        function run.data:GetRequirementFailures() run:Cancel() end
    else
        run.data.env.isQuestCompleted = function()
            run:Cancel()
            return true
        end
    end
    assert(run:Step(64, 1) == "cancelled", "A synchronous observation can retire the session")
    local ticks = probe.ticks
    assert(build.status == "cancelled" and not build.worker and not run.plan)
    assert(run:Step(64, 1) == "cancelled" and probe.ticks == ticks)
end

do
    local recipes = {}
    for id = 1, 100 do recipes[id] = recipe(id) end
    local run, probe = start(3, nil, recipes)
    local build = run.build
    assert(run:Step(5, 0) == "planning" and #probe.reads == 0)
    assert(run:Step(5, 1) == "planning")
    assert(#probe.reads == 3 and build.workLastStep == 2, "Only unused operations reach the worker")
    probe.done[2] = true
    local status, action, original = finish(run, 1, 1, 8)
    assert(status == "resume" and not action and original.x == 7)
    assert(build.status == "cancelled", "Observe a newly opened gate during catalogue indexing")

    run, probe = start(3, 0.25)
    assert(run:Step(4096, 1) == "planning")
    assert(probe.time == 1 and run.build.workLastStep == 1, "The worker shares the original deadline")
    assert(#probe.reads == 4 and probe.reads[4] == 1, "A single failure needs only one observation")

    -- Check the entire search, including the last sweep before publication.
    -- The exact binary fraction keeps the clock deterministic across frames.
    run, probe = start(128, 0.0625)
    for _ = 1, 200 do
        local before = probe.time
        status = run:Step(4096, 1)
        assert(probe.time - before <= 1, "The worker reread a quest after the deadline")
        if status ~= "planning" then break end
    end
    assert(status == "missing_data", "Unsolved requirements must terminate")
end

-- A clock coarser than the grant must still let the first operation through.
-- Change observations after discovery but before it can publish its result.
local function awaitDiscovery(run, probe)
    local build = run.build
    probe.tickCost = 1
    for _ = 1, 100 do
        assert(run:Step(4096, 0.01) == "planning")
        if build.status == "ready" then return end
    end
    error("No discovery progress with a coarse clock")
end
do
    local run, probe = start(2, 0, { recipe(2) })
    awaitDiscovery(run, probe)
    probe.done[1] = true
    assert(run:Step(4096, 0.01) == "resume" and not next(run.selectedRecipes))

    local source = recipe(1)
    source.availability = { quest = 7 }
    run, probe = start(1, 0, { source })
    awaitDiscovery(run, probe)
    probe.done[7] = true
    run:Retry()
    local status, action = finish(run, 4096, 0.01, 100)
    assert(status == "action" and action.npcID == 1, "Retry discards obsolete missing data before publication")
end

do
    local run, probe = start(4, 1)
    assert(run:Step(64, 1) == "planning" and #probe.reads == 1)
    probe.done[1] = true
    run:Retry()
    assert(run:Step(1, 1) == "resume", "Retry invalidates a suspended check")
    assert(#probe.reads == 2 and probe.reads[2] == 1)
    assert(run:Step(0, 0) == "resume" and #probe.reads == 2)

    run, probe = start(4)
    run.blockers[1].blockedActions = { "unavailable" }
    run.blockers[2].blockedRequirements = nil
    run.blockers[3].blockedRequirements = { mapID = 20 }
    run.blockers[4].blockedRequirements = { mapID = 10 }
    probe.done[1] = true
    for _ = 1, 3 do assert(run:Step(1, 1) == "planning") end
    assert(run:Step(1, 1) == "resume" and #probe.reads == 0, "Only departure-map requirements authorize access")

    run, probe = start(6)
    for _, edge in ipairs(run.blockers) do edge.blockedActions = { "unavailable" } end
    assert(run:Step(7, 1) == "planning" and run.build.status == "planning")
    assert(finish(run, 1, 1, 30) == "missing_data" and #probe.reads == 0)
end

for _, cost in ipairs({ false, 1 }) do
    local run, probe = start(12, cost, { recipe(1), recipe(20) })
    local operations = cost and 4096 or 1
    local status, action = finish(run, operations, 1, 250)
    assert(status == "action" and action.npcID == 1)
    assert(run:BeginDetour({ gate(20) }))
    local before = #probe.reads
    assert(run:Step(operations, 1) == "planning" and #probe.reads == before + 1)
    status, action = finish(run, operations, 1, 100)
    assert(status == "action" and action.npcID == 20, "Parent checks must leave work for the child")
    probe.done[20] = true
    local original
    status, action, original = finish(run, operations, 1, 20)
    assert(status == "action" and action.npcID == 1 and original.uiMapID == 30 and not run.child)
    probe.done[20] = false
    assert(run:BeginDetour({ gate(20) }))
    local child = run.child
    probe.done[1] = true
    assert(run:Step(operations, 1) == "resume" and child.status == "cancelled")
end

do
    local source = recipe(1)
    source.steps = { { kind = "accept", questID = 3, positionOptional = true } }
    local run, probe = start(1, nil, { source })
    run.data.env.isQuestAvailable = function() return true end
    assert(finish(run, 64, 1, 100) == "action")
    assert(run:BeginDetour({ gate(2) }, { clock = function() return #probe.reads end }))
    local child = run.child
    probe.done[3] = true
    for _ = 1, 5 do
        local before = #probe.reads
        assert(run:Step(64, 1) == "planning")
        assert(#probe.reads <= before + 1, "Parent goal and acceptance checks share the same deadline")
        if not run.child then break end
    end
    assert(not run.child and child.status == "cancelled")
end
