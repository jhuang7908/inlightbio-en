import sys,numpy as np,cv2,os
from colorlib import *
src,ref,out=sys.argv[1:4]
for p in [out]: assert not os.path.exists(p),'refuse overwrite '+p
bgr,lab=load_lab(src);_,rl=load_lab(ref);sh=bgr.shape
L,C,h=lch(lab);rL,rC,rh=lch(rl)
red=masks(lab)[0]['red_accent'];nr=~red
# L quantile matching (non-red)
q=np.linspace(0,100,1001);sq=np.percentile(L[nr],q);tq=np.percentile(rL,q)
Ln=L.copy();Ln[nr]=np.interp(L[nr],sq,tq)
# per-L-bin chroma/hue from reference
bins=np.arange(0,102,2);ci=np.digitize(rL,bins)
medC=np.array([np.median(rC[ci==i]) if (ci==i).sum()>20 else np.nan for i in range(len(bins)+1)])
x=np.arange(len(medC));ok=~np.isnan(medC);medC=np.interp(x,x[ok],medC[ok])
ra,rb=rl[:,1],rl[:,2];hb=np.array([np.degrees(np.arctan2(np.median(rb[ci==i]),np.median(ra[ci==i]))) if (ci==i).sum()>20 else np.nan for i in range(len(bins)+1)])
hb=np.interp(x,x[~np.isnan(hb)],hb[~np.isnan(hb)])
k=np.digitize(Ln,bins);Cn=medC[k]+0.3*C;hn=np.radians(hb[k])
o=lab.copy();o[nr,0]=Ln[nr];o[nr,1]=(Cn*np.cos(hn))[nr];o[nr,2]=(Cn*np.sin(hn))[nr]
rgb=cv2.cvtColor(o.reshape(sh).astype(np.float32),cv2.COLOR_Lab2BGR)
cv2.imwrite(out,np.clip(rgb*255+.5,0,255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,95])
