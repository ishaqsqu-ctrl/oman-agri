# photo -> sheet number, and sheet number -> (lat_s, lat_n, lon_w, lon_e)
PHOTO = {'m05':1,'m06':3,'m07':4,'m08':5,'m09':6,'m10':7,'m11':9,'m12':10,'m13':11,'m14':12,'m16':13}
for k in range(14,32): PHOTO[f'm{k+3:02d}']=k
for k in range(32,43): PHOTO[f'm{k+3:02d}']=k
for k in range(43,58): PHOTO[f'm{k+4:02d}']=k
BANDS = [(26,[(1,5),(2,6)]),(25,[(3,5),(4,6)]),(24,[(5,5),(6,6)]),
 (23,[(s,4+i) for i,s in enumerate(range(7,13))]),(22,[(s,4+i) for i,s in enumerate(range(13,20))]),
 (21,[(s,4+i) for i,s in enumerate(range(20,27))]),(20,[(s,4+i) for i,s in enumerate(range(27,33))]),
 (19,[(s,i) for i,s in enumerate(range(33,41))]),(18,[(s,i) for i,s in enumerate(range(41,49))]),
 (17,[(s,i) for i,s in enumerate(range(49,56))]),(16,[(56,1),(57,2)])]
EXTENT={}
for lat_s, lst in BANDS:
    for s,r in lst:
        lw=51.75+0.75*r; EXTENT[s]=(lat_s,lat_s+1,lw,lw+0.75)
