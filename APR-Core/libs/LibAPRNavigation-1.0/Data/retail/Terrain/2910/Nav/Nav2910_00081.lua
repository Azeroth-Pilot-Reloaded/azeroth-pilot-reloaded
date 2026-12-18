local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[2910])
D.packed.graph[53]={"eNpzdAQAAMUAgw=="}
D.packed.grid[53]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[53]={}
D.packed.graph[1]={"eNpzdAQAAMUAgw=="}
D.packed.grid[1]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[1]={}
L:RegisterTerrainData("retail",2910,D,1,true)
L._TerrainPackStages[2910]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
