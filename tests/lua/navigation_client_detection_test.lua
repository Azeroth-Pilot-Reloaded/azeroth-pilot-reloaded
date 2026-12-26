local fixture = dofile("tests/lua/navigation_fixture.lua")
fixture.locale, fixture.faction, fixture.currentMap = "frFR", "Horde", 85

local function loadClient(expected, catalog)
    -- Simulate the game's XML choice independently of APR's client detection.
    fixture.profile = expected == "forever" and "forever" or "retail"
    local data = fixture:Load(catalog)
    local profile = data:GetProfile()
    assert((profile and profile.name or "unsupported") == expected, "Unexpected catalogue for " .. expected)
    return data
end

-- Extra build fields must not become tonumber's optional base argument when
-- the adapter loads. Exercise both numeric and string interface versions.
local cases = {
    { version = "12.1.5", interface = 120105, profile = "retail" },
    { version = "12.1.5", interface = "120105", profile = "retail" },
    { version = "1.60.1", interface = 16001, profile = "forever" },
    { version = "1.60.1", interface = "16001", profile = "forever" },
    { version = "1.15.9", interface = 11509, profile = "unsupported" },
    { version = "unknown", interface = "invalid", profile = "unsupported" },
    { version = "unknown", profile = "unsupported" },
}
for _, case in ipairs(cases) do
    GetBuildInfo = function()
        return case.version, "build", "date", case.interface, "extra", true
    end
    local data = loadClient(case.profile)
    assert(data.profile == case.profile, "Unexpected navigation profile for " .. case.version)
    assert(APR.NavigationEngine == LibStub("LibAPRNavigation-1.0").Engine)
end

GetBuildInfo = nil
assert(loadClient("unsupported").profile == "unsupported", "A missing build API must not select a client dataset")

-- Both clients belong to Mainline. A known game type identifies the client
-- even before the interface is known, while unknown modes use the build.
GetGameFamily = function() return "mainline" end
for _, case in ipairs({
    { native = "standard", profile = "retail" },
    { native = "Camelot", profile = "forever" },
    { native = "forever", profile = "forever" },
    { native = "Standard", interface = 16002, profile = "retail" },
    { native = "FOREVER", interface = 120107, profile = "forever" },
    { native = "mainline", interface = 16001, profile = "forever" },
    { native = "unknown", interface = "120200", profile = "retail" },
    { native = "", interface = 11509, profile = "unsupported" },
    { native = 18, interface = 120105, profile = "retail" },
    { interface = 16002, profile = "forever" },
    { native = "unknown", profile = "unsupported" },
}) do
    local reads = 0
    GetGameType = function() reads = reads + 1; return case.native end
    GetBuildInfo = case.interface and function() return "", "", "", case.interface, "extra" end or nil
    local data = loadClient(case.profile, {})
    assert(data.profile == case.profile, "Unexpected profile for " .. tostring(case.native))
    APR.interfaceVersion = case.interface
    local expected = case.profile == "unsupported" and "classic" or case.profile
    assert(APR:GetGameVersion() == expected, "The initialized addon must agree with the early navigation profile")
    assert(reads == 1, "The client type is stable for the whole UI session")
end

GetGameType = function() error("unavailable") end
GetBuildInfo = function() return "", "", "", 16002 end
assert(loadClient("forever", {}).profile == "forever", "An unavailable type must retain the interface fallback")
GetGameType = function() return "standard" end
issecretvalue = function(value) return value == "standard" end
assert(loadClient("forever", {}).profile == "forever" and not APR.nativeGameType, "An inaccessible type must not reach reports")

print("Navigation client detection tests passed")
