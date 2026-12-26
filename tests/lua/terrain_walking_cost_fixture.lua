local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local root = "APR-Core/libs/LibAPRNavigation-1.0/"

-- Each client gets a fresh library and its own reader, just as at game startup.
function F.walking(retail)
    LibStub, strmatch = nil, string.match
    dofile("APR-Core/libs/HereBeDragons/LibStub/LibStub.lua")
    dofile(root .. "Core.lua")
    dofile("tests/lua/manifest_fixture.lua")(root .. "Terrain/Runtime.xml")
    local lib = LibStub("LibAPRNavigation-1.0")
    if retail then
        dofile(root .. "Terrain/RetailBaseData.lua")
    else
        dofile(root .. "Terrain/ForeverBaseData.lua")
        dofile(root .. "Terrain/ForeverBaseDetail.lua")
    end
    dofile(root .. "Terrain/WalkingBase.lua")
    if not retail then dofile(root .. "Terrain/ForeverProvider.lua") end
    local engine = retail and lib._TerrainNamespace.RetailBase or lib.ForeverNavigation
    dofile(root .. "Terrain.lua")
    if retail then
        function GetBuildInfo() return "99.0.0", "1", nil, 990000 end
        assert(lib:MatchesGeneratedTerrain("retail", "99.0.0.1"))
    end
    local owner = setmetatable({ profile = retail and "retail" or "forever", env = {} }, lib.Instance)
    local world, revision, unit = retail and 900 or 0, 0, F.cellSize / 8
    local function point(x, y, z)
        return { instanceID = world, x = (x + .5) * unit, y = (y + .5) * unit, z = z or 0 }
    end
    local function register(classAt, gridAt, configure)
        local data, classes, cells, heights = F.map(), {}, {}, {}
        data.cells, data.ready, data.factionCosts, data.format = 64, true, true, retail and 3 or "base"
        for x = 0, 63 do
            for y = 0, 63 do
                local bits = gridAt and gridAt(x, y) or 16
                cells[#cells + 1] = F.number(bits, 1)
                classes[#classes + 1] = F.number(classAt and classAt(x, y) or 0, 1)
                if bits >= 16 then heights[#heights + 1] = "X" end
            end
        end
        data.class[1], data.grid[1], data.height[1] = table.concat(classes), table.concat(cells), table.concat(heights)
        if configure then configure(data) end
        if retail then
            revision = revision + 1
            lib:RegisterTerrainData("retail", world, data, revision)
        else
            APRForeverNavigationData = { [world] = data }
        end
    end
    register()
    return assert(owner:GetWalkingProvider()), register, point, unit, engine
end

return F
