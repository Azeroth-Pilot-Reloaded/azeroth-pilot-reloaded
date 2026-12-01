local L=LibStub("LibAPRNavigation-1.0")
if L.guideTerrainVersion ~= 1 or not L:MatchesGeneratedTerrain("forever","1.60.1.71139") then return end
local S=L._ForeverBlocks
L._TerrainPackStages=L._TerrainPackStages or {}
L._TerrainPackStages[449]={["area"]={},["areaNames"]={[34469]="",[34470]="Vieille ville",[34471]="Vieille ville",[34472]="Vieille ville",[34473]="Vieille ville",[34474]="Vieille ville",[34475]="Vieille ville",[34476]="Vieille ville"},["areaParents"]={[34469]=0,[34470]=0,[34471]=0,[34472]=0,[34473]=0,[34474]=0,[34475]=0,[34476]=0},["cells"]=128,["class"]={},["counts"]={["area"]=4,["class"]=4,["clearance"]=4,["floor"]=4,["graph"]=4,["grid"]=4,["height"]=4,["subclearance"]=4,["support"]=0},["cx0"]=-1,["cy0"]=-1,["floor"]={},["format"]=3,["graph"]={},["grid"]={},["height"]={},["hubs"]={},["nx"]=2,["ny"]=2,["packed"]={["area"]={},["class"]={},["clearance"]={},["floor"]={},["graph"]={},["grid"]={},["height"]={},["subclearance"]={},["support"]={}},["profiles"]={"Alliance","Horde"},["swim"]=3,["zone"]={},["zstep"]=2}
local D=assert(L._TerrainPackStages[449])
D.packed.area[1]={"eNrtTjEOAjEMexI9iYE1Y56RvajADZfyetyzh7KwIzVDrdi1YzO7rFmz5t+neDwPMzs8XgNF336uV5iweTwmm9IatrfHPljAt9Yl8uAkJkQ6mrRO/xS+0TFpHhVNzg7ALszRi/XUTqQ+tuShHEnADiwnVVWKwTuJpmvJL8Xjjo1vetTtA4B2Gcw="}
D.packed.class[1]={"eNpz1B8Fo2AUDHVg4FruWA7EUK4Fgmni6giEKNxKGMcAJFcBlHSFiwAlq1wdy+ECFa5VIA0IA4CyrmARMM8YAPrh0FU="}
D.packed.clearance[1]={"eNodzt1KwzAAhuEL6kHSrE3o4ebqDxNXZfMGRERQ8Je1vfqtz8nDy9eEZjumIYTtuGJmudive17zZtnnzLJYJ/tON/qBew589DXTrVWyH3jks71hy0zn28mZFx31K9/4bm/YWj60u2WyfOqZkbX9i9/84S//+O9k0SeOlkrPjKzpDd2ks54ZWds7nXTFYPGXzVp3esMrS6V73vJu2UPUO95bEotlrzs96Eo/6aAPPA4hnAEpa392"}
D.packed.floor[1]={[0]=true,"eNrFizFKxEAUhv83L8mEZeMUkkoU7HbRFaxVXCy0s1MrT2BhIRrBYvsseAPxALmDB7DIDTyBaClkN8n4nIyIB1j2G/7//f+bmT0A56JIdEdMD06C90ykRPeu+XLjUii69XMfy4AEpZypLvn8Dw74Nykm91zmQmAAMwZp2BkCW0OjRiMVsrCMFlajikgaHCphmpvG6p9d3RJRq3togrb60hXpnmLbUAzAiIkbJzE53cL4Yvy1I5Ycd8244ST57x8WQzpMhzihaVbo1TWE48tJgSjaeL7+zNP+QX8UD3Y/XtML+46znbfDSbIdryfAKKbBcTlF9DTHZhbaLRQKwOljXh6VCnly9cIrybglCAxBIQAzETPRNztKP8E="}
D.packed.graph[1]={[0]=true,"eNrthkEOwjAMBB177biQSPTW/gMJIUgrXsD/f4MpVKI3DhyZXe3s7S4bLq3NG46n87W1Nk3TLElSoghHhbakzyeMxCIhZgigkdiMjLWR2NVR+gruaJ+oVCZNMNYstoMpWbGck3NXOy47+iE+ePFnvfd+9NFfDMuWyAL9eaMVBjUADq+owHLrQcMG07DiARjdC7k="}
D.packed.grid[1]={"eNrti8ENgDAMA0eiDx58PQKpM0DoEK46PapEqRgBqfeKLza2xWLxd5IRMuKJh8c4d4L4RDtnMfVvpTBN9hJoF/SqShMFLwowD9v61Cph1A0PSNQJ"}
D.packed.height[1]={"eNoLj6iKDI8oD48wCo8wDY+ojIoEERHlAGoWCJo="}
D.packed.subclearance[1]={"eNqVVtlKxEAQ/KB9yJ0hjz12e6C4q+z6AyIiKHji7n69MBLIbFLDVJOHIulKXzWH7mvJs01R/D+6byj/QOl5imMpJjZ9k8IjMDlHv0XY5GIaFHhGpsc+osQsQHFzZ4BHSlUDH4hNrkGZEGvVUlFCx255ypoqJFA2vGDuaFlWPZVYmItjNBYoTU0pOdSy5Zu8Y6dv8iDAEEubdho0a4dpupn4YcSR0qedF+bSOFr83SH//2OTH9PO80e7kqWYPPGUZ57ygj4JMO3aNGWOtetyNB/L8hVFgbLsHF2LO6CckXJM3tjzRd0RfcWJlcgfU6qTkicYrf33kxIyzpcP8EOITT4l20ZZfkVxM8zkm+2YyQ/yxE127OXK5DfHLabseY2t8rMayz8KNjDK8uRT+gmUKocSR2lzKNFchgNqEd7Ge/qwGGDH0KrRoaRGHygVSgALZkjcoxaxDnW66qXDYsVT8GYCTAeH0kZtNC/IMMUnpLjcZH/GC2aV6TlJzOgN1l/y5V+x1x4tSnQ+Imz+mj2Rzd8kRr+ItahRCEyhL4rm1/T0iwGpF5e/4aOsKEqIcs/KUsGiQOslRNmC7Q5i8zu2lj/saCc1"}
D.packed.area[2]={"eNpzdHTUHwWjYBQMd6DtmZjj6OgIJMsdMTK9GVyyEiFpAlLrmVgMpAwgkhVAqhxI60NpI4gwMmkAAAcc1h0="}
D.packed.class[2]={"eNpz1B8Fo2AUDHeg7Vrp6OoI5ZjDWWaujq6VMI6Jq76+fhUAQKHBLg=="}
D.packed.clearance[2]={"eNody8EKQEAURuEHsri7yXbMHUlihMJOFsJSIk+vOZuv09+9amwQ8TaqJqMd7WhPK13QOV1ihTU22GKHPQ44xt9U6QlnXHDFDfd4mVj6wJNF0bNceOODL35B5AeH1zVG"}
D.packed.floor[2]={[0]=true,"eNqdibEKglAYhb//3gxLQwpsiWgPpKlNo8kpWnuVxqhVfLAeoB6iJYoisLIrGg1tfuc/nHP4B8AU0MBGKtZ/ZUYdlFJirI1EiqGrYqIOlgdv3AuaF9w8nPyucOmeKbmiRZ6dHg8wzjOwbBu84soolsly/dL7uvjWxZeAcCiRUQChtGDlZ9GxfxodJlnoODuI4zRZkjYW+xSSbXusmAMg0hSRDz57Hjk="}
D.packed.graph[2]={[0]=true,"eNrtycsNgzAQBND9jL1DbA7c4EgbEYqUCtJ/N7ElBOFGAXlrzWjk98cvntv2OkmjaoaUgzRzVxMV095X2t5xULjBoD0NgHsPINodGb875BaLIiqezJJkNQ+DSxqQouQaMox8DKXITXrjj7OyqeRZMxdymVrr1Bcpf7tUVyAho9urYgRGtl7ZF/AFp58IuQ=="}
D.packed.grid[2]={"eNpz1B8Fo2AUDHegHVLpGOII5ZgnwlhmIY5BIRUwngkARwTAiw=="}
D.packed.height[2]={"eNqLqIiMCI+ojAQADY0DAw=="}
D.packed.subclearance[2]={"eNqVVLsKAkEM/KAtrjtsRxMRER+ooHZiIWopovj1FocizpncDClSZHaS7OxajR/Mq6qJf7lTfWvgC1b3iZKEY6CrCJS3iusqplIcI11lqM8y1hubECVhOaYZhQ0z0xtb6JQlAFpLlDtWmeGZsgYhlnNs4gKG9SwemXPHNmisNXfs4pYYjj0IsZzjAEL81TiOuspJHd8KAMR/HY1/1j12USlWLL4RhhVvipX3ckUCdvINhMyW9+zGeWOP7GSe5fnJO27sBaZGtGs="}
D.packed.area[3]={"eNrtlLEOwjAMRD+IgbRRgY4e+xndgaWDY76eKznFslSJrVNuaPrOl0heTkSuVbqsbxWRZX3hC9rsRxt+nxJiJgzwPAwUDIrbE/DDB90dgaNjBqY45Uv2z03VPZwZsNAe3G43Hs2bQcqtbiE50W3mxRca6uF55UzjtjninXe6urpO18yi2ssBDZZ2ZFEAjdi6jv2h5PwFKs8mjg=="}
D.packed.class[3]={"eNrtjzsOwCAMQw/EED5CFaMHnymhp69QgQzdO/EmP0tREsiL8gY7aNhFh34ac61jQpdl5hULo7cwdjeDWySoUC86Dca0lGGmtpOwQjkljP0JhH8A9YOKx4uQw+HwO40ikh++IN0R"}
D.packed.clearance[3]={"eNol0LtOwzAAhtEHypBbkzRjqhYKCIhKqapulMLCAAyQOE8PPlmOPv2yB7tbhT5NN133b7eamDG3r3WhN7pizcZ+rVu95Y0l0Xc61fex10E/6om5Zccn7u0L1pZn3eqDTvSRp7hcBf2iJ33WmX7Vub7oWr/F3las2djfY99WbLiMPsy/8RG7n/tTl/pLL/S3dmtXsLT/8NfS6JEhLvsl2+hh4MjAiRlzNmyZMI0eB44MrOiNp4EjAyfmnH9GnweOLFhGLwNLJ8s+Tf8AGkKWdA=="}
D.packed.floor[3]={[0]=true,"eNozYmBgsABiTiAuYgQBViAuRmGxN/xmrwDxy0GiNVCihbH8LwNJgJGBHMAIAcxMTFAWkEEbwMzI8P/PP6A/eTm4OZi+AHm/gAHz+z8z92egO34Bfcv97T8DAxPHf8ZvTFz/vjEw//vP+J+FkYOBgZ+fn4GBA8gAMkE8BggBRHAOiIRJ8oNYZANRW10ORlMdHg5ZQUsGTfd3XQxufgwMfmx9HW48PBxMLOWrQuPu/+9yrH9f/1/7/evS//fs/+ade+PGzcv4iOk/Q/lfBwaGg0xMEMOYwSQTGyMbGyM7MHBhoQsAnE82+A=="}
D.packed.graph[3]={[0]=true,"eNrlxlEKwkAMBNBMMtlm212wn72HIIJt8QLe/ziylGI/BH/862NmkudLjvBhdr3dH/M8L8uyrisggJpAVSDfoAVqZmqqpBoI7tkHZKuDTrr8ZEqYK5N1nYXlzH4YUl9KLlKj5L7KH8QY4xRTHJStbduVU2EwKiub4MVJJronbl8i3+QxB08="}
D.packed.grid[3]={"eNrtj0EOAiEMRQ/kQqMxZpb/CEDbCeygwxnKeHpjDKAXcDVv1f9omg/OH8wxFQJHzqBA6Jq8EUzCW7dpd7TCuec7V9IKHeIqrHssPd68sNp8JbTf3PCdLwFkMOV5cE+uoKnFjdMoF0nWqi2mldRy14sEMn3WTEncqJA5bmy6Z1hfPAkXrfDiLHnC15+FY4F5mv3H+BjTwcHBH1leDPj58A=="}
D.packed.height[3]={"eNoFwcENgDAMwMCRQEgwSu3k1ynSZHrusLFzO0GY2yGWQeD1ZmCntbzTRnzSwcIPD25x8GARFmH9o6AdHQ=="}
D.packed.subclearance[3]={"eNqVV8tSwzAM/KAe2qTv42biUsoAnVI8mdwohQsH4ABp8vU8DrhkG2+1k4PGliytpLEcZDWiWPf739+fDMAhjqAZ5KyJagYhIBucDOD4I5PkWKdbDq4dctJRtln6I+svGDo4YiFMkI1xJoLJBMbSIJvSupAdLqwmyOZEX6TCYUnKQe4wubQH1hMpogAcriJEOpLc1331Hw7XOIWY67w2cf/lcmvOWN6YeyxPzvQSSolNJL0ns+dwJyiQ7LCFAiV5pDSZ/sQe2D3xFTLyubyOKMneXv2enUsh1aiUpSDLWNSkJswdHigShUXTipk+9rKjLellAMDo5dHuJaHDpZc9rUsv9ubHkygiYzmmo9RtuTQHhqV9VuJZ3vxtXquxIMtYUWDaZEbnK9ykOBOB/kuklB1mKV/yau6/xt8VvOvwRusqwvVI3V08kt55S8ya9cyaZGxS67Bw+IAAd/Kn4MLYTK1PBYcDBJhLbe6x7cxKH9s5CCI2X5lL6Ym+evTC17wYb374hrcQhx/IYUEmiblh/FS89EiGn/Ou8OV7kkLb3Ld3tbuiEmOI5aI2/4oWYzpHxVZMANi4lMRFyuXB3JZlTa4Vysb8j1wmEODAJtbfBIeEGyYuY1eJk7lMu4M4mZt5lyoKHNjQnLF9pdTYZGi9lByG1sH3BRw2qyc="}
D.packed.area[4]={"eNpzdHSs9EzMqXB0dNSHAGMgF8grh1BAshwkNwpGwSgYOQBRFlgAsz+iLIBQyKQxANic0UQ="}
D.packed.class[4]={"eNpzrHStcHR11IcAQ1fHcldH13IYfxSMglEwcoCxq74+ANsrwWg="}
D.packed.clearance[4]={"eNpzdXQM0Nd3dXQCko6O7mC2L5jtCSKdIbKBYDIITAaDyRAwGQ5W4wJmR4LJKDCZCCaTwGQqmEwDk+kB+voAbOgc/w=="}
D.packed.floor[4]={[0]=true,"eNoTYmBgUGSAAkYoqIAxGIgAzExMTEClTExABogFxIQAA6sQAy9IrxADw3sGZgaGz//+cjMAGX8Z+Bk+AsU5ODjg5vODCX5+CAeMiQKiora2OpqyujKygrqKnAwMbm7nzvX0+bn18Zw719fFBQAVcxCj"}
D.packed.graph[4]={[0]=true,"eNrtiksOwjAMRG1nkkxaZxGpSO0Neg1OwP1vQwJlw0diwZJnv9nMnC/yETNRNUNMmaRIUFMTla5ZeBrr40bAYOEGTAPQVaCreP3hGAX5EqthChDUqMlSzoVgiWVK8xyzx1ycdRZz+TE88BEb286tsa1s5L72b0crf96CgzSiggsqQQeBxXHyEu/tFXfMBdg="}
D.packed.grid[4]={"eNpzrAwLTXQMcdSHAMMQx/IQxyA4fxSMglEwcoAxADWlwSs="}
D.packed.height[4]={"eNqLjKgIj6gAAAfhAlE="}
D.packed.subclearance[4]={"eNqVkUsKgDAMRI/UM4w1iAvBH4juFNT730CwYGxLSProIi2ZZjolRPTOhRXVL19NqP5bW93YOhlCx+eSsZQWGkHFtTe64qGEQWnLTBLGcskk9IsQZiikVxEWJdscX1uncGJrGrsGYTNOAUt26ZflKYf29lxySj8oSy7NTC65SxN7ANO68AQ="}

D.counts={area=4,class=4,clearance=4,floor=4,graph=4,grid=4,height=4,subclearance=4}
L:RegisterTerrainData("forever",449,D,1)
L._TerrainPackStages[449]=nil
if not next(L._TerrainPackStages) then L._TerrainPackStages=nil end
