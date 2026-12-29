import sys
from PIL import Image
v0=sys.argv[1]; V=sys.argv[2].split(','); o=Image.new('RGB',(724*len(V),1086))
for i,v in enumerate(V):
  for j,s in enumerate(['../ref/%s.png','../renders/'+v0+'/%s.png']):
    try: im=Image.open(s%v).convert('RGBA')
    except FileNotFoundError: continue
    b=Image.new('RGBA',im.size,(215,206,202,255)); b.alpha_composite(im); o.paste(b.convert('RGB').resize((724,543)),(724*i,543*j))
o.save('../renders/'+v0+'/zoom.png')
