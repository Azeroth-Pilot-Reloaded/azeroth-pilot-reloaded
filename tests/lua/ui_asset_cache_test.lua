local calls, reports = {}, 0
APR = { PrintError = function() reports = reports + 1 end }
function LibStub() return { GetLocale = function() return {} end } end
dofile("APR-Core/utils/UIUtils.lua")

-- Older clients have no validation API. Keep using the caller's asset.
C_UIFileAsset = nil
local known, available = APR:IsUIFileAssetKnown("pending")
assert(known and not available and APR:ResolveUIFileAsset("pending", "backup") == "pending")
C_UIFileAsset = {}
assert(APR:ResolveUIFileAsset("pending", "backup") == "pending" and reports == 0)
function C_UIFileAsset.IsKnownFile(asset)
    calls[asset] = (calls[asset] or 0) + 1
    if asset == "pending" and calls[asset] == 1 then error("temporarily unavailable") end
    if asset == "failed" and calls[asset] == 1 then error(true) end -- A boolean error is still a failure.
    if asset == "unknown" and calls[asset] == 1 then return nil end
    if asset == "invalid" and calls[asset] == 1 then return 1 end
    return asset ~= "missing"
end

for _, asset in ipairs({ "pending", "failed", "unknown", "invalid" }) do
    assert(APR:ResolveUIFileAsset(asset, "backup") == "backup")
    assert(APR:ResolveUIFileAsset(asset, "backup") == asset, "A transient result must be retried")
    assert(APR:ResolveUIFileAsset(asset) == asset and calls[asset] == 2)
end
local previousReports = reports
for _ = 1, 100 do
    assert(APR:ResolveUIFileAsset("missing", "backup") == "backup")
end
assert(calls.missing == 1 and calls.backup == 1, "Both confirmed answers stay cached")
assert(reports == previousReports + 1, "A missing asset is reported once")
