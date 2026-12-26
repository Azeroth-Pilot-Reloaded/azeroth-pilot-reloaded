-- SPDX-License-Identifier: GPL-3.0-or-later
local Lib = LibStub("LibAPRNavigation-1.0")
local runtime = Lib._TerrainNamespace
local enemyBits = { Alliance = 16, Horde = 8 }
local hostileMultiplier = 20
local styles = {
    balanced = { 1, 0.8, 1.3, 2.5, 2, 1 },
    fastest = { 1, 1, 1, 1.2, 2, 1 },
    roads = { 1, 0.5, 1.6, 4, 2, 1 },
}

-- Both terrain formats use the same low three class bits and faction flags.
local landByStyle = {}
function Lib.GetTerrainLandPrices(style, faction)
    local rates = styles[style] or styles.balanced
    local enemy = enemyBits[faction]
    local profiles = landByStyle[rates]
    if not profiles then
        profiles = {}
        landByStyle[rates] = profiles
    end
    local land = profiles[enemy or 0]
    if not land then
        land = {}
        for class = 0, 47 do
            local penalty = enemy and math.floor(class / enemy) % 2 == 1 and hostileMultiplier or 1
            land[class] = (rates[class % 8 + 1] or 1) * penalty
        end
        profiles[enemy or 0] = land
    end
    return land, enemy
end

function runtime.Prices(request, swim)
    local land = Lib.GetTerrainLandPrices(request.style, request.profile)
    local water = {}
    local multiplier = request.waterWalking and 1 or swim
    for class = 0, 31 do water[class] = land[class] * multiplier end
    return land, water
end

function runtime.FactionCostContext(st, faction, load)
    local enemy = enemyBits[faction]
    if st and enemy and st.data.factionCosts == true then
        return {st = st, enemy = enemy, load = load, tiles = {}}
    end
end

local function SurfaceAt(context, x, y, z)
    local grid, st = runtime.PathGrid, context.st
    local key, cell = grid.locate(st, x, y)
    if not key then return 0, false end
    local tile = context.tiles[key]
    if tile == nil then
        tile = st.grid[key]
        if not tile and context.load then tile = grid.grid(st, key) end
        if not tile then
            if not context.load then return nil end
            context.tiles[key] = false
        else
            context.tiles[key] = tile
        end
    end
    if not tile then return 0, false end
    local node = z and grid.endpoint(st, tile, cell, z, x, y) or cell
    return tile.class[node] or 0, (tile.bits[node] or 0) >= 32
end

-- Integrate each traversed cell by its share of the segment. Height picks
-- the walked floor at bridges and interiors when measuring a complete path.
function Lib.GetTerrainSegmentRates(context, a, b, sample)
    if not context then return 0 end
    local work = context.work
    if not sample then sample, work = SurfaceAt, runtime.Work end
    local st = context.st
    local dx, dy = b.x - a.x, b.y - a.y
    if dx == 0 and dy == 0 and not context.land then return 0 end
    local gx, gy = (a.x - st.x0) / st.unit, (a.y - st.y0) / st.unit
    local stepX, stepY = math.huge, math.huge
    local nextX, nextY = math.huge, math.huge
    if dx ~= 0 then
        stepX = st.unit / math.abs(dx)
        nextX = (dx > 0 and (math.floor(gx) + 1 - gx) or (gx - math.ceil(gx) + 1)) * stepX
    end
    if dy ~= 0 then
        stepY = st.unit / math.abs(dy)
        nextY = (dy > 0 and (math.floor(gy) + 1 - gy) or (gy - math.ceil(gy) + 1)) * stepY
    end
    local position, hostile, landRate, swimRate, wet, initialHostile = 0, 0, 0, 0, 0, 0
    while position < 1 do
        if work then work() end
        local limit = math.min(1, nextX, nextY)
        if limit > position then
            local midpoint = (position + limit) / 2
            local z = context.land and a.z and b.z and a.z + (b.z - a.z) * midpoint
            local class, water, danger = sample(context, a.x + midpoint * dx, a.y + midpoint * dy, z)
            if class == nil then return nil end
            local share = limit - position
            if context.enemy and math.floor(class / context.enemy) % 2 == 1 then
                hostile = hostile + share
                if initialHostile == position then initialHostile = limit end
            end
            if context.land then
                local rate = (context.land[class] or 1) * (danger or 1)
                if water and not context.waterWalking then
                    wet, swimRate = wet + share, swimRate + rate * share
                else
                    landRate = landRate + rate * share
                end
            end
        end
        if nextX == limit then nextX = nextX + stepX end
        if nextY == limit then nextY = nextY + stepY end
        position = limit
    end
    return hostile, landRate, swimRate, wet, initialHostile
end

runtime.SegmentRates = Lib.GetTerrainSegmentRates

function runtime.HostileFraction(context, a, b)
    return (runtime.SegmentRates(context, a, b))
end

function runtime.HostileDistance(context, a, b)
    local fraction = runtime.HostileFraction(context, a, b)
    if fraction == nil then return nil end
    return math.sqrt((b.x - a.x)^2 + (b.y - a.y)^2) * fraction
end

function runtime.WithFactionCost(seconds, hostileFraction)
    return seconds * (1 + (hostileMultiplier - 1) * hostileFraction)
end
