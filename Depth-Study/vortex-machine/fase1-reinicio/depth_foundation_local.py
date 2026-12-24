from pathlib import Path
from PIL import Image
import numpy as np,torch,sys
from transformers import AutoImageProcessor,AutoModelForDepthEstimation
out=Path(sys.argv[-1]); model=r'C:\Users\Win11-User\.cache\huggingface\hub\models--depth-anything--Depth-Anything-V2-Small-hf\snapshots\5426e4f0f36572d16453bbda7a8389317b1bef99'
img=Image.open(out/'Referencia_01.png').convert('RGB'); processor=AutoImageProcessor.from_pretrained(model,local_files_only=True); net=AutoModelForDepthEstimation.from_pretrained(model,local_files_only=True).eval()
torch.set_num_threads(4)
with torch.no_grad():
    pred=net(**processor(images=img,return_tensors='pt')).predicted_depth[:,None]
    z=torch.nn.functional.interpolate(pred,img.size[::-1],mode='bilinear',align_corners=False)[0,0].numpy()
mask=np.asarray(Image.open(out/'Silhueta_Referencia.png'))>127
lo,hi=np.percentile(z[mask],[2,98])
a=np.clip((z-lo)/(hi-lo),0,1)
depth_rgb=np.stack((28+202*a,40+184*a,58+168*a),axis=-1)
depth_rgb[~mask]=[20,31,45]
Image.fromarray(depth_rgb.astype('uint8')).save(out/'Mapa_Profundidade_01.png')
np.save(out/'Profundidade_Relativa_01.npy',z)
print('front/back relative median',np.median(z[140:157,150:210]),np.median(z[38:60,150:210]),flush=True)


