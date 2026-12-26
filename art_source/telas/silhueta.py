"""Contorno de um agente em pedaços de fita. Usa a fita gerada em `gerado/fita.png`."""
import cv2, math, random, numpy as np
from PIL import Image, ImageOps
random.seed(4)
f=Image.open('gerado/fita.png').convert('L'); f=f.crop(f.point(lambda v:255 if v>60 else 0).getbbox())
W,H=632,1400
a=Image.open('fig/agente_1_idle.png').split()[3]; k=min(540/a.width,1150/a.height); a=a.resize((int(a.width*k),int(a.height*k)))
c=Image.new('L',(W,H),0); c.paste(a,((W-a.width)//2,150))
m=cv2.GaussianBlur(np.array(c),(0,0),9); m=((m>120)*255).astype('uint8')
e=max(cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0],key=cv2.contourArea)
V=[tuple(p[0]) for p in cv2.approxPolyDP(e,10,True)]; V.append(V[0]); print('fitas',len(V)-1)
out=Image.new('RGBA',(W,H),(0,0,0,0)); TH=24
for (x0,y0),(x1,y1) in zip(V,V[1:]):
    ln=int(math.hypot(x1-x0,y1-y0)+22); cut=min(f.width,int(ln/TH*f.height)); o=random.randint(0,f.width-cut)
    t=f.crop((o,0,o+cut,f.height)); t=ImageOps.flip(t) if random.random()<.5 else t
    t=t.resize((ln,TH),Image.LANCZOS); al=np.array(t.point(lambda v:255 if v>90 else int(v*2.6)))
    for s in (0,1):  # ponta rasgada
        for y in range(TH):
            n=random.randint(0,4); al[y,(slice(0,n) if s==0 else slice(ln-n,ln))]=0
    g=t.point(lambda v:int(v*random.uniform(.84,.86))); t=Image.merge('RGBA',(g,g,g,Image.fromarray(al)))
    t=t.rotate(-math.degrees(math.atan2(y1-y0,x1-x0))+random.uniform(-1.5,1.5),expand=True,resample=Image.BICUBIC)
    sh=Image.new('RGBA',t.size,(0,0,0,0)); sh.putalpha(t.split()[3].point(lambda v:int(v*.5)))
    px,py=(x0+x1)//2-t.width//2,(y0+y1)//2-t.height//2
    out.alpha_composite(sh,(max(px+2,0),max(py+5,0))); out.alpha_composite(t,(max(px,0),max(py,0)))
out.save('fig/silhueta.png')
