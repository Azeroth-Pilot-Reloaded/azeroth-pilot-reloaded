local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1031])
L:RegisterTerrainData("retail",1031,D,1,true)
L._TerrainPackStages[1031]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
