import numpy as np, cv2
def load_lab(p):
    bgr=cv2.imread(p); 
    if bgr is None: raise SystemExit("cannot read "+p)
    return bgr, cv2.cvtColor(bgr.astype(np.float32)/255,cv2.COLOR_BGR2Lab).reshape(-1,3)
def lch(lab):
    L,a,b=lab.T; C=np.hypot(a,b); h=(np.degrees(np.arctan2(b,a))+360)%360; return L,C,h
def masks(lab):
    L,C,h=lch(lab)
    red=(C>=20)&((h<=60)|(h>=330))
    bg=(L>=90)&(C<8)&~red
    blue=~red&~bg
    navy=blue&(L<45); mid=blue&(L>=45)&(L<75); light=blue&(L>=75)
    return dict(background=bg,light_blue=light,mid_blue=mid,navy=navy,red_accent=red),blue
def de00(l1,l2):
    L1,a1,b1=l1;L2,a2,b2=l2
    C1=np.hypot(a1,b1);C2=np.hypot(a2,b2);Cb=(C1+C2)/2
    G=0.5*(1-np.sqrt(Cb**7/(Cb**7+25**7)));a1p=(1+G)*a1;a2p=(1+G)*a2
    C1p=np.hypot(a1p,b1);C2p=np.hypot(a2p,b2)
    h1=np.degrees(np.arctan2(b1,a1p))%360;h2=np.degrees(np.arctan2(b2,a2p))%360
    dL=L2-L1;dC=C2p-C1p;dh=h2-h1
    if C1p*C2p==0: dh=0
    elif dh>180: dh-=360
    elif dh<-180: dh+=360
    dH=2*np.sqrt(C1p*C2p)*np.sin(np.radians(dh/2))
    Lb=(L1+L2)/2;Cbp=(C1p+C2p)/2
    hb=h1+h2
    if C1p*C2p!=0:
        hb=(h1+h2)/2 if abs(h1-h2)<=180 else ((h1+h2+360)/2 if h1+h2<360 else (h1+h2-360)/2)
    T=1-.17*np.cos(np.radians(hb-30))+.24*np.cos(np.radians(2*hb))+.32*np.cos(np.radians(3*hb+6))-.2*np.cos(np.radians(4*hb-63))
    dth=30*np.exp(-((hb-275)/25)**2);Rc=2*np.sqrt(Cbp**7/(Cbp**7+25**7))
    SL=1+.015*(Lb-50)**2/np.sqrt(20+(Lb-50)**2);SC=1+.045*Cbp;SH=1+.015*Cbp*T;RT=-np.sin(np.radians(2*dth))*Rc
    return float(np.sqrt((dL/SL)**2+(dC/SC)**2+(dH/SH)**2+RT*(dC/SC)*(dH/SH)))
def stats(lab,k=6):
    m,blue=masks(lab); L,C,h=lch(lab); P=[5,25,50,75,95]
    s=dict(mean_lab=[round(float(x),2) for x in lab.mean(0)],
      fractions={n:round(float(v.mean()),4) for n,v in m.items()},
      blue_hue_pct={str(p):round(float(np.percentile(h[blue],p)),1) for p in P} if blue.any() else {},
      blue_chroma_pct={str(p):round(float(np.percentile(C[blue],p)),1) for p in P} if blue.any() else {})
    if k:
        samp=lab[np.random.default_rng(0).choice(len(lab),min(40000,len(lab)),replace=False)].astype(np.float32)
        _,lb,cen=cv2.kmeans(samp,k,None,(3,50,.1),5,cv2.KMEANS_PP_CENTERS)
        cnt=np.bincount(lb.ravel(),minlength=k)/len(lb); pal=[]
        for i in np.argsort(-cnt):
            rgb=cv2.cvtColor(cen[i].reshape(1,1,3),cv2.COLOR_Lab2RGB).ravel()
            pal.append(dict(hex='#%02X%02X%02X'%tuple(np.clip(rgb*255+.5,0,255).astype(int)),lab=[round(float(x),1) for x in cen[i]],share=round(float(cnt[i]),3)))
        s['palette_kmeans']=pal
    return s
