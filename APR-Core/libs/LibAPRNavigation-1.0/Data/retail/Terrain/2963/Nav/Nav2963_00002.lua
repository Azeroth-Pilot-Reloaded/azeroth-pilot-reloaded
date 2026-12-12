local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[2963])
D.packed.area[1]={"eNpzdHTUHwWjYBSMVKCdml+qbwQAO1q+ag=="}
D.packed.clearance[1]={"eNpzdXQM0Nd3dfQAk55g0gtM+oHJQDAZAiZDwWQ4mIwI0NcHAMtxDxw="}
D.packed.floor[1]={"eNo9zkEKg0AQRNEjSQghuKzqJgdwpVmKzEwkhCAiktMHmqZ2b/X5wMSxI+vQQD5DLzhnaZGK1KRVeqeMnxT4lbbQCnJPOQ/pVOUnXdS75h940+k9ZexDFWCXojHl5qECt0fKAPwBW/9IaQ=="}
D.packed.graph[1]={"eNpzdAQAAMUAgw=="}
D.packed.grid[1]={"eNoLTdaHAIvE0FHmKHOUOcocZdKYGQRlWYYAAIraTJ4="}
D.packed.height[1]={"eNqL0B8Fo2AUjFSgDQDYbLxV"}
D.packed.subclearance[1]={"eNpzdSQBBOjrB+jruzp6kKTe0dHR1dETmUsM29XRi3QtfrjUQLiYbFfHQNJtCSFdSyime/ADV8dwIg1HipcIrB7HAwCd9X3C"}
L:RegisterTerrainData("retail",2963,D,1,true)
L._TerrainPackStages[2963]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
