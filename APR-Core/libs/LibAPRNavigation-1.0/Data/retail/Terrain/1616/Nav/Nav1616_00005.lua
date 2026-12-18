local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1616])
D.packed.graph[2]={"eNpzdAQAAMUAgw=="}
D.packed.grid[2]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[2]={}
D.packed.graph[55]={"eNpzdAQAAMUAgw=="}
D.packed.grid[55]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[55]={}
D.packed.graph[37]={"eNpzdAQAAMUAgw=="}
D.packed.grid[37]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[37]={}
D.packed.graph[19]={"eNpzdAQAAMUAgw=="}
D.packed.grid[19]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[19]={}
D.packed.graph[1]={"eNpzdAQAAMUAgw=="}
D.packed.grid[1]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[1]={}
L:RegisterTerrainData("retail",1616,D,1,true)
L._TerrainPackStages[1616]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
