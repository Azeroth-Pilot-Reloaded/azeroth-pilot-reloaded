local fixture = dofile("tests/lua/terrain_runtime_fixture.lua")
local lib = fixture.load()
local retail = setmetatable({profile="retail",env={}}, lib.Instance)
local forever = setmetatable({profile="forever",env={}}, lib.Instance)
function GetBuildInfo() return "12.0.0","12345","",120000 end
assert(not lib:MatchesGeneratedTerrain("retail", "12.0.0.54321"))
assert(not lib:MatchesGeneratedTerrain("forever", "12.0.0.12345"))
lib:RegisterTerrainData("retail", 7, fixture.map(), 1)
assert(retail:GetWalkingProvider() == nil)
assert(lib:MatchesGeneratedTerrain("retail", "12.0.0.12345"))
local partial = fixture.map()
partial.nx = 2
lib:RegisterTerrainData("retail", 7, partial, 1, true)
local provider = assert(retail:GetWalkingProvider())
assert(provider:HasMap(7))
local covered = {instanceID=7,x=10,y=10}
local hole = {instanceID=7,x=600,y=10}
assert(provider:HasWalkingCoverage(covered))
assert(not provider:HasWalkingCoverage(hole))
assert(not provider:RequiresWalkingProof(covered,hole))
assert(forever:GetWalkingProvider() == nil)
