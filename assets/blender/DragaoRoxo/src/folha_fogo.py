"""Folha referência x nosso: pose, silhueta (corpo preto, fogo laranja) e medidas que não dependem do formato do corpo."""
import sys,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
R='C:/Users/Win11-User/AppData/Local/Temp/claude/s/089600685956/scratchpad/refvid/i12.gif'; g=Image.open(R); D=f'../fogo/{sys.argv[1]}'
def ref(f):
    g.seek(f); im=g.convert('RGB').crop((120,110,400,350)); a=np.asarray(im).astype(int); fundo=a[0,0]; m=(abs(a-fundo).sum(2)>26); m[205:]&=a[205:].max(2)>60
    l,n=nd.label(m); m=l==1+np.argmax(nd.sum(m,l,range(1,n+1))); return im,nd.binary_fill_holes(m)
def nosso(f):
    im=Image.open(f'{D}/{f}.png').convert('RGBA').resize((280,240),Image.LANCZOS); b=Image.new('RGBA',im.size,(215,206,202,255)); b.alpha_composite(im); return b.convert('RGB'),np.asarray(im)[...,3]>128
def fogo_ref(im,f):
    a=np.asarray(im).astype(int); m=(a[...,0]>215)&(a[...,1]>75)&(a[...,2]<90)&(a[...,1]<235); m[:, :185]=0; l,n=nd.label(m)
    if not n or not 53<=f<=66: return m*0>0
    k=1+int(np.argmax([np.where(l==i+1)[1].max() if (l==i+1).sum()>25 else 0 for i in range(n)])); return l==k   # a chama é a mancha mais à direita
def fogo_nos(im): a=np.asarray(im).astype(int); return (a[...,0]>230)&(a[...,1]>80)&(a[...,1]<225)&(a[...,2]<70)&(np.arange(280)[None]>185)
def pinta(m,fg):
    o=np.full((240,280,3),255,np.uint8); o[m]=(35,30,45); o[fg]=(255,120,20); return Image.fromarray(o)
Q=list(range(46,74)); S=[]
for f in Q:
    ri,rm=ref(f); ni,nm=nosso(f); rf,nf=fogo_ref(ri,f),fogo_nos(ni); S.append((f,ri,rm,rf,ni,nm,nf))
def folha(sel,nome,C):
    n=len(sel); L=-(-n//C); W,H=280,240; o=Image.new('RGB',(C*W,L*(4*H+22)),(235,235,235)); d=ImageDraw.Draw(o)
    for i,(f,ri,rm,rf,ni,nm,nf) in enumerate(sel):
        x,y=(i%C)*W,(i//C)*(4*H+22); d.text((x+6,y+5),f'quadro {f-46}  ({(f-46)*50} ms)',fill='black')
        for k,im in enumerate((ri,ni,pinta(rm,rf),pinta(nm,nf))): o.paste(im,(x,y+22+k*H))
    o.save(f'{D}/{nome}.png')
k=[46,49,50,52,53,54,57,59,61,65,67,69,72,73]; folha([s for s in S if s[0] in k],'chaves',7); folha(S,'todos',14)
# medidas: altura e largura da silhueta (movimento), comprimento do fogo
def med(m,fg):
    y,x=np.where(m&~fg); return x.max()-x.min(),y.max()-y.min(),y.mean(),(np.ptp(np.where(fg)[1]) if fg.any() else 0)
A=np.array([med(s[2],s[3]) for s in S],float); B_=np.array([med(s[5],s[6]) for s in S],float)
for j,n in enumerate(('largura','altura','centro_y','fogo')): print(f'{n:9} correlação no tempo {np.corrcoef(A[:,j],B_[:,j])[0,1]:.2f}  ref {A[:,j].min():.0f}-{A[:,j].max():.0f}  nosso {B_[:,j].min():.0f}-{B_[:,j].max():.0f}')
fr=[s[4] for s in S]; fr[0].save(f'{D}/lado.gif',save_all=True,append_images=fr[1:],duration=50,loop=0)
