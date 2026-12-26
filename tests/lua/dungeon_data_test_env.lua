-- Offline suites also exercise Classic and switch clients within one runtime.
local loadManifest = dofile("tests/lua/manifest_fixture.lua")
dofile("APR-Core/data/Dungeons/DungeonsClassic.lua")
for _, game in ipairs({ "Camelot", "Standard" }) do
    loadManifest("APR-Core/data/Dungeons_" .. game .. ".xml", { game = game })
end
