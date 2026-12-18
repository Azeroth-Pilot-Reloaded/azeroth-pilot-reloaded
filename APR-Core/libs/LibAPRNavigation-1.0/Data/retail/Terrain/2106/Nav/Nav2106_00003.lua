local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[2106])
D.packed.graph[1]={"eNpdkj2OQjEMhA9E8ZptKCexnT9YdqHiAkgUCKh4x0eJV4sdaaTIiTx2/Bm/OC4AGGs/JBz1GBFHjeKIEmlE+kabosd5XG7uenyNy6WMaDmPvEXflvHGCAikCsQoaFtV2zJ2qE9VfQpGYypmwOVFF1XUi6peGA2VVJUE0bn46uSihhJUJTD2yFWVq/xbqIuvzi7aIV1V6SpILs/XExftIawSZnyD7yq+C4pz8fXSNIn8UuVXd6Gbim6MA6ipqAma8/S95Gku6aRKp+4SiyoWwd65pOlHtKpoZfwAjz89BIeJrd0CMlvQf/TxzNNOBMc9Gu59s/wfrEuYaFrubLj76p2tdYkT2w93X69PwubRRNNyF8Pd1+s0rQtPk7DcxXFPhrvvpdO0njLNxXJPhrvvpbO1Lmn6n92CbLZgrp5N3hsVREIY"}
D.packed.grid[1]={"eNpz1IeC0GQowzzRcZQ9yh5lj7JH2cOPHQRlWoQAAI3qazw="}
D.packed.height[1]={"eNqL0B8Fo2AUjBgAAChDuWk="}
L:RegisterTerrainData("retail",2106,D,1,true)
L._TerrainPackStages[2106]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
