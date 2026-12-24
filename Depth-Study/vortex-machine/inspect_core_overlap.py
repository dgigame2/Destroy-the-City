from pathlib import Path
from PIL import Image
import numpy as np, sys, json
root=Path(sys.argv[1])
out=root/'v04';src=root/'source'
exec((root/'compare_vortex_machine.py').read_text(encoding='utf-8-sig').split("sheet=Image.new('RGB',(1516,1550)")[0].replace("root=Path(sys.argv[1]); out=Path(sys.argv[2]); src=root/'source'","src=root/'source'"))
R=[]
for n in hero_names:
    row={'view':n}
    for name in ('v04','v05','v06'):
        out=root/name
        if not (out/(n+'.png')).exists(): continue
        frames,d=pair(n)
        def mask(im):
            a=np.array(im.convert('RGB'),dtype=np.int16)
            rn,gn,bn=(a[:,:,i] for i in range(3));y,x=np.indices(rn.shape)
            return (x>=115)&(x<=217)&(y>=187)&(y<=273)&(gn-rn>=38)&(bn-rn>=38)&(gn>=131)&(bn>=138)
        a,b=[mask(t) for t in frames[:2]]
        row[name]={'ref_cyan_pixels':int(a.sum()),'model_cyan_pixels':int(b.sum()),'core_overlap':float((a&b).sum()/(a|b).sum())}
    R.append(row)
print(json.dumps(R,indent=2))
(root/'v06'/'core_color_overlap.json').write_text(json.dumps(R,indent=2),encoding='utf-8')

