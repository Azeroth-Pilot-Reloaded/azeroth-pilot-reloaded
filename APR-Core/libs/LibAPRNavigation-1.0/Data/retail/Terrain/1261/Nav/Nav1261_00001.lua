local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1261])
D.packed.class[4]={"eNpzBgAARABE"}
D.packed.clearance[4]={"eNpzdHQK0NcHAAVWAXM="}
D.packed.graph[4]={"eNpzdHIEA2cw7QpFri6OTo6OblDkCgC03gmR"}
D.packed.grid[4]={"eNoLCnHUHwWjYBSMVGABABYvvPE="}
D.packed.height[4]={"eNqLjAAAAQwAsg=="}
D.packed.subclearance[4]={"eNpzdHRydHQM0NeHIDQ2VgAAQK0Mdw=="}
D.packed.class[2]={"eNpz1B8Fo2AUjDjgDABaL7sN"}
D.packed.clearance[2]={"eNpzdXQM0NcHAAVqAXY="}
D.packed.floor[2]={"eNpzdHRy0XZ0ckp3dHJ0dnR0drFwcnNy0XZycQIAWoYGqQ=="}
D.packed.graph[2]={"eNpzdHLRdnRydHT2cHR0dHSDIlcXkJgrFLkCALNNCYU="}
D.packed.grid[2]={"eNpz1B8Fo2AUjBSgHRbsCGVahsBYFgA2LL3Q"}
D.packed.height[2]={"eNqLjIgEAAIXAQs="}
D.packed.subclearance[2]={"eNpzdUSAAH19rGw0AABMvgzO"}
D.packed.class[3]={"eNpz1IcAS2cACv8CBw=="}
D.packed.clearance[3]={"eNpzdLIM0Nd3dNIO0NcHABKyAsc="}
D.packed.graph[3]={"eNpzdHZ00nZ0dHR2dNIHUa6OTo6OblDk6uToiMRzBfFcocjVDUUOAJz5EoE="}
D.packed.grid[3]={"eNpz1IcA86DyEEf9UTAKRsFIA9oAFCW9pA=="}
D.packed.height[3]={"eNqLjCgHAAI1ASk="}
D.packed.subclearance[3]={"eNpzdLJ0hIEAfX1HbABZHMR20g7Q18eqGCIOkUJmAwARzBjk"}
D.packed.area[1]={"eNpzdHTUHwWjYBSMNGAZGOzoCM/9IB4AOzi/ZQ=="}
D.packed.class[1]={"eNpz1B8Fo2AUjFRg4QwAOP+8jg=="}
D.packed.clearance[1]={"eNpzsdQP0Nd30dcGkyA2ACZoA/c="}
D.packed.graph[1]={"eNpzdHbR13Z0dHRy0dcHUR6Ojo6OrlDk6obCAwD0ggsX"}
D.packed.grid[1]={"eNpz1B8Fo2AUjDRgHhxS7ghjh1QAAPMevn0="}
D.packed.height[1]={"eNqLjAiPDC8HAAdgAjA="}
D.packed.subclearance[1]={"eNpzsdQP0IciR0dHOBsPctHXhquHa8HPdsFhFLKNaFoAqCojng=="}
L:RegisterTerrainData("retail",1261,D,1,true)
L._TerrainPackStages[1261]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
