-- A build shares observations across preparations, departures and search nodes.
local fixture = dofile("tests/lua/navigation_fixture.lua")
fixture:Load({})
local library = LibStub("LibAPRNavigation-1.0")
local from = { space = "world", instanceID = 1, uiMapID = 1, x = 0, y = 0 }
local to = { space = "world", instanceID = 1, uiMapID = 2, x = 10, y = 0 }

local function navigator(profile, env, requirements, count)
    local connections = {}
    for i = 1, count do
        connections[i] = { id = "gate-" .. i, kind = "portal", from = from, to = to, requirements = requirements }
    end
    library:RegisterData(profile, "gates", { connections = connections })
    return library:New({ profile = profile, environment = env })
end

do
    local reads, env = {}, {}
    local function observe(name, id, answer)
        reads[name] = 0
        env[name] = function(...)
            assert(select("#", ...) == (id == nil and 0 or 1) and (...) == id, name)
            reads[name] = reads[name] + 1
            return answer
        end
    end
    observe("isQuestCompleted", 42, true)
    observe("getCurrencyQuantity", 5, 10)
    observe("getSkillLevel", 5, 30)
    observe("getReputationStanding", 5, 4)
    observe("getReputationAmount", 5, 3200)
    observe("getReputationProgressAmount", 5, 200)
    observe("isSpellKnown", 5, true)
    observe("isChromieTimeActive", nil, false)
    observe("getChromieTimeID", nil, 7)
    local nav = navigator("shared", env, {
        quest = 42, currency = { id = 5, amount = 10 }, skill = { id = 5, min = 30 },
        reputation = { id = 5, standing = 4, minStandingAmount = 200, minAmount = 3100, maxAmount = 3300 },
        spellKnown = 5, spell = 5, chromieTime = false, chromieTimeID = 7,
    }, 100)
    local edges = nav:BuildEdges({ start = from })
    assert(#edges == 100)
    assert(edges[1].canStart(to), "A different simulated map still shares the character reads")
    for name, count in pairs(reads) do
        assert(count == 1, name .. " read " .. count .. " times")
    end
end

do
    local reads, quantity = 0, 10
    local nav = navigator("changing", {
        getCurrencyQuantity = function()
            reads = reads + 1
            local answer = quantity
            quantity = 0
            return answer
        end,
    }, { currency = { id = 5, amount = 10 } }, 2)
    local build = nav:CreateEdgeBuild({ start = from })
    assert(build:Step(1) == "planning" and #build.edges == 1 and reads == 1,
        "Preparation and the fixed departure must agree even if the next observation changes")
    local canStart = build.edges[1].canStart
    assert(canStart(from, true) == false and reads == 2)
    quantity = nil
    assert(canStart(from, true) == nil and reads == 3)
    quantity = 10
    assert(canStart(from, true) == true and reads == 4)
    local fresh, metadata = nav:BuildEdges({ start = from })
    assert(#fresh == 0 and not metadata.waitingData and reads == 5)
    quantity = nil
    fresh, metadata = nav:BuildEdges({ start = from })
    assert(#fresh == 0 and metadata.waitingData and #metadata.blockedEdges == 2 and reads == 6)
    assert(metadata.blockedEdges[1].pendingData and metadata.blockedEdges[2].pendingData)
    assert(build:Step(1) == "ready" and #build.edges == 2 and canStart(to) and reads == 6,
        "Live checks and other builds cannot replace the first build's observations")
end

do
    local known, reads = false, 0
    local nav = navigator("spells", {
        isSpellKnown = function()
            reads = reads + 1
            return known
        end,
    }, { spellKnown = 9 }, 2)
    local edges, metadata = nav:BuildEdges()
    assert(#edges == 0 and not metadata.waitingData and reads == 1, "False is a definite denial")
    known = nil
    edges, metadata = nav:BuildEdges()
    assert(#edges == 0 and metadata.waitingData and reads == 2, "An unknown spell stays pending")
    known = true
    assert(#nav:BuildEdges() == 2 and reads == 3)
end

do
    local reads, position = 0, { uiMapID = 3 }
    local nav = navigator("positions", {
        getDynamicPosition = function(...)
            reads = reads + 1
            if select("#", ...) == 0 then return end
            local key = ...
            if key == nil then return nil end
            if key == "bind" then return nil, false end
            return position
        end,
    }, nil, 0)
    local query = nav:CreatePlanningSnapshot().env.getDynamicPosition
    for _ = 1, 2 do
        assert(select("#", query()) == 0)
        assert(select("#", query(nil)) == 1 and query(nil) == nil)
        local location, pending = query("bind")
        assert(location == nil and pending == false)
        assert(query("camp") == position, "Single table results retain their identity")
    end
    assert(reads == 4)
end

do
    local reads, usable = 0, false
    local nav = navigator("actions", {
        getActionUsabilityIgnoringCooldown = function() return usable end,
        getActionUsability = function(kind, id, ...)
            reads = reads + 1
            if kind == "item" then return nil, "pending_data" end
            if id == 8 then return true end
            if select("#", ...) > 0 then return nil, ..., false, nil end
            if usable then return true end
            return false, "cooldown"
        end,
    }, nil, 0)
    local snapshot = nav:CreatePlanningSnapshot()
    local function checkExtra(expected, ...)
        local first, extra, flag = ...
        assert(select("#", ...) == 4 and first == nil and extra == expected and flag == false and select(4, ...) == nil)
    end
    for _ = 1, 2 do
        local allowed, reason = snapshot:GetActionUsability("spell", 7)
        assert(allowed == false and reason == "cooldown")
        allowed, reason = snapshot:GetActionUsability("item", 7)
        assert(allowed == nil and reason == "pending_data")
        assert(snapshot:GetActionUsability("spell", 8))
        checkExtra(nil, snapshot.env.getActionUsability("spell", 7, nil))
        checkExtra(false, snapshot.env.getActionUsability("spell", 7, false))
    end
    assert(reads == 5, "Every distinct argument list has its own result")
    usable = true
    assert(nav:GetActionUsability("spell", 7) == true)
    assert(nav:GetActionUsability("spell", 7, nil, true) == true)
    usable = false
    assert(nav:GetActionUsability("spell", 7) == false and reads == 7, "Execution checks remain live")
    assert(nav:GetActionUsability("spell", 7, nil, true) == false)
end

do
    local now, reads = 9, 0
    local nav = navigator("timed", {
        clock = function() return now end,
        getServerTime = function() return now end,
        getSkillLevel = function() reads = reads + 1; return 10 end,
    }, { all = { { skill = { id = 1, min = 10 } }, { notCondition = { minTime = 10 } } } }, 1)
    local build = nav:CreateEdgeBuild({ start = from })
    local status, edges = build:Step(1)
    assert(status == "ready" and #edges == 1 and edges[1].canStart(from))
    assert(build.snapshot.env.clock() == 9)
    now = nil
    assert(edges[1].canStart(from) == nil, "Lost server time cannot reuse the previous departure result")
    now = 10
    assert(build.snapshot.env.clock() == 10)
    assert(edges[1].canStart(from) == false and edges[1].canStart(from, true) == false)
    assert(reads == 2, "Only live validation refreshes the skill while server time advances")
end
