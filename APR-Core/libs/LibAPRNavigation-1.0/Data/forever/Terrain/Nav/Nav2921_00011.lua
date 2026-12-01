local L=LibStub("LibAPRNavigation-1.0")
if L.guideTerrainVersion ~= 1 or not L:MatchesGeneratedTerrain("forever","1.60.1.71139") then return end
local S=L._ForeverBlocks
local D=assert(L._TerrainPackStages[2921])
D.packed.area[24]={S[2367]}
D.packed.class[24]={S[1739]}
D.packed.clearance[24]={S[1467],S[1486]}
D.packed.floor[24]={[0]=true,S[2331],S[2183],S[2283]}
D.packed.graph[24]={[0]=true,S[2378]}
D.packed.grid[24]={S[1740]}
D.packed.height[24]={S[1770]}
D.packed.subclearance[24]={S[2062]}
D.packed.support[24]={S[1689],S[1627],S[1332],S[1251],S[1412],S[1415],S[1420]}

D.counts={area=20,class=24,clearance=24,floor=24,graph=24,grid=24,height=24,subclearance=24,support=24}
L:RegisterTerrainData("forever",2921,D,1)
L._TerrainPackStages[2921]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
