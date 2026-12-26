local F = dofile("tests/lua/terrain_walking_cost_fixture.lua")
local near = F.near

for _, retail in ipairs({ false, true }) do
    local provider, register, point, unit, engine = F.walking(retail)
    local function route(a, b, style, faction, waterWalking, danger)
        local context = { faction = faction or "Alliance", style = style or "balanced",
            waterWalking = waterWalking, danger = danger, walkSpeed = 10, clock = function() return 0 end,
            walkSpeedFor = function(_, target)
                if target.mode == "swim" then return 5, "swim" end
                return 10
            end }
        local job = provider:CreatePathJob(a, b, context)
        local status, result = F.finish(job, 2)
        assert(status == "ready", job.error or status)
        assert(retail and result.path.baseGrid or not retail and result.path.foreverBase)
        assert(result.path.walkingCosts and result.path.walkingCosts.style == context.style)
        local state, batch = F.finish(provider:CreateCostJob(a, { b }, context), 2)
        assert(state == "ready" and batch.costs[1].state == "ready")
        near(batch.costs[1].seconds, result.seconds)
        near(batch.costs[1].weightedSeconds, result.weightedSeconds)
        return result
    end

    -- One full strip must be crossed. A straight line would touch eight
    -- hostile cells. The detour should only cross the final one.
    local start, goal = point(1, 2), point(12, 2)
    register(function(x, y)
        return (x == 10 or y == 2 and x >= 3 and x <= 10) and 16 or 0
    end)
    for _, style in ipairs({ "balanced", "fastest" }) do
        local result = route(start, goal, style)
        local path, cost, exposure = result.path, 0, 0
        assert(#path > 2 and path.lastHostileIndex)
        for i = 2, #path do
            local p = path[i]
            cost, exposure = cost + p.walkingCost, exposure + (p.hostileDistance or 0)
            if p.hostileDistance then assert(i <= path.lastHostileIndex) end
        end
        assert(path[path.lastHostileIndex].terrainFaction == "Alliance")
        near(exposure, unit)
        near(cost, result.yards + 19 * unit)
        near(result.seconds, result.yards / 10)
        near(result.weightedSeconds, cost / 10)
        assert(provider:CanFollowWalkingSegment(start, goal, "outdoor"),
            "The geometry query still reports a physically clear chord")
        local friendly = route(start, goal, style, "Horde")
        assert(#friendly.path == 2 and not friendly.path.lastHostileIndex)
        near(friendly.weightedSeconds, 11 * unit / 10)
    end

    -- A parallel road is cheaper even though it takes more real time.
    register(function(_, y) return y == 3 and 1 or 0 end)
    local direct, road = route(start, goal, "fastest"), route(start, goal, "roads")
    assert(#direct.path == 2 and #road.path > 2 and road.seconds > direct.seconds)
    local cost = 0
    for i = 2, #road.path do cost = cost + road.path[i].walkingCost end
    assert(cost < 8 * unit, "Simplification discarded the cheaper road")
    near(road.weightedSeconds, road.seconds)

    -- Two partial hostile cells and a swimming interval. Clipped ends must
    -- agree in both directions. Water walking changes time but not exposure.
    register(function(x) return (x == 3 or x == 5) and 16 or 0 end,
        function(x) return x == 4 and 32 or 16 end)
    local a, b = point(2.75, 4), point(5.25, 4)
    assert(engine.SegmentCost(a.instanceID, a, b, { profile = "Alliance" }) == nil,
        "A live cost query cannot decode a cold page")
    for _, walking in ipairs({ false, true }) do
        local result = route(a, b, "balanced", "Alliance", walking)
        local wetSeconds = unit / (walking and 10 or 5)
        near(result.seconds, 1.5 * unit / 10 + wetSeconds)
        near(result.weightedSeconds, 30 * unit / 10 + wetSeconds)
        for _, reverse in ipairs({ false, true }) do
            local price, danger, initial = engine.SegmentCost(a.instanceID, reverse and b or a, reverse and a or b,
                result.path.walkingCosts)
            near(price, (walking and 31 or 32) * unit)
            near(danger, 1.5 * unit)
            near(initial, .75 * unit)
        end
    end

    -- A bridge sits twelve yards above two hostile cells.
    register(function() return 16 end, nil, function(data)
        data.class[1] = data.class[1] .. "AA"
        if retail then
            local floor = "BB" .. F.number(2060, 2)
            data.floor[1] = "AAC" .. "AAB" .. floor .. "AE" .. "AAC" .. floor .. "AI" .. "AAA"
        else
            data.floor[1] = "CBA" .. "BBBB" .. F.number(24, 1) .. "A" .. "AEAI" .. "A"
        end
    end)
    local upper = route(point(0, 1, 12), point(0, 2, 12))
    local lower = route(point(0, 1), point(0, 2))
    assert(not upper.path.lastHostileIndex and lower.path.lastHostileIndex == 2)
    near(upper.weightedSeconds, unit / 10)
    near(lower.weightedSeconds, 20 * unit / 10)

    register(function() return 16 end, nil, function(data)
        data.hubs = { { side = "Horde", disks = { { start.x, start.y, 1 } } } }
    end)
    local leaving = route(start, goal)
    assert(leaving.path.walkingCosts.homeHub and not leaving.path.lastHostileIndex)
    near(leaving.weightedSeconds, leaving.seconds)

    if not retail then
        -- Level-based terrain danger is independent of faction exposure.
        register(nil, nil, function(data) data.zone = { string.rep("AB", 256) } end)
        local risky = route(start, goal, "fastest", "Horde", false, { [1] = 3 })
        assert(not risky.path.lastHostileIndex)
        near(risky.weightedSeconds, 33 * unit / 10)
        near(engine.SegmentCost(start.instanceID, start, goal, risky.path.walkingCosts), 33 * unit)
        local safe = route(start, goal, "fastest", "Horde")
        near(engine.SegmentCost(start.instanceID, start, goal, safe.path.walkingCosts), 11 * unit)
    end
end
