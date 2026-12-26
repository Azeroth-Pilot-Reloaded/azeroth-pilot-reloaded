-- SPDX-License-Identifier: GPL-3.0-or-later
local Lib = LibStub("LibAPRNavigation-1.0")
-- Both clients use the same multi-source floor search, entrance graph,
-- refinement and guidance. Only the tile reader and collision proofs differ.
local Engine = Lib._TerrainNamespace and Lib._TerrainNamespace.RetailBase or Lib.ForeverNavigation
local Data, Detail = Engine.Data, Engine.Detail
local floor, abs, sqrt = math.floor, math.abs, math.sqrt
local huge, min, max = math.huge, math.min, math.max
local dx, dy = { [0] = 1, -1, 0, 0, 1, 1, -1, -1 }, { [0] = 0, 0, 1, -1, 1, -1, 1, -1 }
local opposite = { [0] = 1, 0, 3, 2, 7, 6, 5, 4 }
local directions, flags = {}, {}
for d = 0, 7 do
    directions[(dx[d] + 1) * 3 + dy[d] + 1] = d
    flags[d] = {}
    for mask = 0, 255 do flags[d][mask] = floor(mask / 2 ^ d) % 2 == 1 end
end

local diagonal = sqrt(2)
local function noWork() end

local function journeyPoint(st, point, fallback)
    if point and point.instanceID == st.world then return point end
    return fallback
end

local function levelWeights(st, level, from, to)
    local zones = st.geography and st.geography.walkingZones
    if type(level) ~= "number" or level <= 0 or not zones then return end
    local first, last = Data.ZoneAt(st, from) or 0, Data.ZoneAt(st, to) or 0
    if st.dangerLevel ~= level then
        st.dangerLevel, st.dangerByZone = level, {}
    end
    local key = first .. ":" .. last
    local weights = st.dangerByZone[key]
    if weights == nil then
        local priced = {}
        for zone, entry in pairs(zones) do
            local minimum = entry.minimumLevel
            if minimum and zone ~= first and zone ~= last and minimum >= level + 4 then
                priced[zone] = minimum > level + 10 and 20 or 3
            end
        end
        weights = next(priced) and priced or false
        st.dangerByZone[key] = weights
    end
    return weights or nil
end

local function hostileHub(st, point, faction)
    if not point or (faction ~= "Alliance" and faction ~= "Horde") then return false end
    for _, hub in ipairs(st.data.hubs or {}) do
        if (hub.side == "Alliance" or hub.side == "Horde") and hub.side ~= faction then
            for _, disk in ipairs(hub.disks or {}) do
                if (point.x - disk[1]) ^ 2 + (point.y - disk[2]) ^ 2 <= disk[3] ^ 2 then return true end
            end
        end
    end
    return false
end

local function routeOptions(st, from, to, options)
    local resolved = {}
    for key, value in pairs(options) do resolved[key] = value end
    local origin = journeyPoint(st, options.walkingOrigin, from)
    local goal = journeyPoint(st, options.walkingGoal, to)
    if resolved.danger == nil then resolved.danger = levelWeights(st, options.level, origin, goal) end
    if options.dangerOverrides then
        local weights = {}
        for zone, factor in pairs(resolved.danger or {}) do weights[zone] = factor end
        for zone, factor in pairs(options.dangerOverrides) do weights[zone] = factor end
        resolved.danger = weights
    end
    if resolved.homeHub == nil then
        local faction = options.profile
        resolved.homeHub = hostileHub(st, from, faction) or hostileHub(st, to, faction)
            or (origin ~= from and hostileHub(st, origin, faction))
    end
    return resolved
end

local function setRates(ctx, options)
    ctx.profile = not options.homeHub and options.profile or nil
    ctx.land, ctx.enemy = Lib.GetTerrainLandPrices(options.style, ctx.profile)
    ctx.swim = options.waterWalking and 1 or ctx.st.data.swim
    ctx.waterWalking, ctx.danger = options.waterWalking, Data.Zone and options.danger
end

local function context(st, options, work)
    options = options or {}
    local ctx = { st = st, work = work, homeHub = options.homeHub, allowLifts = options.allowLifts ~= false,
        style = options.style, batch = options.batch }
    setRates(ctx, options)
    ctx.minimum = min(1, ctx.land[1])
    ctx.profileIndex = ctx.profile == "Alliance" and 3 or ctx.profile == "Horde" and 6 or 9
    return ctx
end

local function tileAt(ctx, key)
    local tile, missing = Data.Grid(ctx.st, key, ctx.work)
    if missing then ctx.unavailable = true end
    return tile
end

local function graphAt(ctx, key)
    local graph, missing = Data.Graph(ctx.st, key, ctx.work)
    if missing then ctx.unavailable = true end
    return graph
end

local function wet(tile, node) return floor(tile.bits[node] / 16) == 2 end
local function base(tile, node) return tile.base[node] or node end

local function outgoing(st, key, graph, index, edge)
    local bytes, p = graph.bytes, graph.offsets[index] + 14 * edge
    local offset = Data.Digit(bytes:byte(p))
    local nextKey = key + (floor(offset / 3) - 1) * st.ny + offset % 3 - 1
    return nextKey, Data.Number(bytes, p + 1, 2), bytes, p
end

local function across(ctx, tile, node, other, nextNode)
    local graph, target = graphAt(ctx, tile.key), graphAt(ctx, other.key)
    if not graph or not target then return false end
    local cell, nextCell = base(tile, node), base(other, nextNode)
    for i = 0, graph.count - 1 do
        if ctx.work then ctx.work() end
        local at, layer, _, degree = Data.Entrance(graph, i)
        if at == cell and Data.Layer(tile, at, layer) == node then
            for edge = 0, degree - 1 do
                local key, index = outgoing(ctx.st, tile.key, graph, i, edge)
                if key == other.key then
                    local endCell, endLayer = Data.Entrance(target, index)
                    if endCell == nextCell and Data.Layer(other, endCell, endLayer) == nextNode then return true end
                end
            end
        end
    end
    return false
end

local function danger(ctx, key, cell)
    if not ctx.danger then return 1 end
    local zone = Data.Zone(ctx.st, key, cell)
    local value = zone and ctx.danger[zone]
    return type(value) == "number" and value > 1 and value < huge and value or 1
end

local function price(ctx, tile, node)
    return ctx.land[tile.class[node] or 0] * danger(ctx, tile.key, base(tile, node))
end

local function side(tile, a, other, b, d)
    if not tile.z[a] or not other.z[b] then return false end
    if d == 0 then return not flags[0][tile.bits[a]] end
    if d == 1 then return not flags[0][other.bits[b]] end
    if d == 2 then return not flags[1][tile.bits[a]] end
    return not flags[1][other.bits[b]]
end

local function landTile(ctx, tile, x, y)
    local key, cell = Data.Locate(ctx.st, x, y)
    if not key then return end
    local other = key == tile.key and tile or tileAt(ctx, key)
    if other then return other, cell end
end

local function baseStep(ctx, tile, a, other, b, x, y, d, onlyDry)
    if not tile.z[a] or not other.z[b] then return false end
    if onlyDry and (wet(tile, a) or wet(other, b)) then return false end
    if d <= 3 then return side(tile, a, other, b, d) end
    local origin = dx[d] > 0 and tile.bits[a] or other.bits[b]
    if flags[dx[d] == dy[d] and 2 or 3][origin] then return true end
    local xd, yd = dx[d] > 0 and 0 or 1, dy[d] > 0 and 2 or 3
    local acrossX, xCell = landTile(ctx, tile, x + dx[d], y)
    if acrossX and side(tile, a, acrossX, xCell, xd) and side(acrossX, xCell, other, b, yd)
        and (not onlyDry or not wet(acrossX, xCell)) then return true end
    local acrossY, yCell = landTile(ctx, tile, x, y + dy[d])
    return acrossY and side(tile, a, acrossY, yCell, yd) and side(acrossY, yCell, other, b, xd)
        and (not onlyDry or not wet(acrossY, yCell))
end

local function floorStep(tile, a, other, b, cell, d)
    local steps = tile.steps[a]
    if steps and flags[d][steps] and Data.Nearest(other, cell, tile.z[a]) == b then return true end
    local layers = tile.links[a * 8 + d]
    for i = 1, layers and #layers or 0 do
        if Data.Layer(other, cell, layers[i]) == b then return true end
    end
    return false
end

-- A floor-to-base link also certifies its reciprocal in the same grid.
-- Cross-grid floor links and directed arcs retain their encoded direction.
local function stepOpen(ctx, tile, a, other, b, x, y, d, dry)
    if dry and (wet(tile, a) or wet(other, b)) then return false end
    if Data.Step and tile == other then return Data.Step(tile, a, b, d + 1, ctx.st.cells) end
    if not tile.base[a] and not other.base[b] then
        if tile == other and not dry then
            if flags[d][tile.moves[a] or Data.BaseMoves(ctx.st, tile, a)] then return true end
        elseif baseStep(ctx, tile, a, other, b, x, y, d, dry) then return true end
    end
    if floorStep(tile, a, other, b, base(other, b), d) then return true end
    return tile == other and not tile.base[a] and other.base[b]
        and floorStep(other, b, tile, a, a, opposite[d])
end

local function point(st, tile, node, mode)
    local x, y = Data.Position(st, tile.key, base(tile, node))
    return {
        x = x, y = y, z = Data.CenterHeight and Data.CenterHeight(tile, node) or tile.z[node], class = tile.class[node] or 0,
        mode = mode or (wet(tile, node) and "swim" or "walk"),
        key = tile.key, node = node, world = st.world,
    }
end

local function at(st, p)
    return floor((p.x - st.x0) / st.unit), floor((p.y - st.y0) / st.unit)
end

-- Price only the floor under the line. A camp under a bridge must not
-- penalize the deck. Without a worker even zone reads must already be warm.
local function segmentSurface(ctx, x, y, z)
    local st = ctx.st
    local key, cell = Data.Locate(st, floor((x - st.x0) / st.unit), floor((y - st.y0) / st.unit))
    if not key then return end
    local tile = ctx.sampleTile
    if not tile or tile.key ~= key then
        tile = tileAt(ctx, key)
        if not tile then return end
        ctx.sampleTile = tile
    end
    local node = cell
    if tile.layers[cell] then
        if not z then return end
        if Data.Endpoint then node = Data.Endpoint(st, tile, cell, z, x, y)
        else node = Data.Nearest(tile, cell, z) end
    end
    if not tile.z[node] then return end
    if ctx.danger and not ctx.work and not (st.zones and st.zones[key]) then return end
    return tile.class[node] or 0, wet(tile, node), danger(ctx, key, cell)
end

local function segmentCost(ctx, a, b)
    local hostile, land, swim, water, initial = Lib.GetTerrainSegmentRates(ctx, a, b, segmentSurface)
    if not hostile then return end
    local length = sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
    return length * (land + swim * ctx.swim), length * hostile, land, swim, water, length * initial
end

-- This measures preference only. The caller must also prove reachability.
function Engine.SegmentCost(world, from, to, options, work)
    local st = Data.State(world, work)
    if not st then return end
    local ctx
    if work then
        ctx = context(st, options, work)
    else
        -- Reuse live scratch space without retaining pages or character weights.
        ctx = st.liveCosts
        if not ctx then ctx = { st = st }; st.liveCosts = ctx end
        setRates(ctx, options or {})
    end
    local cost, hostile, _, _, _, initial = segmentCost(ctx, from, to)
    ctx.sampleTile, ctx.danger = nil, nil
    return cost, hostile, initial
end

local function selectSurface(ctx, p, previous, goal, snap)
    local st = ctx.st
    local x, y = at(st, p)
    local key, cell = Data.Locate(st, x, y)
    local tile = key and tileAt(ctx, key)
    if not tile then return end
    if Data.Surfaces then return Data.Surfaces(st, tile, cell, p, previous, goal, snap) end
    local height = p.z
    if height == nil then
        local oldHeight = previous
        if type(previous) == "table" then oldHeight = previous.z end
        if type(oldHeight) == "number" then
            local exact, gap = Data.Nearest(tile, cell, oldHeight)
            if exact and gap <= 10 then height = oldHeight end
        end
        if not height then height = Data.RecordedFloorHint(st, p.x, p.y, nil, ctx.work) end
    end
    -- A recorded height can come from the room underneath the player.
    -- Constrain both the observation and the search seeds to the live side
    -- of the roof. Old tiles with no matching classification still use
    -- their regular floor and attachment rules.
    local layers = tile.layers[cell]
    if p.z == nil and type(p.indoors) == "boolean" and layers and not p.floors then
        local candidates, preferred, gap, hasIndoor = {}, nil, nil, false
        for i = 0, #layers do
            local node = i == 0 and cell or layers[i]
            local indoor = (tile.class[node] or 0) % 8 == 4
            if tile.z[node] then
                if indoor then hasIndoor = true end
                local matches = indoor == p.indoors
                if matches then candidates[#candidates + 1] = node end
                if height then
                    local delta = abs(tile.z[node] - height)
                    if delta <= 10 and (not gap or delta < gap) then
                        preferred, gap = matches and node or nil, delta
                    elseif delta == gap then
                        preferred = nil
                    end
                end
            end
        end
        if hasIndoor and #candidates > 0 then
            if preferred then return tile, preferred, { preferred } end
            if snap or #candidates == 1 then return tile, candidates[1], candidates end
            return tile, nil, candidates
        end
    end
    local best, gap = Data.Nearest(tile, cell, height)
    if height == nil and not best then
        if layers and #layers == 1 then best, gap = layers[1], 0 end
    end
    if not snap or (best and gap == 0) then
        if best and (height == nil or gap <= 10) then return tile, best end
        return
    end
    local chosen, chosenCost, any, anyDistance
    local cellX, cellY = floor(cell / st.cells), cell % st.cells
    for ring = 0, 6 do
        if chosen and (ring - 1) * st.unit > chosenCost then break end
        for ox = -ring, ring do
            for oy = -ring, ring do
                if max(abs(ox), abs(oy)) == ring and cellX + ox >= 0 and cellX + ox < st.cells
                    and cellY + oy >= 0 and cellY + oy < st.cells then
                    ctx.work()
                    local c = (cellX + ox) * st.cells + cellY + oy
                    local node, dz = Data.Nearest(tile, c, height)
                    if node then
                        local px, py = Data.Position(st, key, c)
                        local distance = ring == 0 and 0 or sqrt((px - p.x) ^ 2 + (py - p.y) ^ 2)
                        local cost = distance + 2 * dz
                        if dz <= 10 and (not chosenCost or cost < chosenCost) then chosen, chosenCost = node, cost end
                        if not anyDistance or distance < anyDistance then any, anyDistance = node, distance end
                    end
                end
            end
        end
    end
    -- A known objective cannot silently move to a different storey.
    return tile, chosen or (not goal and any)
end

local function searchSurfaces(ctx, tile, node, requested, previous)
    if requested.z ~= nil or previous then return { node } end
    local st = ctx.st
    local x, y = floor(base(tile, node) / st.cells), base(tile, node) % st.cells
    local nearby = { node }
    local recordedHeight = Data.RecordedFloorHint(st, requested.x, requested.y, nil, ctx.work)
    local function consider(candidate, radius)
        if radius > 0 and wet(tile, candidate) then return end
        local height = tile.z[candidate]
        if recordedHeight and abs(height - recordedHeight) > 10 then return end
        if type(requested.floors) == "table" and #requested.floors > 0 then
            local accepted = false
            for _, floorHeight in ipairs(requested.floors) do
                if type(floorHeight) == "number" and abs(height - floorHeight) <= 10 then accepted = true; break end
            end
            if not accepted then return end
        end
        local class = (tile.class[candidate] or 0) % 8
        for i = 1, #nearby do
            local chosen = nearby[i]
            local delta = height - tile.z[chosen]
            if abs(delta) <= 10 then
                local previousClass = (tile.class[chosen] or 0) % 8
                if radius == 0 and delta > 0 and (class == 4 or class == 5)
                    and previousClass ~= 4 and previousClass ~= 5 then nearby[i] = candidate end
                return
            end
        end
        nearby[#nearby + 1] = candidate
    end
    for radius = 0, 1 do
        for xx = max(0, x - radius), min(st.cells - 1, x + radius) do
            for yy = max(0, y - radius), min(st.cells - 1, y + radius) do
                if max(abs(x - xx), abs(y - yy)) == radius then
                    local cell = xx * st.cells + yy
                    if tile.z[cell] then consider(cell, radius) end
                    local floors = tile.layers[cell]
                    for i = 1, floors and #floors or 0 do consider(floors[i], radius) end
                end
            end
        end
    end
    return nearby
end

local function boundPosition(tile, node, cells, boundX, boundY)
    local cell = base(tile, node)
    local x, y = floor(cell / cells), cell % cells
    if boundX then return boundX[x], boundY[y] end
    return x, y
end

local function tileLifts(ctx, tile)
    if not ctx.allowLifts or not ctx.st.chokepoints then return end
    ctx.lifts = ctx.lifts or {}
    if ctx.lifts[tile.key] then return ctx.lifts[tile.key] end
    local byNode = {}
    ctx.lifts[tile.key] = byNode
    for _, bottom in ipairs(ctx.st.chokepoints) do
        ctx.work()
        local top = bottom.kind == "lift" and bottom.liftEnd == "bottom" and ctx.st.chokepoints[bottom.pair]
        if top and top.kind == "lift" and top.liftEnd == "top" then
            local a, b = { x = bottom.wx, y = bottom.wy, z = bottom.z }, { x = top.wx, y = top.wy, z = top.z }
            local ax, ay = at(ctx.st, a)
            local bx, by = at(ctx.st, b)
            if Data.Locate(ctx.st, ax, ay) == tile.key and Data.Locate(ctx.st, bx, by) == tile.key then
                local _, first = selectSurface(ctx, a, nil, true, true)
                local _, last = selectSurface(ctx, b, nil, true, true)
                if first and last and first ~= last then
                    local seconds = bottom.ride or top.ride or 25
                    local toTop, toBottom = byNode[first] or {}, byNode[last] or {}
                    toTop[#toTop + 1] = {node = last, seconds = seconds, boarding = bottom}
                    toBottom[#toBottom + 1] = {node = first, seconds = seconds, boarding = top}
                    byNode[first], byNode[last] = toTop, toBottom
                    -- Rides have a fixed cost independent of the terrain profile.
                    -- Use their snapped endpoints and leave vertical lifts free
                    -- of any effect on the horizontal estimate.
                    local x, y = boundPosition(tile, first, ctx.st.cells, tile.boundX, tile.boundY)
                    local u, v = boundPosition(tile, last, ctx.st.cells, tile.boundX, tile.boundY)
                    local width, depth = abs(x - u), abs(y - v)
                    local span = max(width, depth) + (diagonal - 1) * min(width, depth)
                    if span > 0 then byNode.rate = min(byNode.rate or huge, seconds * 7 / span) end
                end
            end
        end
    end
    return byNode
end

-- Keep one pending entry per vertex. A cheaper approach decreases its
-- rank in place, so obsolete entries never consume a later search slice.
-- Slot four holds the heap index while queued, then links reusable entries.
local function push(heap, value, score, rank)
    rank = rank or score
    local entry = heap.pending[value]
    local child
    if entry then
        child = entry[4]
    else
        child = #heap + 1
        entry = heap.free
        if entry then heap.free = entry[4] else entry = {value, score, rank, child} end
        heap.pending[value] = entry
    end
    while child > 1 do
        local parent = floor(child / 2)
        local before = heap[parent]
        if before[3] <= rank then break end
        heap[child], before[4], child = before, child, parent
    end
    entry[1], entry[2], entry[3], entry[4] = value, score, rank, child
    heap[child] = entry
end

local function pop(heap)
    local root, size = heap[1], #heap
    local last = heap[size]
    heap[size], heap.pending[root[1]] = nil, nil
    if size > 1 then
        local parent = 1
        while parent * 2 < size do
            local child = parent * 2
            if heap[child + 1] and heap[child + 1][3] < heap[child][3] then child = child + 1 end
            local before = heap[child]
            if before[3] >= last[3] then break end
            heap[parent], before[4], parent = before, parent, child
        end
        heap[parent], last[4] = last, parent
    end
    root[4], heap.free = heap.free, root
    return root[1], root[2], root[3]
end

local function passageDistance(a, b)
    return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

local function passageGraph(st, passages, geography, work)
    if st.passageGraph then return st.passageGraph end
    local graph = { nodes = {}, open = {}, wild = {}, zones = {} }
    for id, zone in pairs(geography.walkingZones) do
        if zone.c == st.world then graph.zones[id] = zone end
    end
    local function open(a, b)
        graph.open[a] = graph.open[a] or {}
        graph.open[a][b] = true
    end
    local borders = geography.previewOpenBorders
    for i = 1, #borders, 3 do
        local a, b = borders[i], borders[i + 1]
        open(a, b)
        if borders[i + 2] ~= 1 then open(b, a) end
    end
    for _, zone in ipairs(geography.wildWalkingMaps or {}) do graph.wild[zone] = true end
    local function add(point, id, label, sealed)
        work()
        local node = { x = point.wx, y = point.wy, z = point.z, zone = point.map, radius = point.r,
            id = id, label = label, sealed = sealed, links = {}, alone = point.alone }
        graph.nodes[#graph.nodes + 1] = node
        return node
    end
    for _, crossing in ipairs(passages.previewCrossings) do
        if crossing.a.c == st.world and crossing.b.c == st.world then
            local a = add(crossing.a, crossing.id .. ":a", crossing.ab, false)
            local b = add(crossing.b, crossing.id .. ":b", crossing.ba, false)
            a.other, b.other = b, a
            a.links[b] = true
            if not crossing.oneWay then b.links[a] = true end
        end
    end
    for _, chain in ipairs(passages.previewApproaches) do
        if chain.nodes[1].c == st.world then
            local previous
            for i, point in ipairs(chain.nodes) do
                local node = add(point, chain.id .. ":" .. i, point.caption or chain.name,
                    i > 1 and (chain.open ~= "both" or i < #chain.nodes))
                if previous then node.links[previous], previous.links[node] = true, true end
                previous = node
            end
        end
    end
    st.passageGraph = graph
    return graph
end

local function passageEndpoint(st, graph, point, goal, work)
    local zone = point.uiMapID
    if not graph.wild[zone] and (goal or not graph.zones[zone]) then
        local at = Data.ZoneAt(st, point)
        if graph.zones[at] or graph.wild[at] then zone = at end
    end
    local endpoint = { x = point.x, y = point.y, z = point.z, zone = graph.zones[zone] and zone or nil, links = {} }
    local best, distance
    for _, node in ipairs(graph.nodes) do
        work()
        if node.sealed and (not node.z or (point.z and abs(point.z - node.z) <= 20)
            or (not point.z and (goal or node.alone))) then
            local gap = passageDistance(endpoint, node)
            if gap <= max(30, 2 * node.radius) and (not distance or gap < distance) then best, distance = node, gap end
        end
    end
    if best then
        endpoint.sealed = true
        endpoint.links[best] = true
        for node in pairs(best.links) do endpoint.links[node] = true end
    end
    return endpoint
end

local function passageCost(st, a, b, distance, options, road, work)
    if not options.danger or distance == 0 then return distance end
    local count, total = math.ceil(distance / 100), 0
    local sample = {}
    for i = 1, count do
        work()
        local t = (i - 0.5) / count
        sample.x, sample.y = a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t
        local zone = Data.ZoneAt(st, sample)
        local factor = max(1, options.danger[zone] or 1)
        local entry = st.geography.walkingZones[zone]
        local minimum = entry and entry.minimumLevel
        if road and factor == 20 and minimum and options.level and minimum <= options.level + 20 then factor = 3 end
        total = total + factor
    end
    return distance * total / count
end

local function planPassages(st, from, to, options, work)
    local passages, geography = st.passages, st.geography
    if not (passages and passages.previewCrossings and passages.previewApproaches
        and geography and geography.walkingZones and geography.previewOpenBorders) then return end
    local graph = passageGraph(st, passages, geography, work)
    if not next(graph.zones) then return end
    local start = passageEndpoint(st, graph, from, false, work)
    local goal = passageEndpoint(st, graph, to, true, work)
    if not start.sealed then
        for _, near in ipairs(graph.nodes) do
            work()
            local far = near.other
            if near.zone == start.zone and far and near.links[far] then
                local span = passageDistance(near, far)
                local toNear, toFar = passageDistance(start, near), passageDistance(start, far)
                if toNear > near.radius and toFar < span and toNear + toFar <= span * 1.1 then start.links[far] = true end
            end
        end
    end
    local heap, scores, previous = { pending = {} }, { [start] = 0 }, {}
    push(heap, start, 0)
    while #heap > 0 do
        work()
        local a, score = pop(heap)
        if a == goal then break end
        if score == scores[a] then
            local open = graph.open[a.zone]
            local function visit(b)
                work()
                if b == a then return end
                local linked = a.links[b] or (b == goal and goal.links[a])
                local sameZone = a.zone == b.zone
                if not linked and (a.sealed or b.sealed or (a.other and a.other == b)
                    or (a.zone and b.zone and not sameZone and not (open and open[b.zone]))) then return end
                local distance = passageDistance(a, b)
                local limit = scores[b] or huge
                if score + distance >= limit then return end
                local road = a.other and b.other and (sameZone or linked)
                local cost = score + passageCost(st, a, b, distance, options, road, work)
                if cost < limit then
                    scores[b], previous[b] = cost, a
                    push(heap, b, cost, cost + passageDistance(b, goal))
                end
            end
            visit(goal)
            for _, b in ipairs(graph.nodes) do visit(b) end
        end
    end
    if not previous[goal] then return end
    local reverse, node = {}, previous[goal]
    while node ~= start do
        work()
        local before = previous[node]
        local arrived = node.other and node.other == before
        local labelZone = node.other and not arrived and node.other.zone or node.zone
        local zone = graph.zones[labelZone]
        local caption = node.label
        if arrived then caption = before.label end
        reverse[#reverse + 1] = { x = node.x, y = node.y, z = node.z, instanceID = st.world,
            uiMapID = node.zone, labelMapID = not caption and labelZone or nil, name = caption or (zone and zone.name),
            radius = node.radius, id = node.id }
        node = before
    end
    local path = {}
    for i = #reverse, 1, -1 do path[#path + 1] = reverse[i] end
    if #path > 0 then return path end
end

local function localTree(ctx, tile, origins, target, reverse, searchLimit)
    local heap, distance, parents, arc = { pending = {} }, {}, {}, {}
    local st = ctx.st
    local cells = st.cells
    local lifts = tileLifts(ctx, tile)
    local land = tile.hasRoads == false and 1 or ctx.minimum
    local minimum = land * min(1, ctx.swim or 1)
    local baseMoves = not reverse and not next(tile.layers) and not next(tile.links) and Data.BaseMoves
    local links = reverse and tile.incoming or tile.outgoing
    local boundX, boundY, allowance = tile.boundX, tile.boundY
    local targets, coordinates, rate
    if target then
        -- Only roads can discount land travel. The class decoder checks every
        -- layer, with omitted entries defaulting to the ordinary land rate.
        rate = min(st.unit * minimum, lifts and lifts.rate or huge)
        -- The road bound is conservative for any stronger road preference.
        -- A lift can bypass the ordinary approach, so keep the geometric
        -- bound when a ride is available or the search runs backwards.
        if tile.roadRate and land <= tile.roadRate and not reverse and not (lifts and next(lifts)) then
            boundX, boundY = tile.roadX, tile.roadY
            allowance = rate * (1 - tile.roadRate) / tile.roadRate
        end
        if type(target) == "number" then target = { target } end
        targets, coordinates = {}, {}
        for i, node in ipairs(target) do
            targets[node] = true
            coordinates[2 * i - 1], coordinates[2 * i] = boundPosition(tile, node, cells, boundX, boundY)
        end
    end
    local current, score
    local prices, bits, classes = ctx.land, tile.bits, tile.class
    local function relax(node, length, offLattice, nx, ny, lift)
        local known = distance[node]
        if known and known <= score + length * minimum then return end
        local entered = reverse and current or node
        local cost
        if lift then
            cost = lift.seconds * 7
        else
            local factor = prices[classes[entered] or 0]
            if ctx.danger then factor = factor * danger(ctx, tile.key, base(tile, entered)) end
            local surface = bits[entered]
            cost = length * factor * (surface >= 32 and surface < 48 and ctx.swim or 1)
        end
        local nextScore = score + cost
        if not known or nextScore < known then
            distance[node], parents[node], arc[node] = nextScore, current, lift or (offLattice and length or nil)
            local estimate = 0
            if targets and rate > 0 and coordinates[1] then
                if not nx then
                    nx, ny = boundPosition(tile, node, cells, boundX, boundY)
                elseif boundX then
                    nx, ny = boundX[nx], boundY[ny]
                end
                local ax, ay = abs(nx - coordinates[1]), abs(ny - coordinates[2])
                estimate = ax > ay and ax + (diagonal - 1) * ay or ay + (diagonal - 1) * ax
                for i = 3, #coordinates, 2 do
                    local dx, dy = abs(nx - coordinates[i]), abs(ny - coordinates[i + 1])
                    estimate = min(estimate, max(dx, dy) + (diagonal - 1) * min(dx, dy))
                end
                estimate = estimate * rate
                if allowance and tile.outgoing[node] and not tile.incoming[node] and (tile.class[node] or 0) % 8 ~= 1 then
                    estimate = max(0, estimate - allowance)
                end
            end
            push(heap, node, nextScore, nextScore + estimate)
        end
    end
    local function try(node, nx, ny, d, length)
        -- All step costs are nonnegative. Avoid checking a floor link or
        -- looking up its terrain price when even a free step cannot improve it.
        local known = distance[node]
        if known and known <= score then return end
        -- Both endpoints are inside this grid, so seam coordinates are unused.
        if reverse then
            if stepOpen(ctx, tile, node, tile, current, nil, nil, opposite[d]) then relax(node, length, nil, nx, ny) end
        elseif stepOpen(ctx, tile, current, tile, node, nil, nil, d) then
            relax(node, length, nil, nx, ny)
        end
    end
    if type(origins) == "number" then origins = { origins } end
    for _, origin in ipairs(origins) do
        distance[origin] = 0
        push(heap, origin, 0)
    end
    while #heap > 0 do
        ctx.work()
        if searchLimit then
            if searchLimit.remaining == 0 then return end
            searchLimit.remaining = searchLimit.remaining - 1
        end
        local rank
        current, score, rank = pop(heap)
        if searchLimit and rank > searchLimit.cost then break end
        if score == distance[current] then
            if targets and targets[current] then
                return { distance = distance, parents = parents, arc = arc, reached = current }
            end
            local cell = base(tile, current)
            local x, y = floor(cell / cells), cell % cells
            if baseMoves then
                -- On a single surface this mask already checks the tile
                -- boundary, missing cells, walls and diagonal connections.
                local mask = tile.moves[current] or baseMoves(st, tile, current)
                for d = 0, 7 do
                    if flags[d][mask] then
                        local nx, ny = x + dx[d], y + dy[d]
                        relax(nx * cells + ny, st.unit * (d >= 4 and diagonal or 1), nil, nx, ny)
                    end
                end
            else
                for d = 0, 7 do
                    local nx, ny = x + dx[d], y + dy[d]
                    if nx >= 0 and nx < cells and ny >= 0 and ny < cells then
                        local c = nx * cells + ny
                        local length = st.unit * (d >= 4 and diagonal or 1)
                        if tile.z[c] then try(c, nx, ny, d, length) end
                        local layers = tile.layers[c]
                        for i = 1, layers and #layers or 0 do try(layers[i], nx, ny, d, length) end
                    end
                end
            end
            local arcs = links[current]
            for i = 1, arcs and #arcs or 0, 2 do
                -- A single hub can keep the worker busy past its deadline.
                if i > 1 and i % 32 == 1 then ctx.work(true) end
                relax(arcs[i], arcs[i + 1], true)
            end
            local rides = lifts and lifts[current]
            for i = 1, rides and #rides or 0 do
                local ride = rides[i]
                relax(ride.node, 0, true, nil, nil, ride)
            end
        end
    end
    return { distance = distance, parents = parents, arc = arc }
end

local function departureTree(ctx, tile, nodes)
    local batch = ctx.batch
    if not batch then return localTree(ctx, tile, nodes) end
    local source = table.concat(nodes, ",")
    if batch.state == ctx.st and tile.key == batch.key and source == batch.source and ctx.profileIndex == batch.profile
        and ctx.style == batch.style and ctx.danger == batch.danger and ctx.swim == batch.swim
        and ctx.allowLifts == batch.allowLifts then return batch.tree end
    local tree = localTree(ctx, tile, nodes)
    batch.state, batch.key, batch.source, batch.profile = ctx.st, tile.key, source, ctx.profileIndex
    batch.style, batch.danger, batch.swim, batch.allowLifts = ctx.style, ctx.danger, ctx.swim, ctx.allowLifts
    batch.tree = tree
    return tree
end

local function solid(ctx, a, b)
    local st = ctx.st
    local samples = st.data.solidSamples
    if not samples then return false end
    local ax, ay = at(st, a)
    local bx, by = at(st, b)
    local vx, vy, vz = b.x - a.x, b.y - a.y, b.z - a.z
    local distance = vx * vx + vy * vy
    for x = floor(min(ax, bx) / st.cells), floor(max(ax, bx) / st.cells) do
        for y = floor(min(ay, by) / st.cells), floor(max(ay, by) / st.cells) do
            local row = samples[x * st.ny + y]
            for i = 1, row and #row or 0, 3 do
                if ctx.work and i % 48 == 1 then ctx.work() end
                local ox, oy = row[i] - a.x, row[i + 1] - a.y
                local t = distance > 0 and max(0, min(1, (ox * vx + oy * vy) / distance)) or 0
                local z = row[i + 2] - a.z - t * vz
                if z > 0.29 and z < 1.95 and (ox - t * vx) ^ 2 + (oy - t * vy) ^ 2 < 0.454 ^ 2 then
                    return true
                end
            end
        end
    end
    return false
end

local function trace(ctx, a, b, costCeiling, mode, hostileAllowed)
    local st = ctx.st
    if Data.Trace then return Data.Trace(ctx, a, b, costCeiling, mode, hostileAllowed) end
    local x, y = at(st, a)
    local endX, endY = at(st, b)
    local tile, node = tileAt(ctx, a.key), a.node
    if not tile or not tile.z[node] or solid(ctx, a, b) then return false end
    local vx, vy = (b.x - a.x) / st.unit, (b.y - a.y) / st.unit
    local gx, gy = (a.x - st.x0) / st.unit, (a.y - st.y0) / st.unit
    local sx, sy = vx > 0 and 1 or -1, vy > 0 and 1 or -1
    while x ~= endX or y ~= endY do
        if ctx.work then ctx.work() end
        local tx = x ~= endX and ((sx > 0 and x + 1 or x) - gx) / vx or huge
        local ty = y ~= endY and ((sy > 0 and y + 1 or y) - gy) / vy or huge
        local mx = tx <= ty + 1e-10 and sx or 0
        local my = ty <= tx + 1e-10 and sy or 0
        local d = directions[(mx + 1) * 3 + my + 1]
        local other, cell = landTile(ctx, tile, x + mx, y + my)
        if not other then return false end
        local previous, found = tile.z[node]
        local function candidate(n)
            if mode and ((mode == "swim") ~= wet(other, n)) then return end
            if hostileAllowed == false and ctx.enemy and floor((other.class[n] or 0) / ctx.enemy) % 2 == 1 then return end
            if stepOpen(ctx, tile, node, other, n, x, y, d, mode == "walk")
                and (tile == other or across(ctx, tile, node, other, n))
                and (not costCeiling or price(ctx, other, n) <= costCeiling) then
                local z = other.z[n]
                local allowance = st.unit * (d >= 4 and sqrt(2) or 1) * 1.192 + 1
                local progress = min(tx, ty)
                if abs(z - previous) <= allowance and abs(z - (a.z + (b.z - a.z) * progress)) <= 3.5 then
                    if found then return false end
                    found = n
                end
            end
            return true
        end
        if other.z[cell] and candidate(cell) == false then return false end
        local layers = other.layers[cell]
        for i = 1, layers and #layers or 0 do
            if candidate(layers[i]) == false then return false end
        end
        if not found then return false end
        tile, node, x, y = other, found, x + mx, y + my
    end
    return tile.key == b.key and node == b.node and abs(a.z - tileAt(ctx, a.key).z[a.node]) <= 3.5
        and abs(b.z - tile.z[node]) <= 3.5
end

local function attach(ctx, path, requested, first)
    local anchor = first and path[1] or path[#path]
    local x, y = at(ctx.st, requested)
    local key, cell = Data.Locate(ctx.st, x, y)
    local tile = key and tileAt(ctx, key)
    if not tile then return false end
    local node
    if key == anchor.key and cell == base(tile, anchor.node) then
        node = anchor.node
    elseif (anchor.x - requested.x) ^ 2 + (anchor.y - requested.y) ^ 2 <= 25 then
        node = Data.Nearest(tile, cell, requested.z or anchor.z)
    end
    if not node then return false end
    local p = {
        x = requested.x, y = requested.y, z = requested.z or tile.z[node], key = key, node = node,
        class = tile.class[node] or 0, mode = wet(tile, node) and "swim" or "walk", world = ctx.st.world,
    }
    local a, b = anchor, p
    if first then a, b = p, anchor end
    if not trace(ctx, a, b, nil, p.mode) then
        if not Detail or p.mode ~= "walk" or not Detail.Sight(ctx.st, a, b, ctx.work)
            or solid(ctx, a, b) then return false end
    end
    if p.x ~= anchor.x or p.y ~= anchor.y or p.z ~= anchor.z then
        if first then table.insert(path, 1, p) else path[#path + 1] = p end
    end
    return true
end

local function append(path, p)
    local tail = path[#path]
    if not tail or tail.key ~= p.key or tail.node ~= p.node then path[#path + 1] = p end
end

local function discrete(point, edge, departureHeight)
    if not edge then return end
    point.discrete = true
    if type(edge) == "table" then
        point.mode, point.liftSeconds, point.boarding = "lift", edge.seconds, edge.boarding
    else
        point.arcYards = edge
        if departureHeight and departureHeight > point.z then point.mode = "drop" end
    end
end

local function outward(ctx, path, tile, tree, last)
    local sequence, cursor = {}, last
    while cursor do
        ctx.work()
        sequence[#sequence + 1], cursor = cursor, tree.parents[cursor]
    end
    for i = #sequence, 1, -1 do
        ctx.work()
        local node = sequence[i]
        local p = point(ctx.st, tile, node)
        discrete(p, tree.arc[node], tile.z[tree.parents[node]])
        append(path, p)
    end
end

local function inward(ctx, path, tile, tree, first)
    local cursor = first
    while tree.parents[cursor] do
        ctx.work()
        local nextNode = tree.parents[cursor]
        local p = point(ctx.st, tile, nextNode)
        local edge = tree.arc[cursor]
        if type(edge) == "table" then
            for _, ride in ipairs(tileLifts(ctx, tile)[nextNode]) do
                if ride.node == cursor then edge = ride; break end
            end
        end
        discrete(p, edge, tile.z[cursor])
        append(path, p)
        cursor = nextNode
    end
end

local function saveRates(p, cost, exposure, land, swim, water)
    if not cost then return end
    p.walkingCost, p.hostileDistance = cost, exposure > 1e-8 and exposure or nil
    p.landRate, p.swimRate, p.swimFraction = land, swim, water > 0 and water or nil
end

local function pathCosts(ctx)
    return { profile = ctx.profile, homeHub = ctx.homeHub, style = ctx.style,
        danger = ctx.danger, waterWalking = ctx.waterWalking }
end

local function drawn(ctx, raw)
    local path, cursor = { raw[1], walkingCosts = pathCosts(ctx) }, 1
    local costs, exposure, ceilings = {}, {}, {}
    local yards, wetYards = 0, 0
    while cursor < #raw do
        ctx.work()
        local last = cursor + 1
        local anchor, immediate = raw[cursor], raw[last]
        local mode = immediate.mode
        if not immediate.walkingCost then saveRates(immediate, segmentCost(ctx, anchor, immediate)) end
        if not immediate.discrete and anchor.mode == mode then
            -- Measure each original edge once. Overlapping windows reuse the
            -- incoming rates until the point itself becomes the new anchor.
            local ceiling, total, risk, count = 0, 0, 0, 0
            for i = last, min(#raw, cursor + 20) do
                local p = raw[i]
                if p.mode ~= mode or p.discrete then break end
                if i > last and not p.walkingCost then saveRates(p, segmentCost(ctx, raw[i - 1], p)) end
                if not p.walkingCost then break end
                local tile = tileAt(ctx, p.key)
                if not tile then break end
                ceiling = max(ceiling, price(ctx, tile, p.node))
                total, risk = total + p.walkingCost, risk + (p.hostileDistance or 0)
                count = i - cursor
                costs[count], exposure[count], ceilings[count] = total, risk, ceiling
            end
            -- In open terrain the farthest chord usually succeeds immediately.
            -- Never trade additional hostile distance for a cheaper road.
            for offset = count, 2, -1 do
                local p = raw[cursor + offset]
                if trace(ctx, anchor, p, ceilings[offset], mode, exposure[offset] > 0) then
                    local cost, hostile, land, swim, water = segmentCost(ctx, anchor, p)
                    if cost and cost <= costs[offset] + 1e-6 and hostile <= exposure[offset] + 1e-6 then
                        saveRates(p, cost, hostile, land, swim, water)
                        last = cursor + offset
                        break
                    end
                end
            end
        end
        local b = raw[last]
        path[#path + 1], cursor = b, last
        if b.hostileDistance then
            path.lastHostileIndex, b.terrainFaction = #path, ctx.profile
        end
        local distance = b.arcYards or passageDistance(anchor, b)
        yards = yards + distance
        if b.swimFraction then wetYards = wetYards + distance * b.swimFraction end
    end
    if ctx.waterWalking then
        for _, p in ipairs(path) do
            ctx.work()
            if p.mode == "swim" then p.mode = "walk" end
        end
    end
    return path, yards, wetYards
end

local function markPassages(st, path, work, planned)
    local packed = st.chokepoints or {}
    planned = planned or {}
    if (#packed == 0 and #planned == 0) or #path < 2 then return end
    local first = path[1]
    local x1, x2, y1, y2 = first.x, first.x, first.y, first.y
    local offsets, length = { 0 }, 0
    for i = 2, #path do
        work()
        local a, b = path[i - 1], path[i]
        length = length + sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
        offsets[i] = length
        x1, x2, y1, y2 = min(x1, b.x), max(x2, b.x), min(y1, b.y), max(y2, b.y)
    end
    local visits = {}
    for index = 1, #planned + #packed do
        work()
        local pass = planned[index] or packed[index - #planned]
        local px, py, radius = pass.x or pass.wx, pass.y or pass.wy, pass.radius or pass.r or 15
        if pass.kind ~= "lift" and px + radius >= x1 and px - radius <= x2
            and py + radius >= y1 and py - radius <= y2 then
            local best, distance = nil, radius ^ 2
            for i = 2, #path do
                work()
                local a, b = path[i - 1], path[i]
                local dx, dy = b.x - a.x, b.y - a.y
                local square = dx ^ 2 + dy ^ 2
                if square > 0 and b.mode == "walk" then
                    local t = max(0, min(1, ((px - a.x) * dx + (py - a.y) * dy) / square))
                    local x, y, z = a.x + dx * t, a.y + dy * t, a.z + (b.z - a.z) * t
                    local gap = (px - x) ^ 2 + (py - y) ^ 2
                    if gap <= distance and (not pass.z or abs(pass.z - z) <= 8) then
                        distance = gap
                        best = { x = x, y = y, z = z, segmentEnd = i, along = offsets[i - 1] + sqrt(square) * t,
                            order = index, name = pass.name, uiMapID = pass.uiMapID or Data.ZoneAt(st, { x = x, y = y }),
                            labelMapID = pass.labelMapID, id = pass.id, kind = pass.kind }
                    end
                end
            end
            local margin = pass.id and 0.1 or 20
            if best and best.along >= margin and length - best.along >= margin then visits[#visits + 1] = best end
        end
    end
    table.sort(visits, function(a, b) return a.along == b.along and a.order < b.order or a.along < b.along end)
    local previous, selected = -huge, nil
    for _, visit in ipairs(visits) do
        if visit.id or visit.along - previous >= 20 then
            if visit.id and selected and not selected.id and visit.along - previous < 20 then
                local points = path[selected.segmentEnd].passages
                points[#points] = nil
            end
            local point = path[visit.segmentEnd]
            point.passages = point.passages or {}
            point.passages[#point.passages + 1] = visit
            previous, selected = visit.along, visit
        end
    end
end

local function result(ctx, state, raw, cost, start, goal)
    local path, yards, wetYards = drawn(ctx, raw)
    return { state = state, path = path, cost = cost, yards = yards, wet = wetYards, swimFactor = ctx.swim,
        startSurface = start, goalSurface = goal, preview = state == "partial" }
end

local function previewPrefix(ctx, raw, last, start, options)
    local prefix = {}
    for index = 1, last do
        ctx.work()
        local pointCopy = {}
        for field, value in pairs(raw[index]) do pointCopy[field] = value end
        prefix[index] = pointCopy
    end
    local preview = result(ctx, "partial", prefix, nil, start, nil)
    if options.passages then markPassages(ctx.st, preview.path, ctx.work, options.plannedPassages) end
    options.preview(preview)
end

local function quickCross(ctx, first, starts, last, goals, from, to, options)
    local st = ctx.st
    local direct = passageDistance(from, to)
    if direct > 600 or abs(floor(first.key / st.ny) - floor(last.key / st.ny)) > 1
        or abs(first.key % st.ny - last.key % st.ny) > 1 then return end
    local graph, target = graphAt(ctx, first.key), graphAt(ctx, last.key)
    if not graph or not target then return end

    -- Try nearby, directed crossings before flooding both endpoint grids.
    -- Expensive corridors and failed attachments go through the full graph.
    local candidates, limit = {}, direct * ctx.minimum * 1.5
    for index = 0, graph.count - 1 do
        ctx.work()
        local cell, layer, _, degree = Data.Entrance(graph, index)
        local node = Data.Layer(first, cell, layer)
        if node then
            local departure = point(st, first, node)
            local lower = passageDistance(from, departure) * ctx.minimum
            if lower <= limit then
                for edge = 0, degree - 1 do
                    ctx.work()
                    local key, nextIndex, bytes, offset = outgoing(st, first.key, graph, index, edge)
                    if key == last.key then
                        local endCell, endLayer = Data.Entrance(target, nextIndex)
                        local nextNode = endCell and Data.Layer(last, endCell, endLayer)
                        if nextNode then
                            local arrival = point(st, last, nextNode)
                            local cost = Data.Number(bytes, offset + ctx.profileIndex, 3)
                                * max(danger(ctx, first.key, cell), danger(ctx, last.key, endCell))
                            local remaining = passageDistance(arrival, to) * ctx.minimum
                            local estimate = lower + cost + remaining
                            if estimate <= limit then
                                candidates[#candidates + 1] = {
                                    node = node, nextNode = nextNode, cost = cost, estimate = estimate,
                                    remaining = remaining,
                                    order = #candidates + 1,
                                }
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(candidates, function(a, b)
        return a.estimate == b.estimate and a.order < b.order or a.estimate < b.estimate
    end)
    local budget = { remaining = 4096 }
    for _, candidate in ipairs(candidates) do
        budget.cost = limit - candidate.cost - candidate.remaining
        local head = localTree(ctx, first, starts, candidate.node, false, budget)
        if not head then return end
        if head.reached then
            local departureCost = head.distance[head.reached] + candidate.cost
            budget.cost = limit - departureCost
            local tail = localTree(ctx, last, { candidate.nextNode }, goals, false, budget)
            if not tail then return end
            local total = tail.reached and departureCost + tail.distance[tail.reached]
            if total and total <= limit then
                local raw = {}
                outward(ctx, raw, first, head, head.reached)
                local startFloor = raw[1]
                if attach(ctx, raw, from, true) then
                    local crossing = #raw + 1
                    outward(ctx, raw, last, tail, tail.reached)
                    raw[crossing].discrete = true
                    local goalFloor = raw[#raw]
                    if attach(ctx, raw, to, false) then
                        if options.preview and crossing < #raw then
                            previewPrefix(ctx, raw, crossing, startFloor, options)
                        end
                        return result(ctx, "ready", raw, total, startFloor, goalFloor)
                    end
                end
            end
        end
    end
end

local function abstract(ctx, startTile, startNodes, endTile, finishNodes, rejected)
    local st = ctx.st
    local initialGraph, finalGraph = graphAt(ctx, startTile.key), graphAt(ctx, endTile.key)
    if not initialGraph or not finalGraph or initialGraph.count == 0 or finalGraph.count == 0 then return end
    local initial = departureTree(ctx, startTile, startNodes)
    local final = localTree(ctx, endTile, finishNodes, nil, true)
    local starts, ends = {}, {}
    for i = 0, initialGraph.count - 1 do
        ctx.work()
        local cell, layer = Data.Entrance(initialGraph, i)
        starts[i] = initial.distance[Data.Layer(startTile, cell, layer)]
    end
    for i = 0, finalGraph.count - 1 do
        ctx.work()
        local cell, layer = Data.Entrance(finalGraph, i)
        ends[i] = final.distance[Data.Layer(endTile, cell, layer)]
    end
    if not next(starts) or not next(ends) then return end

    local heap, distance, parents, estimates = { pending = {} }, {}, {}, {}
    local targetX, targetY = Data.Position(st, endTile.key, base(endTile, finishNodes[1]))
    local function add(id, key, index, score)
        local estimate = estimates[id]
        if not estimate then
            local cell = Data.Entrance(graphAt(ctx, key), index)
            if not cell then ctx.unavailable = true; return end
            local x, y = Data.Position(st, key, cell)
            estimate = #finishNodes == 1 and sqrt((x - targetX) ^ 2 + (y - targetY) ^ 2) * min(0.8, ctx.minimum) or 0
            estimates[id] = estimate
        end
        push(heap, id, score, score + estimate)
    end
    for i = 0, initialGraph.count - 1 do
        if starts[i] then
            local id = startTile.key * 4096 + i
            distance[id] = starts[i]
            add(id, startTile.key, i, starts[i])
        end
    end
    local best, bestCost
    while #heap > 0 do
        ctx.work()
        local id, score, rank = pop(heap)
        if bestCost and rank > bestCost then break end
        if score == distance[id] then
            local key, index = floor(id / 4096), id % 4096
            local graph = graphAt(ctx, key)
            if graph then
                local cell, _, _, degree = Data.Entrance(graph, index)
                assert(cell, "Invalid navigation entrance")
                if key == endTile.key and ends[index] and (not bestCost or score + ends[index] < bestCost) then
                    best, bestCost = id, score + ends[index]
                end
                for i = 0, degree - 1 do
                    ctx.work()
                    local nextKey, nextIndex, bytes, p = outgoing(st, key, graph, index, i)
                    local to = nextKey * 4096 + nextIndex
                    if not (rejected[id] and rejected[id][to]) then
                        local factor = 1
                        if ctx.danger then
                            local nextCell = Data.Entrance(graphAt(ctx, nextKey), nextIndex)
                            factor = max(danger(ctx, key, cell), nextCell and danger(ctx, nextKey, nextCell) or 1)
                        end
                        local cost = score + Data.Number(bytes, p + ctx.profileIndex, 3) * factor
                        if not distance[to] or cost < distance[to] then
                            distance[to], parents[to] = cost, id
                            add(to, nextKey, nextIndex, cost)
                        end
                    end
                end
            else
                ctx.unavailable = true
            end
        end
    end
    if not best then return end
    local chain = {}
    while best do
        ctx.work()
        chain[#chain + 1], best = best, parents[best]
    end
    return chain, bestCost, initial, final
end

local function refine(ctx, chain, initial, final, from, to, options, deferPreview)
    local raw, previousTile, previousNode, previewPublished, startFloor, attachedStart = {}
    for i = #chain, 1, -1 do
        ctx.work()
        local id = chain[i]
        local key, index = floor(id / 4096), id % 4096
        local tile, graph = tileAt(ctx, key), graphAt(ctx, key)
        if not tile or not graph then
            ctx.unavailable = true
            return
        end
        local cell, layer = Data.Entrance(graph, index)
        local node = Data.Layer(tile, cell, layer)
        if not node then
            ctx.unavailable = true
            return
        elseif not previousTile then
            outward(ctx, raw, tile, initial, node)
            startFloor = raw[1]
            attachedStart = attach(ctx, raw, from, true)
        elseif previousTile.key == key then
            local tree = localTree(ctx, tile, previousNode, node)
            if not tree.distance[node] then return nil, chain[i + 1], id end
            outward(ctx, raw, tile, tree, node)
        else
            local p = point(ctx.st, tile, node)
            p.discrete = true
            append(raw, p)
            if not deferPreview and not previewPublished and options.preview and attachedStart and #raw > 1
                and (i > 1 or final.parents[node]) then
                previewPrefix(ctx, raw, #raw, startFloor, options)
                previewPublished = true
            end
        end
        previousTile, previousNode = tile, node
    end
    inward(ctx, raw, previousTile, final, previousNode)
    local floorPoint = raw[#raw]
    local attachedGoal = attach(ctx, raw, to, false)
    return raw, nil, nil, attachedStart and attachedGoal, floorPoint, startFloor
end

local function search(st, from, to, options, work, deferPreview)
    local ctx = context(st, options, work)
    local first, start, starts = selectSurface(ctx, from, options.previousSurface, false, true)
    local last, finish, goals = selectSurface(ctx, to, nil, true, true)
    if not first or not last or not start or not finish then
        return { state = "unavailable", reason = ctx.unavailable and "data" or "surface" }
    end
    local startSurface, goalSurface = point(st, first, start), point(st, last, finish)
    starts = starts or searchSurfaces(ctx, first, start, from, options.previousSurface)
    goals = goals or searchSurfaces(ctx, last, finish, to)
    if first.key == last.key then
        local tree = localTree(ctx, first, starts, goals)
        local best, score
        for _, candidate in ipairs(goals) do
            local value = tree.distance[candidate]
            if value and (not score or value < score) then best, score = candidate, value end
        end
        if best then
            local raw = {}
            outward(ctx, raw, first, tree, best)
            startSurface, goalSurface = raw[1], raw[#raw]
            local attachedStart = attach(ctx, raw, from, true)
            local attachedGoal = attach(ctx, raw, to, false)
            local reached = attachedStart and attachedGoal
            return result(ctx, reached and "ready" or "partial", raw, score, startSurface, goalSurface)
        end
    elseif options.quick then
        local localRoute = quickCross(ctx, first, starts, last, goals, from, to, options)
        if localRoute then return localRoute end
    end
    local rejected = {}
    while true do
        work()
        local chain, cost, initial, final = abstract(ctx, first, starts, last, goals, rejected)
        if not chain then
            return { state = ctx.unavailable and "unavailable" or "no_path", startSurface = startSurface,
                goalSurface = goalSurface }
        end
        local raw, a, b, reached, floorPoint, startFloor = refine(ctx, chain, initial, final, from, to, options, deferPreview)
        if raw then return result(ctx, reached and "ready" or "partial", raw, cost, startFloor, floorPoint) end
        if not a then return { state = "unavailable" } end
        local refusals = rejected[a] or {}
        refusals[b], rejected[a] = true, refusals
    end
end

function Engine.Route(world, from, to, options, work)
    work = work or noWork
    options = options or {}
    local st = Data.State(world, work)
    if not st then return { state = "unavailable", reason = "data" } end
    options = routeOptions(st, from, to, options)
    if options.previewPassages then
        options.plannedPassages = planPassages(st, from, to, options, work)
        if options.plannedPassages then options.previewPassages(options.plannedPassages) end
    end
    -- A nearby spawn can be on the other side of a roof. Only supply its
    -- altitude when the objective gives no explicit surface constraint.
    if to.z == nil and to.indoors == nil and not to.floors and Data.Spawn then
        local objectiveHeight = Data.Spawn(st, to.x, to.y, work)
        if objectiveHeight then
            local known = { x = to.x, y = to.y, z = objectiveHeight }
            -- A recorded height is only a candidate until it yields an
            -- attached route. The quick search proves both ends before previewing.
            local preferred = search(st, from, known, options, work, true)
            if preferred.state == "ready" then
                if options.passages then markPassages(st, preferred.path, work, options.plannedPassages) end
                return preferred
            end
        end
    end
    local coarse = search(st, from, to, options, work)
    if options.passages and coarse.path then markPassages(st, coarse.path, work, options.plannedPassages) end
    if coarse.state == "ready" or not Detail then
        return coarse
    end
    local ctx = context(st, options, work)
    local precise, missing = Detail.Route(st, from, to, work, function(a, b) return solid(ctx, a, b) end)
    if not precise then
        if missing and coarse.state == "no_path" then return { state = "unavailable", reason = "data" } end
        return coarse
    end
    local cost, yards = 0, 0
    precise.walkingCosts = pathCosts(ctx)
    for i = 2, #precise do
        work()
        local a, b = precise[i - 1], precise[i]
        local length = sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
        local tile, node = selectSurface(ctx, b, nil, false, false)
        local factor = 1
        if node then
            if wet(tile, node) then return coarse end
            b.class = tile.class[node] or 0
            factor = price(ctx, tile, node)
        end
        saveRates(b, segmentCost(ctx, a, b))
        if b.hostileDistance then precise.lastHostileIndex, b.terrainFaction = i, ctx.profile end
        cost, yards = cost + length * factor, yards + length
    end
    if options.passages then markPassages(st, precise, work, options.plannedPassages) end
    return { state = "ready", path = precise, cost = cost, yards = yards, wet = 0, swimFactor = ctx.swim,
        startSurface = precise[1], goalSurface = precise[#precise] }
end

-- Keep the possible ends of the observed walk, not a list of positions to
-- retrace on each poll. Only a short sequence of neighbouring, dry indoor
-- columns in one resident Forever tile can narrow the set.
local function indoorTrail(ctx, tile, p, candidates, trail)
    if #candidates > 4 then return end
    for _, node in ipairs(candidates) do
        if wet(tile, node) then return end
    end
    local cell = base(tile, candidates[1])
    -- A small token distinguishes reloaded pages without pinning a retired grid.
    tile.trailToken = tile.trailToken or {}
    if trail == true or trail.token ~= tile.trailToken then
        return { token = tile.trailToken, key = tile.key, cell = cell, nodes = candidates,
            x = p.x, y = p.y, originX = p.x, originY = p.y, crossings = 0 }
    end
    if cell ~= trail.cell then
        local cells = ctx.st.cells
        local dx = floor(cell / cells) - floor(trail.cell / cells)
        local dy = cell % cells - trail.cell % cells
        -- A diagonal sample can straddle two different doors. Do not infer
        -- which one was used, or try a search outside the planning budget.
        if abs(dx) + abs(dy) ~= 1 then return end
        local d = directions[(dx + 1) * 3 + dy + 1]
        local reached = {}
        for _, b in ipairs(candidates) do
            for _, a in ipairs(trail.nodes) do
                local open = stepOpen(ctx, tile, a, tile, b, nil, nil, d)
                local arcs = tile.outgoing[a]
                if not open and arcs then
                    if #arcs > 16 then return end
                    for i = 1, #arcs, 2 do
                        if arcs[i] == b then open = true; break end
                    end
                end
                if open then
                    -- An abrupt drop or uncertain fine geometry cannot prove
                    -- another floor by eliminating this one.
                    if abs(tile.z[a] - tile.z[b]) > 3.5 then return end
                    local from = { x = trail.x, y = trail.y, z = tile.z[a] }
                    local to = { x = p.x, y = p.y, z = tile.z[b] }
                    if Detail then
                        local clear, missing = Detail.Sight(ctx.st, from, to)
                        if missing or clear == false then return end
                    end
                    if solid(ctx, from, to) then return end
                    reached[#reached + 1] = b
                    break
                end
            end
        end
        if #reached == 0 then return end
        trail.cell, trail.nodes, trail.crossings = cell, reached, trail.crossings + 1
    end
    trail.x, trail.y = p.x, p.y
    -- Require two observed crossings and a net displacement of at least
    -- one column. Oscillating on a boundary cannot identify a floor.
    if #trail.nodes == 1 and trail.crossings >= 2
        and (p.x - trail.originX)^2 + (p.y - trail.originY)^2 >= ctx.st.unit^2 then
        trail.height = tile.z[trail.nodes[1]]
    else
        trail.height = nil
    end
    return trail
end

function Engine.Height(world, p, previous, work, trail)
    local st = Data.State(world, work)
    if not st then return end
    -- A stationary retry need not rebuild the column, but a page eviction
    -- or newly loaded recorded floor hint must still invalidate the result.
    if type(trail) == "table" and p.x == trail.x and p.y == trail.y
        and not st.floorHints and not previous and not work and p.z == nil and p.indoors == true then
        local current = Data.Grid(st, trail.key)
        if current and current.trailToken == trail.token then return nil, nil, trail end
    end
    local ctx = context(st, nil, work)
    local tile, node, indoor = selectSurface(ctx, p, previous, false, false)
    if node then
        local witness = point(st, tile, node)
        witness.x, witness.y = p.x, p.y
        if p.z == nil and type(previous) == "table" then
            local prior = previous
            if not prior.key and prior.x and prior.y and prior.z then
                local priorTile, priorNode = selectSurface(ctx, prior, nil, false, false)
                if not priorNode then return end
                prior = point(st, priorTile, priorNode)
                prior.x, prior.y, prior.z = previous.x, previous.y, previous.z
            end
            if prior.key and prior.node and not trace(ctx, prior, witness) then return end
        end
        return tile.z[node], witness
    end
    if trail and not previous and not work and p.indoors == true and indoor and #indoor > 1 then
        return nil, nil, indoorTrail(ctx, tile, p, indoor, trail)
    end
    if Detail and not previous and not indoor then return Detail.Height(st, p, work) end
end

function Engine.Sight(world, from, to, options, work)
    local st = Data.State(world, work)
    if not st then return nil end
    local ctx = context(st, options, work)
    if Detail then
        local proof, missing = Detail.Sight(st, from, to, work)
        if missing then return nil end
        if proof ~= nil then
            if not proof then return false end
            local a = { x = from.x, y = from.y, z = from.z or Detail.Height(st, from, work) }
            local b = { x = to.x, y = to.y, z = to.z or Detail.Height(st, to, work) }
            local clear = a.z and b.z and not solid(ctx, a, b)
            return clear, clear and "walk" or nil
        end
    end
    local first, start = selectSurface(ctx, from, nil, false, false)
    local last, finish = selectSurface(ctx, to, nil, true, false)
    if ctx.unavailable then return nil end
    if not start or not finish then return false end
    local a, b = point(st, first, start), point(st, last, finish)
    a.x, a.y, a.z = from.x, from.y, from.z or a.z
    b.x, b.y, b.z = to.x, to.y, to.z or b.z
    local yes = a.mode == b.mode and trace(ctx, a, b, nil, a.mode)
    if yes then return true, ctx.waterWalking and "walk" or b.mode end
    if ctx.unavailable then return nil end
    return false
end
