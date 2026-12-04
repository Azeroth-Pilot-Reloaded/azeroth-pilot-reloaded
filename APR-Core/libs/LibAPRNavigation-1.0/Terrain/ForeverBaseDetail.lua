-- SPDX-License-Identifier: GPL-3.0-or-later
local Engine = LibStub("LibAPRNavigation-1.0").ForeverNavigation
local Data = Engine.Data
local floor, abs, min, max = math.floor, math.abs, math.min, math.max
local unit = 25 / 24
local coarseUnit = 25 / 3
local rowStep, columnStep = { 0, 1, 0, -1 }, { 1, 0, -1, 0 }

local function smallSigned(n, sign)
    if n < sign then return n end
    return n - 2 * sign
end

local function center(cell) return (16384 - cell) * unit end

local function altitude(surface, x, y)
    return surface.z + (x - center(surface.row)) * surface.slopeX + (y - center(surface.column)) * surface.slopeY
end

local function index(row, column, layer) return (row * 32768 + column) * 32 + layer end

local function find(st, row, column, layer, point, work)
    if row < 0 or row >= 32768 or column < 0 or column >= 32768 then return end
    local key = floor(row / 32) * 1024 + floor(column / 32)
    local bytes, missing = Data.Detail(st, "astraSurfaces", key, work)
    if not bytes then return nil, missing end
    assert(#bytes % 11 == 0, "Invalid Forever local surface length")
    local firstIndex = ((row % 32) * 32 + column % 32) * 32
    local targetIndex = firstIndex + (layer or 0)
    local low, high = 0, #bytes / 11
    while low < high do
        local pivot = floor((low + high) / 2)
        local a, b = bytes:byte(pivot * 11 + 1, pivot * 11 + 2)
        if a + b * 256 < targetIndex then low = pivot + 1 else high = pivot end
    end
    local answer
    for pos = low * 11 + 1, #bytes, 11 do
        local a, b, z0, z1, z2, sx, sy = bytes:byte(pos, pos + 6)
        local candidateLayer = a + b * 256 - firstIndex
        if candidateLayer < 0 or candidateLayer > 31 or (layer and candidateLayer ~= layer) then break end
        local candidate = {
            id = index(row, column, candidateLayer), row = row, column = column, layer = candidateLayer,
            z = smallSigned(z0 + z1 * 256 + z2 * 65536, 8388608) / 64,
            slopeX = smallSigned(sx, 128) / 64, slopeY = smallSigned(sy, 128) / 64,
            bytes = bytes, link = pos + 7,
        }
        if not point or point.z == nil or abs(point.z - altitude(candidate, point.x, point.y)) <= 0.55 then
            if answer then return end
            answer = candidate
        end
    end
    return answer
end

local function locate(st, point, work)
    return find(st, floor(16384.5 - point.x / unit), floor(16384.5 - point.y / unit), nil, point, work)
end

local function neighbor(st, from, direction, work, known)
    local layer = from.bytes:byte(from.link + direction - 1) - 1
    if layer < 0 or layer > 31 then return end
    local row, column = from.row + rowStep[direction], from.column + columnStep[direction]
    local id = index(row, column, layer)
    local destination, missing = known[id]
    if not destination then destination, missing = find(st, row, column, layer, nil, work) end
    if not destination then return nil, missing end
    local reverse = (direction + 1) % 4
    if destination.bytes:byte(destination.link + reverse) ~= from.layer + 1 then return end
    known[id] = destination
    return destination
end

local function join(st, surface, rowDirection, columnDirection, work, known)
    if not rowDirection or not columnDirection then
        return neighbor(st, surface, rowDirection or columnDirection, work, known)
    end
    local a, missingA = neighbor(st, surface, rowDirection, work, known)
    local b, missingB = neighbor(st, surface, columnDirection, work, known)
    if not a or not b then return nil, missingA or missingB end
    local ab, missingAB = neighbor(st, a, columnDirection, work, known)
    local ba, missingBA = neighbor(st, b, rowDirection, work, known)
    if ab and ba and ab.id == ba.id then return ab end
    return nil, missingAB or missingBA
end

local function waypoint(st, surface, x, y, z)
    x, y = x or center(surface.row), y or center(surface.column)
    return { x = x, y = y, z = z or altitude(surface, x, y), world = st.world, mode = "walk", detail = true }
end

-- Each interval is checked against the exact plane of its own collision
-- surface. An exact corner crossing must resolve to one identical floor in
-- both orders of orthogonal crossing.
local function trace(st, a, b, first, last, work, known)
    local vx, vy = (a.x - b.x) / unit, (a.y - b.y) / unit
    local ax, ay = 16384 - a.x / unit, 16384 - a.y / unit
    local steps = abs(first.row - last.row) + abs(first.column - last.column) + 2
    local position, surface = 0, first
    for _ = 1, steps do
        if work then work() end
        local tx = vx == 0 and math.huge or ((surface.row + (vx > 0 and 0.5 or -0.5)) - ax) / vx
        local ty = vy == 0 and math.huge or ((surface.column + (vy > 0 and 0.5 or -0.5)) - ay) / vy
        local stop = min(1, tx, ty)
        if stop < position - 1e-8 then return false end
        local height = altitude(surface, a.x, a.y)
        local difference = a.z - height
        local slope = b.z - a.z - (b.x - a.x) * surface.slopeX - (b.y - a.y) * surface.slopeY
        if max(abs(difference + slope * position), abs(difference + slope * stop)) > 0.19 then return false end
        if stop >= 1 - 1e-12 and surface.id == last.id then return true end
        local rd = tx <= stop + 1e-12 and (vx > 0 and 2 or 4)
        local cd = ty <= stop + 1e-12 and (vy > 0 and 1 or 3)
        if not rd and not cd then return false end
        local missing
        surface, missing = join(st, surface, rd, cd, work, known)
        if not surface then return missing and nil or false, missing end
        position = stop
    end
    return false
end

local function endpoints(st, from, to, work)
    local first, missingStart = locate(st, from, work)
    local last, missingEnd = locate(st, to, work)
    return first, last, missingStart or missingEnd
end

local function dryPatch(st, row, column, work)
    if row < 0 or row >= 4096 or column < 0 or column >= 4096 then return end
    local key = floor(row / 64) * 64 + floor(column / 64)
    local bytes, missing = Data.Detail(st, "localWalk.ground", key, work)
    if not bytes then return nil, missing end
    local pos = 4 * (row % 64 * 64 + column % 64) + 1
    local lo, hi, x, y = bytes:byte(pos, pos + 3)
    if not y or lo + hi * 256 == 32768 then return end
    return {
        z = smallSigned(lo + hi * 256, 32768) / 16,
        x = smallSigned(x, 128) * coarseUnit / 128,
        y = smallSigned(y, 128) * coarseUnit / 128,
    }
end

local function patchHeight(patch, x, y, row, column)
    return patch.z - (x - row) * patch.x - (y - column) * patch.y
end

local function coordinate(value) return 2048 - value / coarseUnit end

local function groundPoint(st, point, work)
    local x, y = coordinate(point.x), coordinate(point.y)
    local row, column = floor(x), floor(y)
    local patch, missing = dryPatch(st, row, column, work)
    if not patch then return nil, missing end
    local z = patchHeight(patch, x, y, row, column)
    if point.z and abs(point.z - z) > 1 then return end
    return z
end

-- These outdoor patches are explicitly dry. Each traversed patch proves the
-- interval and every seam must meet the previous patch at almost the same
-- height. At corners reject a diagonal past an unsupported orthogonal patch.
local function groundLine(st, a, b, work)
    if st.data.localWalk == nil then return end
    local ax, ay = coordinate(a.x), coordinate(a.y)
    local vx, vy = coordinate(b.x) - ax, coordinate(b.y) - ay
    local row, column = floor(ax), floor(ay)
    if vx < 0 and ax == row then row = row - 1 end
    if vy < 0 and ay == column then column = column - 1 end
    local limit = abs(floor(ax + vx) - row) + abs(floor(ay + vy) - column) + 2
    local line, t, lastHeight = {}, 0, nil
    local function add(fraction, z)
        line[#line + 1] = {
            x = a.x + fraction * (b.x - a.x), y = a.y + fraction * (b.y - a.y),
            z = z, world = st.world, mode = "walk", detail = true,
        }
    end
    for _ = 1, limit do
        if work then work() end
        local patch, missing = dryPatch(st, row, column, work)
        if not patch then return nil, missing end
        local tx = vx == 0 and math.huge or ((vx > 0 and row + 1 or row) - ax) / vx
        local ty = vy == 0 and math.huge or ((vy > 0 and column + 1 or column) - ay) / vy
        local stop = min(1, tx, ty)
        if stop < t - 1e-8 then return end
        local low = patchHeight(patch, ax + vx * t, ay + vy * t, row, column)
        if lastHeight then
            if abs(lastHeight - low) > 0.6 then return end
        else
            if a.z and abs(a.z - low) > 1 then return end
            add(0, a.z or low)
        end
        lastHeight = patchHeight(patch, ax + vx * stop, ay + vy * stop, row, column)
        if stop >= 1 then
            if b.z and abs(b.z - lastHeight) > 1 then return end
            add(1, b.z or lastHeight)
            return line
        end
        add(stop, lastHeight)
        local rowDirection, columnDirection = vx > 0 and 1 or -1, vy > 0 and 1 or -1
        if tx <= stop + 1e-10 and ty <= stop + 1e-10 then
            local x, mx = dryPatch(st, row + rowDirection, column, work)
            local y, my = dryPatch(st, row, column + columnDirection, work)
            if not x or not y then return nil, mx or my end
        end
        if tx <= stop + 1e-10 then row = row + rowDirection end
        if ty <= stop + 1e-10 then column = column + columnDirection end
        t = stop
    end
end

local Detail = {}
Engine.Detail = Detail

function Detail.Height(st, point, work)
    local surface, missing = locate(st, point, work)
    if surface then return altitude(surface, point.x, point.y) end
    if missing then return nil, true end
    return groundPoint(st, point, work)
end

function Detail.Sight(st, from, to, work)
    local first, last, missing = endpoints(st, from, to, work)
    if not first or not last then
        if missing then return nil, true end
        local line, loading = groundLine(st, from, to, work)
        if line then
            local a, b = line[1], line[#line]
            local dz = b.z - a.z
            local vx, vy = b.x - a.x, b.y - a.y
            local length = vx * vx + vy * vy
            for i = 2, #line - 1 do
                local p = line[i]
                local progress = ((p.x - a.x) * vx + (p.y - a.y) * vy) / length
                if abs(a.z + dz * progress - p.z) > 1 then return false end
            end
            return true
        end
        return nil, loading
    end
    local a, b = waypoint(st, first, from.x, from.y, from.z), waypoint(st, last, to.x, to.y, to.z)
    return trace(st, a, b, first, last, work, { [first.id] = first, [last.id] = last })
end

function Detail.Route(st, from, to, work, blocked)
    local extent = max(abs(from.x - to.x), abs(from.y - to.y))
    if extent > 80 then return end
    local first, last, missing = endpoints(st, from, to, work)
    if not first or not last then
        if missing then return nil, true end
        local line, loading = groundLine(st, from, to, work)
        for i = 2, line and #line or 0 do
            if blocked(line[i - 1], line[i]) then return end
        end
        return line, loading
    end
    local a, b = waypoint(st, first, from.x, from.y), waypoint(st, last, to.x, to.y)
    local known = { [first.id] = first, [last.id] = last }
    if trace(st, a, b, first, last, work, known) and not blocked(a, b) then return { a, b } end

    -- One cell per step. Only reciprocal links and their surface planes
    -- contribute edges. Local fallback stays near the requested endpoints.
    local edges, visited, parent = { first }, { [first.id] = true }, {}
    local cursor = 1
    while cursor <= #edges and #edges <= 8192 do
        work()
        local surface = edges[cursor]
        cursor = cursor + 1
        for direction = 1, 4 do
            local nextSurface, unavailable = neighbor(st, surface, direction, work, known)
            missing = missing or unavailable
            if nextSurface and not visited[nextSurface.id]
                and abs(nextSurface.row - first.row) <= extent / unit + 20
                and abs(nextSurface.column - first.column) <= extent / unit + 20 then
                local previousPoint = surface == first and a or waypoint(st, surface)
                local nextPoint = nextSurface == last and b or waypoint(st, nextSurface)
                if trace(st, previousPoint, nextPoint, surface, nextSurface, work, known)
                    and not blocked(previousPoint, nextPoint) then
                    parent[nextSurface.id] = surface
                    if nextSurface.id == last.id then
                        local raw = { b }
                        while surface.id ~= first.id do
                            work()
                            raw[#raw + 1], surface = waypoint(st, surface), parent[surface.id]
                        end
                        local path = { a }
                        for i = #raw, 1, -1 do path[#path + 1] = raw[i] end
                        return path
                    end
                    visited[nextSurface.id], edges[#edges + 1] = true, nextSurface
                end
            end
        end
    end
    return nil, missing
end
