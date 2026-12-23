#!/bin/bash
# folha.sh t [vistas] -> renderiza e junta as vistas num PNG
cd "$(dirname "$0")/.."
B="${BLENDER:-$(ls -d "/c/Program Files/Blender Foundation/"*/blender.exe | sort -V | tail -1)}"; V=${2:-front,player,game,top,high}
"$B" -b --factory-startup -P src/tornado.py -- still $V $1 2>&1 | grep -E "RESULT|Error|File \""
python - "$1" "$V" <<'P'
import sys
from PIL import Image
t,v=float(sys.argv[1]),sys.argv[2].split(','); o=Image.new('RGB',(560*len(v),560))
for i,n in enumerate(v): o.paste(Image.open(f'renders/vistas/{n}_{t:.2f}.png').convert('RGB'),(i*560,0))
o.save('renders/vistas/folha.png')
P
