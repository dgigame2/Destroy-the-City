import base64,ctypes,hashlib,io,json,sys
from pathlib import Path
from ctypes import wintypes
from PIL import Image
k=ctypes.windll.kernel32
k.GetStdHandle.restype=wintypes.HANDLE
h=k.GetStdHandle(-10)
mode=wintypes.DWORD()
if k.GetConsoleMode(h,ctypes.byref(mode)):
    k.SetConsoleMode(h,mode.value & ~4)
d=Path.home()/'Documents/DisasterEvolution/Depth-Study/icon-revisions/train-rocket'
d.mkdir(parents=True,exist_ok=True)
lines=[]
print('READY', flush=True)
for name in ('Train','Rocket'):
    while True:
        x=sys.stdin.readline().strip()
        if x=='END':break
        if not x:raise RuntimeError('Input closed')
        lines.append(x)
    raw=base64.b64decode(''.join(lines),validate=True);lines.clear()
    im=Image.open(io.BytesIO(raw)).convert('RGBA')
    if im.getpixel((0,0))[3]!=0: raise RuntimeError('Missing transparency')
    im.save(d/(name+'_Original_Revision.png'))
    im.resize((256,256),Image.Resampling.LANCZOS).save(d/(name+'_Revisado.png'),optimize=True)
    print(name,im.size,len(raw),hashlib.sha256(raw).hexdigest(),flush=True)

