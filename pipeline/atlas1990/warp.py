import json, sys, cv2, numpy as np
sys.path.insert(0, str(__import__('pathlib').Path(__file__).parent))
from sheets import PHOTO, EXTENT
from georef import refine_edge
RES = 0.0025  # degrees per output pixel (~280 m)

def edge_fn(g, p0, p1):
    f = refine_edge(g, p0, p1)
    s = np.linspace(0, 1, 401); pts = np.array([f(x) for x in s])
    return lambda u: np.stack([np.interp(u, s, pts[:,0]), np.interp(u, s, pts[:,1])], -1)

def warp(m, corners):
    im = cv2.imread(f'atlas/maps/{m}.jpg'); g = cv2.GaussianBlur(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY), (3,3), 0)
    TL,TR,BL,BR = corners
    top, bot, left, right = edge_fn(g,TL,TR), edge_fn(g,BL,BR), edge_fn(g,TL,BL), edge_fn(g,TR,BR)
    lat_s, lat_n, lon_w, lon_e = EXTENT[PHOTO[m]]
    H = int(round((lat_n-lat_s)/RES)); W = int(round((lon_e-lon_w)/RES))
    # output row 0 = north, col 0 = west; pixel centres
    lat = lat_n - (np.arange(H)+0.5)*RES; lon = lon_w + (np.arange(W)+0.5)*RES
    U, V = np.meshgrid((lat-lat_s)/(lat_n-lat_s), (lon-lon_w)/(lon_e-lon_w), indexing='ij')
    u, v = U.ravel(), V.ravel()
    c00,c10,c01,c11 = top(np.array([0.]))[0], top(np.array([1.]))[0], bot(np.array([0.]))[0], bot(np.array([1.]))[0]
    P = ((1-v)[:,None]*top(u) + v[:,None]*bot(u) + (1-u)[:,None]*left(v) + u[:,None]*right(v)
         - ((1-u)*(1-v))[:,None]*c00 - (u*(1-v))[:,None]*c10 - ((1-u)*v)[:,None]*c01 - (u*v)[:,None]*c11)
    mx = P[:,0].reshape(H,W).astype(np.float32); my = P[:,1].reshape(H,W).astype(np.float32)
    return cv2.remap(im, mx, my, cv2.INTER_AREA if False else cv2.INTER_LINEAR, borderValue=(255,255,255))

if __name__ == '__main__':
    corners = json.load(open(__import__('pathlib').Path(__file__).parent/'corners.json'))
    import os; os.makedirs('geo/warped', exist_ok=True)
    for m in sorted(corners):
        out = warp(m, corners[m]); cv2.imwrite(f'geo/warped/s{PHOTO[m]:02d}.png', out)
    print('done')
