local fixture = dofile("tests/lua/navigation_fixture.lua")
fixture:Load()
local Lib = LibStub("LibAPRNavigation-1.0")

local exit = { space = "world", uiMapID = 30, instanceID = 900, x = 10, y = 20, z = -5 }
local delve = {
    id = "delve",
    kind = "delve",
    reviewStatus = "confirmed",
    instanceID = 900,
    interiorMapIDs = { 30 },
    exterior = { space = "world", uiMapID = 10, instanceID = 0, x = 400, y = 500 },
    interiorExit = exit,
}
local maps = {
    [10] = { mapType = 3, parentMapID = 20 },
    [20] = { mapType = 2, parentMapID = 0 },
    [30] = { mapType = 4, parentMapID = 10 },
}
local environment = { getMapInfo = function(id) return maps[id] end }
local inside = { uiMapID = 30, instanceID = 900, x = 8, y = 20, z = -5 }

Lib:RegisterData("delve-exit-spec", "entrances", { entrances = { delve } })
local data = Lib:New({ profile = "delve-exit-spec", environment = environment })
local target = data:GetDelveExit(inside)
assert(target and target.instanceID == 900 and target.uiMapID == 30 and target.x == 10 and target.z == -5)
target.x = 999
assert(data:GetDelveExit(inside).x == 10, "Exit lookup does not expose cached position data")
assert(not data:GetDelveExit({ uiMapID = 30, instanceID = 901 }), "UI alone cannot establish the correct world")
assert(not data:GetDelveExit(delve.exterior), "The exterior coordinate cannot supply an interior walking target")
assert(not data:GetDelveExit(nil))
local edges = data:BuildEdges({ walkSpeed = 7 })
assert(#edges == 0, "Walking to a confirmed exit does not make the exit an automatic transport")

local second = Lib.Copy(delve)
second.id = "second-entrance"
Lib:RegisterData("shared-delve-exit", "entrances", { entrances = { delve, second } })
data = Lib:New({ profile = "shared-delve-exit", environment = environment })
assert(data:GetDelveExit(inside).z == -5, "Two exterior entrances may describe the same interior exit")
second.interiorExit.z = -15
Lib:RegisterData("ambiguous-delve-exit", "entrances", { entrances = { delve, second } })
data = Lib:New({ profile = "ambiguous-delve-exit", environment = environment })
assert(not data:GetDelveExit(inside), "Competing floors do not yield an arbitrary direction")

for _, change in ipairs({
    function(value) value.kind = "raid" end,
    function(value) value.reviewStatus = "candidate" end,
    function(value) value.interiorExit.instanceID = 0 end,
    function(value) value.interiorExit.uiMapID = 10 end,
    function(value) value.interiorExit.z = nil end,
}) do
    local invalid = Lib.Copy(delve)
    change(invalid)
    assert(not pcall(Lib.RegisterData, Lib, "invalid-delve-exit", "entrances", { entrances = { invalid } }))
end
print("Delve exits use confirmed interior floor, preserve manual world transitions and reject ambiguous targets")
