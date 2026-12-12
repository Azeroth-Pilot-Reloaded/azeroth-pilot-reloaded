local terrain=LibStub("LibAPRNavigation-1.0")
if not terrain:MatchesGeneratedTerrain("retail","12.1.7.71368") then return end
local L=LibStub("LibAPRNavigation-1.0")
local D=assert(L._TerrainPackStages[1300])
D.packed.graph[4]={"eNpzdAQAAMUAgw=="}
D.packed.grid[4]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[4]={}
D.packed.area[2]={"eNpzdHTUHwWjYBQMOxBUZuAIz90WKDwYsAwqMyhHCGujKDKH8OBkOQAIackj"}
D.packed.class[2]={"eNpz1B8Fo2AUjBSg7VLuiCZk6ewIgi4A7ka/FA=="}
D.packed.clearance[2]={"eNpzMXIK0Nd3dXQO0Nd3MXEEs13ApCtIxAwi4g4mPUAiFo5g0glMOoPFPUFsbRAbAOdoErc="}
D.packed.floor[2]={"eNo1i8EJwDAMxAbqLxjT750voaTNHN1/g5I4/QkJAV0F5AuiqnCSJkW6LuNfbbtHvo4LTZ4Hh3zVwK2DSQBCBlJnNH7wsxxQ"}
D.packed.graph[2]={"eNpzdHExcnRydHR2MXN0hFAgniuITIOiKBeQlCsUubqCeJ5Q5OUCUokk54SQ80aR8wAA8HocMg=="}
D.packed.grid[2]={"eNpz1B8Fo2AUDDsQ4ghlWATDWJYhCFYFpqA5AMoGv9E="}
D.packed.height[2]={"eNqLiIxIDC8PAwAKCgKP"}
D.packed.subclearance[2]={"eNpzMXJyxAEC9PXhCFnQ1dHZkQiArNHFBEWcGLarowvcBGSXoLkKme3q6IpsKZrLsQIXM+wOwwNcHd2JMRlViwfJIWaBLkWQ7WLhhCug0EIMSYszMbag+sUTM/zxB7iLtjNBJ6GxAencon4="}
D.packed.graph[3]={"eNpzdAQAAMUAgw=="}
D.packed.grid[3]={"eNpz1B8Fo2AUjFSgDQB8Vbw+"}
D.packed.height[3]={}
D.packed.area[1]={"eNpzdHTUHwWjYBQMV2AeVGZQ4QjP5maoXBiwDCozQIhqQxVBBIPKDMoB6ATIVw=="}
D.packed.class[1]={"eNpz1B8Fo2AUjDRg4eIIZWk7Ozo7VjgDAGo4vo8="}
D.packed.clearance[1]={"eNodybENACAMA8GBKFwgFFIiCDX7T4P8zcs6n55POr1RuWNSfODBDu9am5YleVPI9RYiywelXRSA"}
D.packed.floor[1]={"eNotyiEOwDAMQ9EDFQRmhna8qmD3GNn9cRV17En/k8t5SS/VGq3Fzxmtooy/loGW6zHifHTg1JssJ6aMMbUB4zUWpw=="}
D.packed.graph[1]={"eNpzdHYx1nd0dHRyMdd3cnR0cnN0dHR0hSJXN0cnJB4A9soLJw=="}
D.packed.grid[1]={"eNpz1B8Fo2AUDFdgHlLhCGWahQSHwNgWIeUwpiWCaRFSDgDZc8GZ"}
D.packed.height[1]={"eNqLMIiMiAorjwAAC5YCuQ=="}
D.packed.subclearance[1]={"eNqVUUEKwDAIe5AHD6VsHmVx5/3/NYMVhtTWdSEHoYkNBkXU4WJO2AQo9N/C0ZLbUXdNEZegiv90OHvjY6Eoy4lNfIaV2fSYvc5gap/6bieE4mXyYJBpkk750vQc3jZrnylvJAJrXfh4N1afqtk="}
L:RegisterTerrainData("retail",1300,D,1,true)
L._TerrainPackStages[1300]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
