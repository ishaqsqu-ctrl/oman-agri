"""Georeference atlas sheet photos. corners: TL=(lat_s,lon_w) TR=(lat_n,lon_w) BL=(lat_s,lon_e) BR=(lat_n,lon_e).
Photo axes: x grows with latitude (north to the right), y grows with longitude (east down)."""
import json, sys, cv2, numpy as np
sys.path.insert(0, str(__import__('pathlib').Path(__file__).parent))
from sheets import PHOTO, EXTENT

def refine_edge(gray, p0, p1, n=40, search=45):
    p0=np.array(p0,float); p1=np.array(p1,float); d=p1-p0; L=np.linalg.norm(d); t=d/L; nrm=np.array([-t[1],t[0]])
    pts=[]
    for s in np.linspace(0.03,0.97,n):
        c=p0+d*s; best=None; bv=1e9
        for k in range(-search,search+1):
            q=c+nrm*k; x,y=int(round(q[0])),int(round(q[1]))
            if 0<=x<gray.shape[1] and 0<=y<gray.shape[0]:
                v=gray[y,x]
                if v<bv: bv=v; best=(s,k)
        if best and bv<140: pts.append(best)
    if len(pts)<8: return lambda s: p0+d*s
    S=np.array([p[0] for p in pts]); K=np.array([p[1] for p in pts],float)
    # robust quadratic fit of the normal offset along the edge
    best=None
    rng=np.random.default_rng(0)
    for _ in range(200):
        idx=rng.choice(len(S),3,replace=False)
        try: c=np.polyfit(S[idx],K[idx],2)
        except Exception: continue
        inl=np.abs(np.polyval(c,S)-K)<4
        if best is None or inl.sum()>best[1].sum(): best=(c,inl)
    c=np.polyfit(S[best[1]],K[best[1]],2) if best[1].sum()>=5 else np.zeros(3)
    return lambda s,c=c: p0+d*s+nrm*np.polyval(c,s)

def build(m, corners):
    im=cv2.imread(f'atlas/maps/{m}.jpg'); g=cv2.GaussianBlur(cv2.cvtColor(im,cv2.COLOR_BGR2GRAY),(3,3),0)
    TL,TR,BL,BR=corners
    top=refine_edge(g,TL,TR); bot=refine_edge(g,BL,BR); left=refine_edge(g,TL,BL); right=refine_edge(g,TR,BR)
    c00,c10,c01,c11=top(0),top(1),bot(0),bot(1)
    def to_px(u,v):  # u: 0..1 along latitude (left->right), v: 0..1 along longitude (top->bottom)
        return ((1-v)*top(u)+v*bot(u)+(1-u)*left(v)+u*right(v)
                -((1-u)*(1-v)*c00+u*(1-v)*c10+(1-u)*v*c01+u*v*c11))
    return im,to_px

def geo_to_px(to_px, ext, lat, lon):
    lat_s,lat_n,lon_w,lon_e=ext
    return to_px((lat-lat_s)/(lat_n-lat_s),(lon-lon_w)/(lon_e-lon_w))
