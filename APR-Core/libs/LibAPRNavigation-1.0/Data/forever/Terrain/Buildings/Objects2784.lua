local L=LibStub("LibAPRNavigation-1.0")
local S=L._ForeverBlocks
if not L.buildingCollision or not L:MatchesGeneratedTerrain("forever","1.60.1.71139") then return end
local W=L.buildingCollision.worlds[2784]
local P,B=W.p,W.b
W.objects={p=P,b={}}
P[6758]={1937.489624023438,-2171.99658203125,94.46509552001953,-1,0,0,0,-1,0,0,0,1,1}
P[6759]={1937.48095703125,-2171.8994140625,94.46537017822266,-1.343588564850506e-07,-0.9999998814777484,0,0.9999998814777484,-1.343588564850506e-07,0,0,0,1,1}
P[6760]={1937.5,-2171.9306640625,93.85517883300781,1,0,0,0,1,0,0,0,1,1}
P[6761]={1937.5,-2171.9306640625,94.46628570556641,1,0,0,0,1,0,0,0,1,1}
B[138990]=B[138990] or {}
W.objects.b[138990]={"eJzbz8HMkCbFwAAACDABSw=="}
for _,v in ipairs(W.objects.b[138990]) do B[138990][#B[138990]+1]=v end
B[138991]=B[138991] or {}
W.objects.b[138991]={"eNrbz8HMkCbFwLAfSKdD6QwonSnFwAAAXtgFLw=="}
for _,v in ipairs(W.objects.b[138991]) do B[138991][#B[138991]+1]=v end
