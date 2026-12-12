local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1750])
D.packed.graph[1]={"eNpdksFqw0AMRD8oBx9KP2B2pfV6bW8caKE9l0IPpTmU5vuLrRA0ggEhyw/DG+OCbQAguO1D02bDtmxbtk1sk2MTOVUbb8fD04+Np2MM1YbdBrsN+00UE76aZRFFgkyWJAUA+j2q++uPm6Lh48/SvhWZuExcIm7G+6tlqgohTonLxC14ebaMV4USNxInxK3YPi1lVhTiGnFKXMciFvlVjMTNxBXizhivltwVlbiVuJG4Dbnfcys4B/O+o+a4GjpK1MoUzHsuBde+lRbMey4H176VOZj3nATXvpUlmPecBte+lTWY91wJrn0rPZj3HP9L1bUSv1Ddm//GVwYH"}
D.packed.grid[1]={"eNrLLtaHAIvC7FHmKHOUOcocZdKYmQFlWWYBAPA2Z5Q="}
D.packed.height[1]={"eNqL0B8Fo2AUjFSgDQDYbLxV"}
L:RegisterTerrainData("retail",1750,D,1,true)
L._TerrainPackStages[1750]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
