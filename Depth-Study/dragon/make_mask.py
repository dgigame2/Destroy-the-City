import sys
from pathlib import Path
from collections import deque
from PIL import Image, ImageOps, ImageFilter, ImageDraw
import numpy as np
d=Path(sys.argv[-1]); im=Image.open(d.parent/'source'/'ref2.png').convert('RGB'); a=np.array(im,dtype=np.int16)
print([(xy,tuple(a[xy[1],xy[0]])) for xy in [(300,400),(317,400),(320,267),(340,324),(591,490),(711,414),(571,743),(400,713),(802,581),(807,580),(300,700),(200,240),(281,762),(404,730),(783,693),(773,711),(563,719),(710,220)]])
# Warm object materials have red above green; shadows and background stay blue-green.
q=np.uint8(np.clip((a[:,:,0]-a[:,:,1]+5)>0,0,1))*255
q[:150]=0;q[775:]=0;q[:,:295]=0;q[:,935:]=0
im=Image.fromarray(q).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
ImageDraw.floodfill(im,(0,0),128)
v=np.asarray(im)
mask=Image.fromarray(np.uint8(v!=128)*255)
mask.save(d/'reference-mask.png')

