# Emblema (512x512) e capa (1440x456) do grupo: tornado mascote cartoon. Rodar: python arte.py
import math, random
from PIL import Image, ImageDraw, ImageFont
K=3; INK=(22,24,48)
def sky(w,h):
    a,b=(38,32,88),(255,150,70); g=Image.new('RGB',(1,h))
    for y in range(h): g.putpixel((0,y),tuple(int(a[i]+(b[i]-a[i])*(y/h)**1.4) for i in range(3)))
    return g.resize((w,h))
def mascot(d,cx,top,s):
    # funil: discos do chão para o topo, com contorno (1o passe) e cor (2o passe)
    n=9; rows=[]
    for i in range(n):
        t=i/(n-1); w=s*(0.95-0.73*t**0.85); y=top+s*0.93*t; x=cx+s*0.09*math.sin(t*5.2)*t
        rows.append((x,y,w/2,s*0.105*(1-0.45*t)))
    o=s*0.028
    for x,y,rx,ry in rows: d.ellipse([x-rx-o,y-ry-o,x+rx+o,y+ry+o],fill=INK)
    for i,(x,y,rx,ry) in reversed(list(enumerate(rows))):
        c=(214,226,240) if i%2==0 else (168,190,220)
        d.ellipse([x-rx,y-ry,x+rx,y+ry],fill=c)
        d.arc([x-rx*0.8,y-ry*0.6,x+rx*0.8,y+ry*0.6],20,150,fill=(255,255,255),width=int(s*0.016))
    # rosto
    fy=top+s*0.17
    for side in (-1,1):
        ex=cx+side*s*0.14
        d.ellipse([ex-s*0.1,fy-s*0.11,ex+s*0.1,fy+s*0.11],fill=(255,255,255),outline=INK,width=int(s*0.022))
        px=ex-side*s*0.02
        d.ellipse([px-s*0.05,fy-s*0.035,px+s*0.05,fy+s*0.075],fill=INK)
        d.ellipse([px-s*0.005,fy-s*0.02,px+s*0.03,fy+s*0.012],fill=(255,255,255))
        d.line([ex-side*s*0.1,fy-s*0.085,ex+side*s*0.11,fy-s*0.175],fill=INK,width=int(s*0.045))
    my=top+s*0.34
    d.chord([cx-s*0.17,my-s*0.11,cx+s*0.17,my+s*0.11],0,180,fill=INK)
    d.rectangle([cx-s*0.11,my,cx+s*0.11,my+s*0.032],fill=(255,255,255))
def debris(d,box,n,s,seed):
    r=random.Random(seed); x0,y0,x1,y1=box
    for _ in range(n):
        x,y,a,q=r.uniform(x0,x1),r.uniform(y0,y1),r.uniform(0,6.3),s*r.uniform(.6,1.3)
        p=[(x+q*math.cos(a+k*1.57),y+q*math.sin(a+k*1.57)) for k in range(4)]
        d.polygon(p,fill=r.choice([(255,196,60),(235,90,80),(90,200,190),(245,245,245)]),outline=INK,width=int(s*.22))
def city(d,w,h,base,seed,color):
    r=random.Random(seed); x=0
    while x<w:
        bw=r.randint(50,110)*K; bh=r.randint(40,base)*K
        d.rectangle([x,h-bh,x+bw,h],fill=color)
        for wx in range(x+12*K,x+bw-14*K,24*K):
            for wy in range(h-bh+14*K,h-10*K,28*K):
                if r.random()<.5: d.rectangle([wx,wy,wx+10*K,wy+14*K],fill=(255,214,110))
        x+=bw+6*K
def done(img,w,h,name): img.resize((w,h),Image.LANCZOS).save(name)
W=H=512*K; im=sky(W,H); d=ImageDraw.Draw(im)
debris(d,(30*K,60*K,95*K,440*K),5,20*K,3); debris(d,(420*K,60*K,485*K,440*K),5,20*K,8)
mascot(d,256*K,62*K,400*K); done(im,512,512,'emblema_512.png')
W,H=1440*K,456*K; im=sky(W,H); d=ImageDraw.Draw(im)
city(d,W,H,200,5,(48,40,92))
debris(d,(30*K,30*K,520*K,300*K),16,17*K,11)
mascot(d,300*K,58*K,366*K)
f=ImageFont.truetype('C:/Windows/Fonts/impact.ttf',118*K); g=ImageFont.truetype('C:/Windows/Fonts/impact.ttf',62*K)
d.text((940*K,165*K),'BIG TWISTER',font=f,anchor='mm',fill=(255,255,255),stroke_width=9*K,stroke_fill=INK)
d.text((940*K,285*K),'STUDIOS',font=g,anchor='mm',fill=(255,206,64),stroke_width=7*K,stroke_fill=INK)
done(im,1440,456,'capa_1440x456.png')
