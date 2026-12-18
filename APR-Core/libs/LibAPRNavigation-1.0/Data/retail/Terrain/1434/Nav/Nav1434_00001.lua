local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1434])
D.packed.area[4]={"eNoLcvMFAAHSAOY="}
D.packed.clearance[4]={"eNpzdHQM0NcHAAVSAXI="}
D.packed.graph[4]={"eNpzdAQAAMUAgw=="}
D.packed.grid[4]={"eNoLcdQfBaNgFIxUYAkAzRu8oA=="}
D.packed.height[4]={"eNqLAgAAWwBb"}
D.packed.subclearance[4]={"eNpzdHQM0NcniBxhIEBfHwA0bQvj"}
D.packed.area[2]={"eNpzdHTUHwWjYBSMNKAd5OYLANgpvC0="}
D.packed.class[2]={"eNpz1B8Fo2AUjDSg7QwAWie7CQ=="}
D.packed.clearance[2]={"eNpz0XYM0NcHAAT2AV8="}
D.packed.graph[2]={"eNpzdHLRdnR0dHRycXRydHSDIlcARWsF3g=="}
D.packed.grid[2]={"eNpz1B8Fo2AUjDSgHeIIZVkCAPdrvN0="}
D.packed.height[2]={"eNpLBAAAYgBi"}
D.packed.subclearance[2]={"eNpz0XaEgwB9fYJsR0dHAEc6DKI="}
D.packed.area[3]={"eNpzdHTUHwWjYBSMVKAd5OZbDgB8Er4c"}
D.packed.class[3]={"eNpz1B8Fo2AUjFSg7VwOAPXdvPg="}
D.packed.clearance[3]={"eNpzdNIO0Nd3dNIP0Nd3dXQK0NcHACgMBDM="}
D.packed.floor[3]={"eNpzdHR2dNJ2ckp3dHN0dHTSB7FcHUEAAFt1BtA="}
D.packed.graph[3]={"eNpzdHJ00nZydHRycnR0dHSDIlcARUAF2g=="}
D.packed.grid[3]={"eNpz1IcAi5ByR/1RMApGwUgD2gDPZr1T"}
D.packed.height[3]={"eNqLDAcAAQsAsQ=="}
D.packed.subclearance[3]={"eNpzdNJ2BIMAff0AfX1i2K6OThAGQeQIAwDjZRge"}
D.packed.area[1]={"eNpzdHTUHwWjYBSMVKAd5OZbDgB8Er4c"}
D.packed.class[1]={"eNpz1B8Fo2AUjFRg4eLoXA4AcIu9ig=="}
D.packed.clearance[1]={"eNpz0dcO0Nd3dXQM0Nd30dcHs50C9PUBRQAFiA=="}
D.packed.floor[1]={"eNpzdHR20dd2ckp3dHd0dNHXh7IcHR0BWXcGsw=="}
D.packed.graph[1]={"eNpzdHbR13ZydHRy0dcHUR6Ojo6OblDk6obCAwD1Fwsf"}
D.packed.grid[1]={"eNpz1B8Fo2AUjFRgEVIOAPYmvRY="}
D.packed.height[1]={"eNqLKAcAASkA0A=="}
D.packed.subclearance[1]={"eNpz0dd2xAAB+voB+vq42K6ElEG4yAa6oHLxmw9huzo64TIQzXA4AADlqTHs"}
L:RegisterTerrainData("retail",1434,D,1,true)
L._TerrainPackStages[1434]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
