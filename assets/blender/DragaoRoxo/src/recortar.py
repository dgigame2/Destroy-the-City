"""Corta a folha em 4 vistas e gera as silhuetas (branco = dragão)."""
import numpy as np, sys
from PIL import Image
from scipy import ndimage as nd
D=sys.argv[1]
im=Image.open(D+'/ref/original.webp').convert('RGB'); print(im.size)
W,H=im.size
for n,b in {'frente':(0,0,W//2,H//2),'tresq':(W//2,0,W,H//2),'esq':(0,H//2,W//2,H),'dir':(W//2,H//2,W,H)}.items():
    c=im.crop(b); a=np.asarray(c).astype(float)
    # o fundo e a sombra são cinza-bege: pouca saturação. Dragão: saturado, ou claro amarelado (garras/dentes), ou olho
    mx,mn=a.max(2),a.min(2); sat=(mx-mn)/np.maximum(mx,1)
    bg=np.median(a[:20].reshape(-1,3),0)
    # croma relativo ao fundo (razão entre canais) ignora sombra, que só escurece
    r=a/np.maximum(a.sum(2,keepdims=True),1); rb=bg/bg.sum()
    d=np.abs(r-rb).sum(2); m=(d>0.1)|((d>0.035)&(mx>222))   # roxo forte, ou garra clara; tira o halo de 1 px da compressão
    m=nd.binary_opening(m,iterations=1); m=nd.binary_closing(m,iterations=2)
    l,k=nd.label(m); s=nd.sum(m,l,range(1,k+1)); m=np.isin(l,[i+1 for i,v in enumerate(s) if v>150])
    h=nd.binary_fill_holes(m)&~m; l,k=nd.label(h)
    for i in range(1,k+1):
        if a[l==i].mean()>225: m|=l==i   # brilho branco do olho (o fundo fica em ~208)
    # borda no meio exato: pixel é dragão se está mais perto da cor interna vizinha do que do fundo
    ii=nd.binary_erosion(m,iterations=3); ix=nd.distance_transform_edt(~ii,return_distances=False,return_indices=True); fg=a[ix[0],ix[1]]
    w=((a-bg)*(fg-bg)).sum(2)/np.maximum(((fg-bg)**2).sum(2),1); m=np.where(nd.binary_dilation(m,iterations=2)&~ii&(nd.distance_transform_edt(~ii)<5),(w>.5)&m,m)
    ys,xs=np.where(m); print(n,c.size,'bbox',xs.min(),ys.min(),xs.max(),ys.max(),'bg',bg)
    c.save(f'{D}/ref/{n}.png'); Image.fromarray((m*255).astype('uint8')).save(f'{D}/ref/{n}_mask.png')
