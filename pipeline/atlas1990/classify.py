import cv2, numpy as np, sys, glob
sys.path.insert(0, str(__import__('pathlib').Path(__file__).parent))
from sheets import EXTENT
RES=0.0025; LAT_N=26.5; LON_W=51.75; H=int((26.5-16)/RES); W=int((60-51.75)/RES)
# classes: 0 none(outside/white/grey), 1 sea, 2 N (yellow), 3 S2 (light green), 4 S1 (dark green), 255 ink/unknown
def classify_sheet(im):
    lab=cv2.cvtColor(cv2.medianBlur(im,3),cv2.COLOR_BGR2LAB).astype(np.float32)
    L=lab[...,0]; a=lab[...,1]-128; b=lab[...,2]-128
    chroma=np.hypot(a,b)
    col=chroma>14
    if col.sum()>500:
        warm=col&(b>12)
        if warm.sum()>500:
            a=a-(np.median(a[warm])-(-9)); b=b-(np.median(b[warm])-29)
    chroma=np.hypot(a,b); hue=np.degrees(np.arctan2(b,a))
    out=np.zeros(im.shape[:2],np.uint8)
    sea=(b<-2)&(chroma>4)&(L>120)
    out[sea]=1
    land=(chroma>13)&(b>8)
    yel=land&(hue<114)&(L>150)
    s2=land&(hue>=114)&(L>=150)
    s1=land&((hue>=125)&(L<185) | (L<150)&(hue>=108))
    out[yel]=2; out[s2]=3; out[s1]=4
    ink=(L<110)&~s1
    out[ink]=255
    return out
def run():
    C=np.zeros((H,W),np.uint8)
    for f in sorted(glob.glob('geo/warped/s*.png')):
        s=int(f[-6:-4]); ls,ln,lw,le=EXTENT[s]; im=cv2.imread(f)
        c=classify_sheet(im)
        r0=int(round((LAT_N-ln)/RES)); c0=int(round((lw-LON_W)/RES))
        if r0<0: c=c[-r0:]; r0=0
        # trim a 2-px seam border where frame lines sit
        c[:6]=255; c[-6:]=255; c[:,:6]=255; c[:,-6:]=255
        C[r0:r0+c.shape[0],c0:c0+c.shape[1]]=c
    return C
PAL={0:(235,235,235),1:(230,200,160),2:(120,215,235),3:(130,210,150),4:(40,120,40),255:(0,0,0)}
def show(C,path,scale=3):
    img=np.zeros(C.shape+(3,),np.uint8)
    for k,v in PAL.items(): img[C==k]=v
    cv2.imwrite(path,cv2.resize(img,(C.shape[1]//scale,C.shape[0]//scale),interpolation=cv2.INTER_NEAREST))
if __name__=='__main__':
    C=run(); np.save('geo/classes_raw.npy',C); show(C,'geo/classes_raw.png')
    for k in PAL: print(k,(C==k).sum())
