-- SPDX-License-Identifier: GPL-3.0-or-later
local Lib = LibStub("LibAPRNavigation-1.0")
local runtime = Lib._TerrainNamespace
local grid, check = runtime.PathGrid, runtime.BuildingClear
-- Forever has fine collision windows baked directly from client geometry.
-- Inside one window, Sight checks the native floor links and swept triangles.
-- Coarser, quantized WMO triangles can otherwise reject a certified stair tread.
function runtime.BuildingClear(world, x, y, z, tx, ty, tz, load)
    if math.max(math.abs(x-tx), math.abs(y-ty)) <= 12 then
        local st = grid.State(world)
        if st then
            local a = grid.surfacePage(st,x,y,load)
            if a and a.step <= 1 and grid.sameWindow(a,grid.surfacePage(st,tx,ty,load)) then
                return true
            end
        end
    end
    return check(world,x,y,z,tx,ty,tz,load)
end

local function objectsClear(w,a,b,load)
    local scene=Lib.buildingCollision
    local world=scene and scene.worlds[w]
    if not world or not world.objects then return true end
    return check(w,a.x,a.y,a.z,b.x,b.y,b.z,load,world.objects)
end
local previousSight=runtime.Sight
function runtime.Sight(w,x,y,z,tx,ty,tz,ctx,...)
    local clear=previousSight(w,x,y,z,tx,ty,tz,ctx,...)
    if clear then
        return objectsClear(w,{x=x,y=y,z=z},{x=tx,y=ty,z=tz},ctx~=nil)
    end
    return clear
end
local previousSurfaceRoute=runtime.SurfaceRoute
function runtime.SurfaceRoute(request,...)
    local handled,path,reason,detail=previousSurfaceRoute(request,...)
    if path then
        for i=2,#path do
            if not objectsClear(request.map,path[i-1],path[i],true) then return false end
        end
    end
    return handled,path,reason,detail
end

-- Placement transforms use columnar IEEE-754 doubles in blocks of 128 rows.
-- Materialize only placements visited by the collision walker. All offsets are
-- relative to the block, so separate Lua files can populate the same world.
local blockSize = 128
local lastBlock, lastBytes

local function readDouble(bytes, at, stride)
    local high = bytes:byte(at + 7 * stride)
    local low = bytes:byte(at + 6 * stride)
    local exponent = (high % 128) * 16 + math.floor(low / 16)
    local mantissa = low % 16
    for plane = 5, 0, -1 do
        mantissa = mantissa * 256 + bytes:byte(at + plane * stride)
    end
    local fraction = mantissa / 4503599627370496
    local value = exponent == 0 and fraction * 2^-1022 or (1 + fraction) * 2^(exponent - 1023)
    return high >= 128 and -value or value
end

local function placement(positions, index)
    if type(index) ~= "number" then return end
    local block = getmetatable(positions).blocks[math.floor((index - 1) / blockSize)]
    if not block or index >= block.first + block.count then return end
    if block ~= lastBlock then
        local bytes = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(block.encoded), Enum.CompressionMethod.Zlib)
        assert(bytes and #bytes == block.byteCount, "invalid Forever placement block")
        lastBlock, lastBytes = block, bytes
    end
    local at = index - block.first + 1
    local row = {}
    for field = 1, 13 do
        local column = block.columns[field]
        if column == false then
            row[field] = readDouble(lastBytes, at, block.count)
            at = at + 8 * block.count
        elseif type(column) == "string" then
            local source = tonumber(column)
            row[field] = source < 0 and -row[-source] or row[source]
        else
            row[field] = column
        end
    end
    rawset(positions, index, row)
    return row
end

function Lib.ForeverBuildingRows(positions, first, count, encoded, ...)
    runtime.foreverNativeFloors = true
    local storage = getmetatable(positions)
    if not storage then
        storage = { __index = placement, blocks = {} }
        setmetatable(positions, storage)
    end
    assert((first - 1) % blockSize == 0 and count > 0 and count <= blockSize)
    local columns, byteCount = {...}, 0
    for field = 1, 13 do
        if columns[field] == false then byteCount = byteCount + 8 * count end
    end
    storage.blocks[(first - 1) / blockSize] = {
        first = first, count = count, encoded = encoded, columns = columns, byteCount = byteCount,
    }
end
