local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1435])
D.packed.area[4]={"eNoLcs0DAAHxAQY="}
D.packed.clearance[4]={"eNpzdHQM0NcHAAVSAXI="}
D.packed.graph[4]={"eNpzdAQAAMUAgw=="}
D.packed.grid[4]={"eNoLcdQfBaNgFIxUYAkAzRu8oA=="}
D.packed.height[4]={"eNqLAgAAWwBb"}
D.packed.subclearance[4]={"eNpzdISCAH19PMgRSRkAO6IMDQ=="}
D.packed.area[2]={"eNpzdHTUHwWjYBSMNKAd5JrnCM/9lkGueQA8JL+X"}
D.packed.class[2]={"eNpz1B8Fo2AUjFSg7QwAOOW8gQ=="}
D.packed.clearance[2]={"eNpz0XYM0Nd3dQSRABKUAtQ="}
D.packed.floor[2]={"eNpzdHRy0XZ0ckp3dHcEAQAjLAQt"}
D.packed.graph[2]={"eNpzdHLRdnRydHRyAZFuUOQKAEV9Bd8="}
D.packed.grid[2]={"eNpz1B8Fo2AUjDSgHeIIZVkCAPdrvN0="}
D.packed.height[2]={"eNqLAAAAWQBZ"}
D.packed.subclearance[2]={"eNpz0XbECgL09XGxXYlThmwaABonGVo="}
D.packed.area[3]={"eNpzdHTUhwCLINe8cgAazAPB"}
D.packed.class[3]={"eNpz1IcAC+dyAA16An0="}
D.packed.clearance[3]={"eNpzdNIP0NcHAAUPAWE="}
D.packed.graph[3]={"eNpzdHJ00nZ0dHRycnR0dHSDIlcARS4F2Q=="}
D.packed.grid[3]={"eNpz1IcAi5ByR/1RMApGwUgD2gDPZr1T"}
D.packed.height[3]={"eNpLDAcAARsAuQ=="}
D.packed.subclearance[3]={"eNpzdNIP0Nd3hIEAfX1cCK4GADokDBE="}
D.packed.area[1]={"eNpzdHTUHwWjYBSMVGAR5JpXAQB8k75K"}
D.packed.class[1]={"eNpz1B8Fo2AUjFRg6VwOAPYHvQY="}
D.packed.clearance[1]={"eNpz0dcO0Nd3dXQM0Nd30dcP0NcHACcsBBI="}
D.packed.floor[1]={"eNpzdHRy0dd2ckp3dHcEAQAiagQb"}
D.packed.graph[1]={"eNpzdHbR13ZydHRy0dd3dHR08nB0dHR0gyJXNxQeAPT3Cx4="}
D.packed.grid[1]={"eNpz1B8Fo2AUjFRgEVIOAPYmvRY="}
D.packed.height[1]={"eNqLSAQAARMAug=="}
D.packed.subclearance[1]={"eNpz0dd2xAAB+voB+vq42K6ElEG4yAa64JZFUwkHADQsJXI="}
L:RegisterTerrainData("retail",1435,D,1,true)
L._TerrainPackStages[1435]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
