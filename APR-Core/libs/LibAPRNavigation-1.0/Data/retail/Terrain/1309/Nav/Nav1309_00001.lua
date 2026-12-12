local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1309])
D.packed.area[4]={"eNoLcs0BAAHvAQQ="}
D.packed.clearance[4]={"eNpzdHQM0NcHAAVSAXI="}
D.packed.graph[4]={"eNpzdAQAAMUAgw=="}
D.packed.grid[4]={"eNoLcdQfBaNgFIxUYAkAzRu8oA=="}
D.packed.height[4]={"eNqLAgAAWwBb"}
D.packed.subclearance[4]={"eNpzdHQM0NcniBxhIEBfHwA0bQvj"}
D.packed.area[2]={"eNpzdHTUHwWjYBSMNKAd5JrjCM/9lkGuOQA8BL+T"}
D.packed.class[2]={"eNpz1B8Fo2AUjFSg7QwAOOW8gQ=="}
D.packed.clearance[2]={"eNpz0XYM0Nd3dQSRABKUAtQ="}
D.packed.floor[2]={"eNpzdHRy0XZ0ckp3dHcEAQAjLAQt"}
D.packed.graph[2]={"eNpzdHLRdnRydHRyAZFuUOQKAEV9Bd8="}
D.packed.grid[2]={"eNpz1B8Fo2AUjDSgHeIIZVkCAPdrvN0="}
D.packed.height[2]={"eNqLAAAAWQBZ"}
D.packed.subclearance[2]={"eNpz0XbECgL09XGxXYlThmwaABonGVo="}
D.packed.area[3]={"eNpzdHTUhwCLINccRzhvFIyCUTCCQJBrDgAFo7+W"}
D.packed.class[3]={"eNpz1IcAC2dH/VEwCkbBiAPOAG2GvRI="}
D.packed.clearance[3]={"eNpzdNIP0Nd3dXQM0NcHABK5AtY="}
D.packed.floor[3]={"eNpzdHRydNJ3ckp3dHUEAQAjRwQt"}
D.packed.graph[3]={"eNpzdHJ00nZ0dHRycnR0dHSDIlcARS4F2Q=="}
D.packed.grid[3]={"eNpz1IcAi5ByR/1RMApGwUgD2gDPZr1T"}
D.packed.height[3]={"eNpLDAUAARkAtw=="}
D.packed.subclearance[3]={"eNpzdNIP0IciR0dHrGw05IpbCg05wgAAv6QXow=="}
D.packed.area[1]={"eNpzdHTUHwWjYBSMVKAd5JpTDgB8Tb46"}
D.packed.class[1]={"eNpz1B8Fo2AUjFSg7VwOAPXdvPg="}
D.packed.clearance[1]={"eNpz0dcO0Nd3dXQM0Nd30dcHs50C9PUBRQAFiA=="}
D.packed.floor[1]={"eNpzdHR20dd2ckp3dHd0dNHXh7IcHR0BWXcGsw=="}
D.packed.graph[1]={"eNpzdHbR13ZydHRy0dcHUR6Ojo6OblDk6obCAwD1Fwsf"}
D.packed.grid[1]={"eNpz1B8Fo2AUjFRgEVIOAPYmvRY="}
D.packed.height[1]={"eNqLKAcAASkA0A=="}
D.packed.subclearance[1]={"eNpz0dd2xAAB+voB+vq42K6ElEG4yAa6oHJxqURmuzo6EaMMGQAA9r8yKw=="}
L:RegisterTerrainData("retail",1309,D,1,true)
L._TerrainPackStages[1309]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
