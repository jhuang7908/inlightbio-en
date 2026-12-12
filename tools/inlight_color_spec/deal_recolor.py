"""Approved deal-image tone (Jing, 2026-10-15). Usage: python3 deal_recolor.py in.jpg out.png
Keeps the drawing; only softens color: lighter overall, navy -> soft mid-blue, slight desaturation,
cream paper -> warm white (~#FBFAF7), red accent kept slightly softened."""
import sys, numpy as np
from PIL import Image
def recolor(src, dst):
    im=np.asarray(Image.open(src).convert('RGB')).astype(float)/255
    r,g,b=im[...,0],im[...,1],im[...,2]; mn=im.min(-1)
    red=(r>g+0.15)&(r>b+0.15)
    out=(1-(1-im)*0.72)**0.9
    gray=out.mean(-1,keepdims=True); out=gray+(out-gray)*0.8
    light=(mn>0.85)[...,None]
    out=np.where(light,out+(np.array([0.985,0.98,0.97])-out)*0.6,out)
    g0=im.mean(-1,keepdims=True); soft=1-(1-(g0+(im-g0)*0.85))*0.9
    out=np.where(red[...,None],soft,out)
    Image.fromarray((np.clip(out,0,1)*255).astype('uint8')).save(dst)
if __name__=='__main__': recolor(sys.argv[1],sys.argv[2])
