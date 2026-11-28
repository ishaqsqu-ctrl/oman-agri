import cv2, numpy as np, json, sys
sys.path.insert(0, str(__import__('pathlib').Path(__file__).parent))
from sheets import EXTENT
from classify import RES, LAT_N, LON_W, H, W, show
C=np.load('geo/classes_raw.npy')
outline=json.load(open(str(__import__('pathlib').Path(__file__).parents[2]/'app/assets/map/oman_outline.json')))
mask=np.zeros((H,W),np.uint8)
for ring in outline:
    pts=np.array([[(lon-LON_W)/RES,(LAT_N-lat)/RES] for lon,lat in ring],np.int32)
    cv2.fillPoly(mask,[pts],1)
# atlas coverage: sheets present
cov=np.zeros((H,W),bool)
import os
for s,(ls,ln,lw,le) in EXTENT.items():
    if not os.path.exists(f'geo/warped/s{s:02d}.png'): continue
    r0=max(0,int(round((LAT_N-ln)/RES))); r1=int(round((LAT_N-ls)/RES)); c0=int(round((lw-LON_W)/RES)); c1=int(round((le-LON_W)/RES))
    cov[r0:r1,c0:c1]=True
land=np.isin(C,[2,3,4])
# fill: inside Oman mask, every pixel takes the nearest land-coloured class (ink, seams, coast slivers)
dist,lbl=cv2.distanceTransformWithLabels((~land).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
ys,xs=np.nonzero(land); vals=C[ys,xs]
lut=np.zeros(lbl.max()+1,np.uint8); lut[lbl[ys,xs]]=vals
F=lut[lbl]
F[dist>40]=0          # >10 km from any mapped land: no value
out=np.where((mask==1)&cov, F, 0).astype(np.uint8)
out[(mask==1)&~cov]=9    # Oman land without a photographed sheet
# light majority filter to remove speckle (3x3 mode on classes 2-4)
def mode3(a):
    cnt=[cv2.blur((a==k).astype(np.float32),(5,5)) for k in (2,3,4)]
    m=np.argmax(np.stack(cnt),0)+2
    return np.where(np.isin(a,[2,3,4]),m,a).astype(np.uint8)
out=mode3(out)
np.save('geo/classes_fine.npy',out)
# 0.01 deg majority
f=4; h2,w2=H//f,W//f
blk=out[:h2*f,:w2*f].reshape(h2,f,w2,f).transpose(0,2,1,3).reshape(h2,w2,f*f)
res=np.zeros((h2,w2),np.uint8)
best=np.zeros((h2,w2))
for k in (2,3,4,9):
    c=(blk==k).sum(-1)
    upd=c>best; res[upd]=k; best[upd]=c[upd]
res[best<=f*f*0.25]=0
np.save('geo/classes_001.npy',res)
for k in (2,3,4,9): print(k,(res==k).sum())
tot=sum((res==k).sum() for k in (2,3,4)); print('S1%',100*(res==4).sum()/tot,'S2%',100*(res==3).sum()/tot)
show(out,'geo/classes_fine.png')
