local manifest = dofile("tests/lua/manifest_fixture.lua")
local root = "APR-Core/libs/LibAPRNavigation-1.0/"
local questFile = root .. "Data/forever/QuestPoints.lua"
local embeds = "APR-Core/libs/embeds.xml"
strmatch = string.match

-- Exercise the exported guard in its actual XML slot, replacing the build and all rows.
local file = assert(io.open(questFile))
local header = assert(file:read("*a"):match("^(.-%.foreverQuestPoints%s*=%s*{)"))
file:close()
local rows = [[
    [42] = {{7, 11, 32, 12, 16, 18}},
}
]]

local function loadCamelot(build, version, number, interface, compatible)
    LibStub = nil
    manifest(embeds, { skip = function(path) return path ~= embeds and not path:match("/LibStub%.lua$") end })
    function GetBuildInfo() return version, number, "", interface end
    local loaded = manifest(root .. "LibAPRNavigation.xml", {
        game = "Camelot",
        skip = function(path) return path ~= questFile and path:find("/Data/", 1, true) end,
        load = function(path)
            if path == questFile then
                local declaration = header:gsub("%d+%.%d+%.%d+%.%d+", function(original)
                    return type(build) == "table" and build[original] or build
                end) .. rows
                return assert(loadstring(declaration, "@" .. path))()
            end
            assert(loadfile(path))("APR")
        end,
    })
    local lib = LibStub("LibAPRNavigation-1.0")
    assert(loaded[questFile], "Camelot must load the quest declaration")
    assert(not lib:MatchesGeneratedTerrain("forever", version .. "." .. tostring(number)), "Base must reject legacy terrain packs")
    assert(type(lib.foreverQuestPoints) == (compatible and "table" or "nil"),
        "Unexpected quest data for " .. version .. "." .. tostring(number) .. " on interface " .. interface)
    local nav = lib:New({ profile = "forever", environment = {
        mapToWorld = function(_, x, y) return 7, x * 32, y * 32 end,
    } })
    assert(nav:GetWalkingProvider():UsesBase())
    nav.serviceLocations = {
        { npcID = 5, mapID = 11, x = 50, y = 50, z = 17, floor = 2 },
        { npcID = 5, mapID = 11, x = 50, y = 50, z = 30, floor = 3 },
        { npcID = 5, mapID = 12, x = 50, y = 50, z = 40 },
        { npcID = 5, mapID = 11, x = 50, y = 50, z = 50, requirements = {} },
        { npcID = 6, mapID = 11, x = 50, y = 50, z = 22 },
    }
    return nav
end

-- Different verified builds can share an export. Substitute synthetic versions
-- without locking a test to any maintained build number or objective.
local aliases, index = {}, 0
for original in header:gmatch("%d+%.%d+%.%d+%.%d+") do
    index = index + 1
    aliases[original] = "1.60.2." .. (90000 + index)
end
for _, alias in pairs(aliases) do
    loadCamelot(aliases, "1.60.2", alias:match("(%d+)$"), 16002, true)
end
loadCamelot(aliases, "1.60.2", "90000", 16002, false)

local build = "1.60.2.12345"
for _, compatible in ipairs({ true, false }) do
    local nav = loadCamelot(build, "1.60.2", compatible and "12345" or "12346", 16002, compatible)
    local goal = { instanceID = 7, uiMapID = 11, x = 12, y = 16, floor = 2 }
    local pickup = { PickUp = { 42 } }
    local function height(step, targets) return nav:GetForeverObjectiveHeight(step, goal, targets) end
    assert(height(pickup) == (compatible and 18 or nil))
    assert(height({ Done = { 42 } }, { 5 }) == 17, "An NPC can supply the height without a quest point")
    assert(height(pickup, { 5 }) == (compatible and 17.5 or 17))
    if compatible then assert(height(pickup, { 6 }) == nil, "Conflicting quest and NPC heights") end
    assert(height({}, { 5, 6 }) == nil, "Conflicting NPC heights")
    goal.z = 0
    assert(height(pickup, { 5 }) == nil and goal.z == 0)
    goal.z, goal.x = nil, 11.9
    assert(height({}, { 5 }) == nil, "NPC is more than four yards away")
    goal.x, goal.floor = 12, 1
    assert(height({}, { 5 }) == nil, "Wrong floor")
    goal.floor, goal.instanceID = 2, 8
    assert(height({}, { 5 }) == nil, "Wrong world")
    goal.instanceID, nav.useTerrainNavigation = 7, false
    assert(height(pickup, { 5 }) == nil)
    nav.useTerrainNavigation, nav.profile = true, "retail"
    assert(height(pickup, { 5 }) == nil)
end

loadCamelot("1.60.1.12345", "1.60.1", 12345, 16001, true)
loadCamelot(build, "1.60.1", "12345", 16001, false)
loadCamelot(build, "1.60.2", "12344", 16002, false)
loadCamelot(build, "1.60.2", "12345", 120200, false)
loadCamelot(build, "1.60.2", nil, 16002, false)
