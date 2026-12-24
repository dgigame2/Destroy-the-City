from pathlib import Path
from PIL import Image
import os,sys,numpy as np,torch
from transformers import AutoImageProcessor,AutoModelForDepthEstimation
r=Path(sys.argv[-1]);d=r/'fase-01';src=Image.open(r/'referencia_fase1.png').convert('RGB')
model=next((Path.home()/'.cache'/'huggingface'/'hub'/'models--depth-anything--Depth-Anything-V2-Small-hf'/'snapshots').glob('*/config.json')).parent
torch.set_num_threads(4)
proc=AutoImageProcessor.from_pretrained(str(model),local_files_only=True); net=AutoModelForDepthEstimation.from_pretrained(str(model),local_files_only=True).eval()
tiles={2:(489,166,855,394),6:(907,472,1306,714)}
for i,c in tiles.items():
    im=src.crop(c)
    with torch.no_grad():
        p=net(**proc(images=im,return_tensors='pt')).predicted_depth[:,None]
        a=torch.nn.functional.interpolate(p,im.size[::-1],mode='bilinear',align_corners=False)[0,0].numpy()
    np.save(d/f'Profundidade_{i:02}.npy',a)
    lo,hi=np.percentile(a,[6,98]); zz=(np.clip((a-lo)/(hi-lo),0,1)*225+22).astype('uint8')
    Image.fromarray(zz).save(d/f'Profundidade_{i:02}.png')

