from pathlib import Path
import sys,json,numpy as np
p=Path(sys.argv[1])
data={}
for key,regions in {
'cow-A':{'muzzle_front':(978,457,1025,490),'head_cheek':(666,339,698,382),'torso_front_flank':(504,456,547,500),'tail_kink':(178,258,209,282),'head_side_ear':(935,201,963,223)},
'cow-B':{'torso_front_of_camera':(377,455,413,493),'head_behind_body':(752,307,789,341),'tail_flared_tip':(145,615,166,638),'muzzle_front':(992,232,1030,272)}}.items():
    a=np.load(p/'depth'/key/'depth.npy')
    data[key]={k:round(float(np.median(a[y:z,x:w])),4) for k,(x,y,w,z) in regions.items()}
data['note']='Values are relative within each exploded view. Use polarity and layered order only. The mounted positions and dimensions derive from the assembled four-view sheet, not the exploded gap depths.'
(p/'cow'/'depth-guidance.json').write_text(json.dumps(data,indent=2),encoding='utf-8')
print(json.dumps(data))

