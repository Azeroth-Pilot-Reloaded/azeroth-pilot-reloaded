-- SPDX-License-Identifier: GPL-3.0-or-later
-- Expose Retail's existing, paged collision data to the shared walking search.
-- No second grid cache, client data import or decoding during cursor updates.
local runtime = LibStub("LibAPRNavigation-1.0")._TerrainNamespace
local grid, floor = runtime.PathGrid, math.floor
local Data = {
    Position = grid.position, Number = grid.number, Digit = grid.digit, Nearest = grid.closest,
    Layer = grid.layer, Step = runtime.CanStep, CenterHeight = grid.centerHeight, Endpoint = grid.endpoint,
}
runtime.RetailBase = { Data = Data }

function Data.State(world)
    local st = grid.State(world)
    if not st then return end
    st.world, st.cells, st.nx, st.ny = world, st.c, st.data.nx, st.data.ny
    return st
end

function Data.Locate(st, x, y)
    local c = st.cells
    if x < 0 or y < 0 or x >= st.nx * c or y >= st.ny * c then return end
    return floor(x / c) * st.ny + floor(y / c), x % c * c + y % c
end

local empty = {}
function Data.Grid(st, key, work)
    local tile = st.grid[key] or work and grid.grid(st, key)
    if not tile then return nil, not work end
    tile.base, tile.incoming, tile.outgoing = tile.cell, empty, empty
    return tile
end

function Data.Graph(st, key, work)
    local graph = st.graph[key] or work and grid.graphPage(st, key)
    if not graph then return nil, not work end
    if not graph.offsets then
        local offsets = {}
        for i, node in ipairs(graph.nodes) do
            if work then work() end
            offsets[i - 1] = node.first
        end
        graph.count, graph.offsets = #graph.nodes, offsets
    end
    return graph
end

function Data.Entrance(graph, index)
    local node = graph and graph.nodes[index + 1]
    if node then return node.cell, node.layer, nil, node.degree end
end

-- A known height or a confirmed landing wins. Without Z, seed the search
-- from every compatible storey, never from an overhead roof for an indoor
-- observation. Keep a passive height unknown until a single surface remains.
function Data.Surfaces(st, tile, cell, p, previous, goal, snap)
    local height = p.z or (previous and previous.z)
    if height then
        local node, gap = grid.endpoint(st, tile, cell, height, p.x, p.y)
        if node and gap <= 10 then return tile, node, { node } end
        return
    end
    local layers, candidates = tile.layers[cell], {}
    for i = 0, layers and #layers or 0 do
        local node = i == 0 and cell or layers[i]
        local class = (tile.class[node] or 0) % 8
        if tile.z[node] and (p.indoors == nil or (class == 4) == p.indoors) then
            candidates[#candidates + 1] = node
        end
    end
    if #candidates == 1 or snap and not goal and p.indoors ~= nil then
        return tile, candidates[1], candidates
    end
end

-- Shortcuts must respect the same directed links, subcell clearance and
-- support triangles that the live arrow uses. A blocked bend stays visible.
function Data.Trace(ctx, a, b, ceiling, mode)
    local proof
    if ctx.work then
        proof = ctx.proof
        if not proof then
            proof = {land = ctx.land, water = ctx.land}
            ctx.proof = proof
        end
        proof.mode = mode
    end
    return runtime.Sight(ctx.st.world, a.x, a.y, a.z, b.x, b.y, b.z, proof, ceiling)
end
