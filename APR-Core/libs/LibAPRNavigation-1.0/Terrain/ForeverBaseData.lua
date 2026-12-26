-- SPDX-License-Identifier: GPL-3.0-or-later
local Lib = LibStub("LibAPRNavigation-1.0")
local Engine = {}
Lib.ForeverNavigation = Engine

local floor, abs = math.floor, math.abs
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local symbols = {}
for i = 1, #alphabet do symbols[alphabet:byte(i)] = i - 1 end

local function number(bytes, pos, width)
    local value = 0
    for i = pos, pos + width - 1 do value = 64 * value + symbols[bytes:byte(i)] end
    return value
end

local function varint(bytes, pos, base, digit)
    local value, place = 0, 1
    repeat
        local code = digit(bytes:byte(pos))
        value, pos = value + code % base * place, pos + 1
        if code < base then return value, pos end
        place = place * base
    until place >= 2 ^ 52
    error("Forever navigation variable integer exceeds range")
end

local function digit(byte) return symbols[byte] end
local function binary(byte) return byte end
local function column(bytes, pos) return varint(bytes, pos, 32, digit) end
local function signed(value)
    if value % 2 == 0 then return value / 2 end
    return -(value + 1) / 2
end

local function bigEndian(bytes, pos)
    local a, b, c = bytes:byte(pos, pos + 2)
    return (a * 256 + b) * 256 + c
end

function Engine.GetData(world)
    return APRForeverNavigationData and APRForeverNavigationData[world],
        APRForeverNavigationRecordedFloorHints and APRForeverNavigationRecordedFloorHints[world]
end

function Engine.HasMap(world)
    local data = Engine.GetData(world)
    return type(data) == "table" and data.format == "base" and data.ready == true
end

local worlds = {}
local function state(world)
    local data, floorHints = Engine.GetData(world)
    if type(data) ~= "table" or data.format ~= "base" or data.ready ~= true then return end
    local catalogue = Lib.datasets.forever
    local passages, geography = catalogue and catalogue.passages, catalogue and catalogue.geography
    local current = worlds[world]
    if not current or current.data ~= data or current.passages ~= passages or current.geography ~= geography then
        local tile = 1600 / 3
        current = {
            world = world, data = data, floorHints = floorHints, passages = passages, geography = geography,
            chokepoints = passages and passages.chokepoints and passages.chokepoints[world],
            cells = data.cells, count = data.cells ^ 2, unit = tile / data.cells,
            x0 = tile * data.cx0, y0 = tile * data.cy0, nx = data.nx, ny = data.ny,
            regions = {}, grids = {}, graphs = {}, floorHintTiles = {}, details = {},
            spawns = {}, zones = {}, serial = 0,
        }
        worlds[world] = current
    end
    return current
end

local function locate(st, x, y)
    if x < 0 or y < 0 or x >= st.nx * st.cells or y >= st.ny * st.cells then return end
    return floor(x / st.cells) * st.ny + floor(y / st.cells), x % st.cells * st.cells + y % st.cells
end

local function coordinates(st, key, cell)
    return floor(key / st.ny) * st.cells + floor(cell / st.cells),
        key % st.ny * st.cells + cell % st.cells
end

local function position(st, key, cell)
    local x, y = coordinates(st, key, cell)
    return st.x0 + (x + 0.5) * st.unit, st.y0 + (y + 0.5) * st.unit
end

-- Retain offsets into the original region string. A lookup copies only the
-- compressed blocks it uses, and the directory becomes visible atomically.
local function region(st, id, work)
    if st.regions[id] then return st.regions[id] end
    if not work or (InCombatLockdown and InCombatLockdown()) then return end
    local bytes = st.data.regions and st.data.regions[id]
    if type(bytes) ~= "string" then return end
    local split = assert(bytes:find(":", 1, true))
    local names, entries = {}, {}
    for name in bytes:sub(1, split - 1):gmatch("[^,]+") do
        local pages = {}
        names[#names + 1], entries[name] = pages, pages
    end
    local cursor = split + 1
    while cursor <= #bytes do
        work()
        local field = bytes:byte(cursor)
        local key = bigEndian(bytes, cursor + 1)
        local blocks = bytes:byte(cursor + 4)
        cursor = cursor + 5
        names[field][key] = cursor * 256 + blocks
        for _ = 1, math.max(1, blocks) do
            cursor = cursor + 3 + bigEndian(bytes, cursor)
        end
    end
    assert(cursor == #bytes + 1, "Invalid Forever navigation region length")
    local result = { bytes = bytes, entries = entries }
    st.regions[id] = st.regions[id] or result
    return st.regions[id]
end

local function decompress(bytes, binaryData)
    local api = C_EncodingUtil
    local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Zlib
    if not api or not api.DecompressString or not method then return end
    if not binaryData then
        bytes = api.DecodeBase64 and api.DecodeBase64(bytes)
        if not bytes then return end
    end
    return api.DecompressString(bytes, method)
end

local function regionField(st, id, name, key, work)
    local data = region(st, id, work)
    local pages = data and data.entries[name]
    local slot = pages and pages[key]
    if not slot then return nil, true end
    local bytes, cursor, count = data.bytes, floor(slot / 256), slot % 256
    local binaryData = st.data.blocks ~= "base64-zlib"
    local parts = {}
    for i = 1, math.max(1, count) do
        work(true) -- Check the deadline before the native decode and inflate.
        local length = bigEndian(bytes, cursor)
        local encoded = bytes:sub(cursor + 3, cursor + length + 2)
        parts[i] = decompress(encoded, binaryData)
        if not parts[i] then return nil, true end
        cursor = cursor + length + 3
    end
    return table.concat(parts)
end

local function decompressBlocks(blocks, work, binaryData)
    local chunks = {}
    for i = 1, #blocks do
        work(true)
        chunks[i] = decompress(blocks[i], binaryData)
        if not chunks[i] then return nil, true end
    end
    return table.concat(chunks)
end

local function field(st, name, key, work)
    local data = st.data
    local unpacked = data[name] and data[name][key]
    if unpacked ~= nil then return unpacked end
    local blocks = data.packed and data.packed[name] and data.packed[name][key]
    if not blocks then return end
    if not work then return nil, true end
    if type(blocks) == "number" then
        return regionField(st, blocks, "packed." .. name, key, work)
    end
    return decompressBlocks(blocks, work, data.blocks == "zlib")
end

local function cache(st, cacheName, key, limit, read, work)
    local pages = st[cacheName]
    local page = pages[key]
    if not page then
        if not work then return nil, true end
        local missing
        page, missing = read(st, key, work)
        if missing then return nil, true end
        page = pages[key] or page or { absent = true }
        pages[key] = page
        local count, oldest, age = 0, nil, math.huge
        for id, candidate in pairs(pages) do
            count = count + 1
            if id ~= key and candidate.stamp < age then oldest, age = id, candidate.stamp end
        end
        if count > limit and oldest then pages[oldest] = nil end
    end
    st.serial = st.serial + 1
    page.stamp = st.serial
    if not page.absent then return page end
end

local function runs(bytes, size, work, classTile)
    local values, length, value = {}, 0, nil
    local hasRoads = false
    for i = 1, #bytes do
        work()
        local symbol = digit(bytes:byte(i))
        local count = 1
        if symbol < 48 then
            value = symbol
            if classTile and not hasRoads then hasRoads = value % 8 == 1 end
        else
            count = symbol - 47
        end
        assert(value and length + count <= size, "Invalid Forever navigation run")
        for n = length, length + count - 1 do values[n] = value end
        length = length + count
    end
    if classTile then classTile.hasRoads = hasRoads end
    return values, length
end

local function heights(st, grid, bytes, work)
    local p, remaining, delta, last = 1, 0, 0, 0
    local z = grid.z
    for cell = 0, st.count - 1 do
        work()
        if grid.bits[cell] >= 16 then
            local pred = (cell % st.cells > 0 and z[cell - 1]) or z[cell - st.cells] or last
            if remaining == 0 then
                local code = digit(bytes:byte(p))
                p = p + 1
                if code == 47 then
                    pred, delta, p = (number(bytes, p, 2) - 2048) * st.data.zstep, 0, p + 2
                else
                    assert(code < 47, "Unexpected Forever navigation height repeat")
                    delta = (code - 23) * st.data.zstep
                    while p <= #bytes and digit(bytes:byte(p)) >= 48 do
                        remaining, p = remaining + digit(bytes:byte(p)) - 47, p + 1
                    end
                end
            else
                remaining = remaining - 1
            end
            last = pred + delta
            z[cell] = last
        end
    end
    assert(p == #bytes + 1 and remaining == 0, "Invalid Forever navigation height length")
end

local function floors(st, grid, bytes, work)
    if not bytes then return st.count end
    local count, cursor = column(bytes, 1)
    local cells, cell, size = {}, -1, 0
    for i = 1, count do
        work()
        local gap
        gap, cursor = column(bytes, cursor)
        cell = cell + gap + 1
        assert(cell < st.count)
        cells[i] = cell
    end
    local counts = cursor
    for i = counts, counts + count - 1 do
        work()
        size = size + digit(bytes:byte(i))
    end
    local values = counts + count
    cursor = values + size
    local node, firstHeight = st.count, 0
    for i = 1, count do
        local base, length = cells[i], digit(bytes:byte(counts + i - 1))
        local z, layers = firstHeight, {}
        grid.layers[base] = layers
        for layer = 1, length do
            work()
            local delta
            delta, cursor = column(bytes, cursor)
            z = z + signed(delta)
            if layer == 1 then firstHeight = z end
            grid.bits[node] = 16 * digit(bytes:byte(values + node - st.count))
            grid.z[node], grid.base[node], layers[layer] = z, base, node
            node = node + 1
        end
    end
    for i = st.count, node - 1 do
        work()
        grid.steps[i] = number(bytes, cursor, 2) % 256
        cursor = cursor + 2
    end
    local links
    links, cursor = column(bytes, cursor)
    local source, nodes = 0, {}
    for i = 1, links do
        work()
        local delta
        delta, cursor = column(bytes, cursor)
        source = source + signed(delta)
        assert(source >= 0 and source < node)
        nodes[i] = source
    end
    for i = 1, links do
        work()
        local direction = digit(bytes:byte(cursor + i - 1))
        local layer = digit(bytes:byte(cursor + links + i - 1))
        assert(direction < 8)
        local key = nodes[i] * 8 + direction
        local list = grid.links[key] or {}
        list[#list + 1], grid.links[key] = layer, list
    end
    assert(cursor + 2 * links == #bytes + 1, "Invalid Forever navigation floor length")
    return node
end

-- Contract just the grid intervals crossed by a short arc. This preserves the
-- normal A* bound elsewhere, even when a single arc is free. Directed arcs use
-- the same geometric bound in both searches, without adding a reciprocal edge.
local function contract(axis, a, b, scale, work)
    if b < a then a, b = b, a end
    for i = a + 1, b do
        if i > a + 1 then work() end
        axis[i] = math.min(axis[i] or 1, scale)
    end
end

local function accumulateBounds(x, y, cells, work)
    -- Prefix sums make each estimate a pair of lookups, with no arc scan.
    for i = 1, cells - 1 do
        work()
        x[i] = x[i - 1] + (x[i] or 1)
        y[i] = y[i - 1] + (y[i] or 1)
    end
end

local function arcs(st, grid, size, bytes, work)
    if not bytes then return end
    local count, pos = column(bytes, 1)
    local from, source, target = {}, 0, {}
    local boundX, boundY
    -- One more pair of axes covers both discounted road profiles.
    local roadRate = grid.hasRoads and Lib.GetTerrainLandPrices("balanced")[1]
    local roadX, roadY
    local cells, diagonal = st.cells, math.sqrt(2) - 1
    for i = 1, count do
        work()
        local delta
        delta, pos = column(bytes, pos)
        source = source + delta
        from[i] = source
    end
    for i = 1, count do
        work()
        local delta
        delta, pos = column(bytes, pos)
        target[i] = from[i] + signed(delta)
        -- Know all incoming arc endpoints before deriving the lower bounds.
        local b = target[i]
        if not grid.incoming[b] then grid.incoming[b] = {} end
    end
    for i = 1, count do
        work()
        local quarterYards
        quarterYards, pos = column(bytes, pos)
        local a, b = from[i], target[i]
        assert(a < size and b >= 0 and b < size)
        local outgoing, incoming = grid.outgoing[a] or {}, grid.incoming[b]
        local yards = quarterYards / 4
        outgoing[#outgoing + 1], outgoing[#outgoing + 2] = b, yards
        incoming[#incoming + 1], incoming[#incoming + 2] = a, yards
        grid.outgoing[a] = outgoing

        -- Extra floors share their base cell's XY. Each interval can only
        -- shrink, so the resulting octile distance never exceeds arc length.
        local first, last = grid.base[a] or a, grid.base[b] or b
        if first ~= last then
            local x, y = floor(first / cells), first % cells
            local u, v = floor(last / cells), last % cells
            local dx, dy = abs(x - u), abs(y - v)
            local span = (math.max(dx, dy) + diagonal * math.min(dx, dy)) * st.unit
            if yards < span then
                if not boundX then boundX, boundY = { [0] = 0 }, { [0] = 0 } end
                contract(boundX, x, u, yards / span, work)
                contract(boundY, y, v, yards / span, work)
                if roadRate then
                    -- An off-road landing costs at least the full land rate.
                    -- A non-road departure with no incoming arc must itself
                    -- be entered by a full grid step. Its surplus can cover
                    -- part of this arc, provided the search subtracts that
                    -- allowance at the departure itself (including a start).
                    local paid = yards * ((grid.class[b] or 0) % 8 == 1 and roadRate or 1)
                    if not grid.incoming[a] and (grid.class[a] or 0) % 8 ~= 1 then
                        paid = paid + (1 - roadRate) * st.unit
                    end
                    local scale = paid / (roadRate * span)
                    if scale < 1 then
                        if not roadX then roadX, roadY = { [0] = 0 }, { [0] = 0 } end
                        contract(roadX, x, u, scale, work)
                        contract(roadY, y, v, scale, work)
                    end
                end
            end
        end
    end
    assert(pos == #bytes + 1, "Invalid Forever navigation arc length")
    if boundX then
        accumulateBounds(boundX, boundY, cells, work)
        grid.boundX, grid.boundY = boundX, boundY
        if roadX then accumulateBounds(roadX, roadY, cells, work) end
        grid.roadRate, grid.roadX, grid.roadY = roadRate, roadX, roadY
    end
end

local increments = { 1, -1, 0, 0, 1, 1, -1, -1 }
local sides = { 0, 0, 1, -1, 1, -1, 1, -1 }
local function flag(bits, mask) return floor(bits / mask) % 2 == 1 end

local function open(bits, a, b, d)
    if d == 1 then return not flag(bits[a], 1) end
    if d == 2 then return not flag(bits[b], 1) end
    if d == 3 then return not flag(bits[a], 2) end
    return not flag(bits[b], 2)
end

local function baseMoves(st, tile, cell)
    local c, bits, z = st.cells, tile.bits, tile.z
    local x, y = floor(cell / c), cell % c
    local mask = 0
    for d = 1, 8 do
        local ox, oy = increments[d], sides[d]
        local nx, ny = x + ox, y + oy
        if nx >= 0 and nx < c and ny >= 0 and ny < c then
            local endCell = nx * c + ny
            if z[endCell] then
                local pass
                if d <= 4 then
                    pass = open(bits, cell, endCell, d)
                else
                    local startBits = ox > 0 and bits[cell] or bits[endCell]
                    local xDir, yDir = ox > 0 and 1 or 2, oy > 0 and 3 or 4
                    local acrossX, acrossY = nx * c + y, x * c + ny
                    pass = flag(startBits, ox == oy and 4 or 8)
                        or (z[acrossX] and open(bits, cell, acrossX, xDir) and open(bits, acrossX, endCell, yDir))
                        or (z[acrossY] and open(bits, cell, acrossY, yDir) and open(bits, acrossY, endCell, xDir))
                end
                if pass then mask = mask + 2 ^ (d - 1) end
            end
        end
    end
    tile.moves[cell] = mask
    return mask
end

local function readGrid(st, key, work)
    local raw, missing = field(st, "grid", key + 1, work)
    if not raw then return nil, missing end
    local height = field(st, "height", key + 1, work)
    if not height then return nil, true end
    local floorBytes, floorMissing = field(st, "floor", key + 1, work)
    local arcBytes, arcMissing = field(st, "arc", key + 1, work)
    local classBytes, classMissing = field(st, "class", key + 1, work)
    if floorMissing or arcMissing or classMissing then return nil, true end
    local bits, count = runs(raw, st.count, work)
    assert(count == st.count, "Invalid Forever navigation grid length")
    local tile = { key = key, bits = bits, z = {}, layers = {}, base = {}, steps = {}, moves = {},
        links = {}, outgoing = {}, incoming = {} }
    heights(st, tile, height, work)
    local size = floors(st, tile, floorBytes, work)
    tile.class = runs(classBytes or "", size, work, tile)
    arcs(st, tile, size, arcBytes, work)
    return tile
end

local function readGraph(st, key, work)
    local bytes, missing = field(st, "graph", key + 1, work)
    if not bytes then return nil, missing end
    local count = number(bytes, 1, 2)
    local offsets, position = {}, 3 + 7 * count
    for index = 0, count - 1 do
        work()
        offsets[index] = position
        position = position + 14 * digit(bytes:byte(9 + 7 * index))
    end
    assert(position == #bytes + 1, "Invalid Forever navigation graph length")
    return { bytes = bytes, count = count, offsets = offsets }
end

local function entrance(graph, index)
    if not graph or index < 0 or index >= graph.count then return end
    local bytes, pos = graph.bytes, 3 + index * 7
    return number(bytes, pos, 3), digit(bytes:byte(pos + 3)),
        number(bytes, pos + 4, 2), digit(bytes:byte(pos + 6))
end

local function layered(grid, cell, layer)
    if layer == 0 then return grid.z[cell] and cell end
    local floors = grid.layers[cell]
    return floors and floors[layer]
end

local function nearest(grid, cell, height)
    local node = grid.z[cell] and cell
    if height == nil then return node, node and 0 end
    local gap = node and abs(grid.z[node] - height)
    local floors = grid.layers[cell]
    for i = 1, floors and #floors or 0 do
        local floorNode = floors[i]
        local dz = abs(grid.z[floorNode] - height)
        if not gap or dz < gap then node, gap = floorNode, dz end
    end
    return node, gap
end

local function zone(st, key, cell)
    local zones = st.zones[key]
    if zones == nil then
        local bytes = st.data.zone and st.data.zone[key + 1]
        zones = {}
        local cursor, index, value = 1, 0, 0
        while bytes and cursor <= #bytes do
            local code = digit(bytes:byte(cursor))
            local count = 1
            if code < 48 then
                value, cursor = number(bytes, cursor, 2), cursor + 2
            else
                count, cursor = code - 47, cursor + 1
            end
            for i = index, index + count - 1 do zones[i] = value end
            index = index + count
        end
        st.zones[key] = zones
    end
    local scale = 16 / st.cells
    return zones[floor(floor(cell / st.cells) * scale) * 16 + floor(cell % st.cells * scale)]
end

local function zoneAt(st, point)
    local key, cell = locate(st, floor((point.x - st.x0) / st.unit), floor((point.y - st.y0) / st.unit))
    if key then return zone(st, key, cell) end
end

local function readFloorHintTile(st, key, work)
    local col, row = floor(key / 64), key % 64
    local bytes = st.floorHints and st.floorHints[col .. "_" .. row]
    if not bytes then return end
    if type(bytes) == "table" then
        local missing
        bytes, missing = decompressBlocks(bytes, work)
        if not bytes then return nil, missing end
    end
    local cells, cursor, cell, height = {}, 1, 0, 0
    while cursor <= #bytes do
        work()
        local a, dz
        a, cursor = varint(bytes, cursor, 128, binary)
        dz, cursor = varint(bytes, cursor, 128, binary)
        local weight = a % 4
        cell, height = cell + floor(a / 4), height + signed(dz)
        local entries = cells[cell] or {}
        entries[#entries + 1], entries[#entries + 2] = height / 4, weight
        cells[cell] = entries
    end
    return cells
end

local function recordedFloorHint(st, x, y, near, work)
    if not st.floorHints then return end
    local unit = (1600 / 3) / 128
    local row, col = 4096 - x / unit, 4096 - y / unit
    local bestHeight, bestWeight, bestDistance, bestGap
    for r = floor(row) - 1, floor(row) + 1 do
        for c = floor(col) - 1, floor(col) + 1 do
            local distance = ((r + 0.5 - row) ^ 2 + (c + 0.5 - col) ^ 2) * unit ^ 2
            if distance <= (4 + unit / 2) ^ 2 then
                local tile = cache(st, "floorHintTiles", floor(c / 128) * 64 + floor(r / 128), 16, readFloorHintTile, work)
                local levels = tile and tile[(r % 128) * 128 + c % 128]
                for i = 1, levels and #levels or 0, 2 do
                    local height, weight = levels[i], levels[i + 1]
                    local gap = near and abs(height - near) or 0
                    if gap <= 10 and (not bestWeight or weight > bestWeight
                        or (weight == bestWeight and (distance < bestDistance
                        or (distance == bestDistance and gap < bestGap)))) then
                        bestHeight, bestWeight, bestDistance, bestGap = height, weight, distance, gap
                    end
                end
            end
        end
    end
    return bestHeight, bestWeight
end

local function spawn(st, x, y, work)
    local best, distance = nil, 64
    for dx = -8, 8, 16 do
        for dy = -8, 8, 16 do
            local key = locate(st, floor((x + dx - st.x0) / st.unit), floor((y + dy - st.y0) / st.unit))
            if key then
                local points = st.spawns[key]
                if points == nil and work then
                    local raw, missing = field(st, "spawn", key + 1, work)
                    if not missing then
                        points = {}
                        for value in (raw or ""):gmatch("%S+") do
                            work()
                            points[#points + 1] = tonumber(value)
                        end
                        st.spawns[key] = points
                    end
                end
                for i = 1, points and #points or 0, 3 do
                    local d = (points[i] - x) ^ 2 + (points[i + 1] - y) ^ 2
                    if d <= distance and (not best or d < distance) then best, distance = points[i + 2], d end
                end
            end
        end
    end
    return best
end

local Data = {
    State = state, Locate = locate, Coordinates = coordinates, Position = position,
    Nearest = nearest, Layer = layered, Entrance = entrance, Zone = zone, ZoneAt = zoneAt, BaseMoves = baseMoves,
    RecordedFloorHint = recordedFloorHint, Spawn = spawn, Number = number, Digit = digit,
}

function Data.Grid(st, key, work)
    return cache(st, "grids", key, 8, readGrid, work)
end

function Data.Graph(st, key, work)
    return cache(st, "graphs", key, 128, readGraph, work)
end

local function detailSource(data, name)
    for key in name:gmatch("[^.]+") do
        data = data[key]
        if type(data) ~= "table" then return end
    end
    return data
end

local function regionID(directory, key)
    if not directory then return end
    local low, high = 0, #directory / 4 - 1
    while low <= high do
        local index = floor((low + high) / 2)
        local pos = index * 4 + 1
        local candidate = bigEndian(directory, pos)
        if candidate == key then return directory:byte(pos + 3) end
        if candidate < key then low = index + 1 else high = index - 1 end
    end
end

function Data.Detail(st, name, key, work)
    local source = detailSource(st.data, name)
    if not source then return end
    local id = regionID(source.directory, key)
    local direct = source[key]
    if not id and not direct then return end
    local function read(_, _, checkpoint)
        local raw
        if direct then
            checkpoint(true)
            raw = decompress(direct, source.directory ~= nil)
        else
            raw = regionField(st, id, name, key, checkpoint)
        end
        if not raw then return nil, true end
        return { bytes = raw }
    end
    local decoded, missing = cache(st, "details", name .. ":" .. key, 24, read, work)
    return decoded and decoded.bytes, missing
end

Engine.Data = Data
