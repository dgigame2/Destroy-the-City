# bash rascunhos.sh orb noob ...  -> rascunho/*.png e _todas.png
B="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"
r(){ for c in "$@"; do "$B" -b --factory-startup --python-exit-code 1 -P cenas_ref.py -- $c rascunho/$c.png 768 12 > rascunho/$c.log 2>&1; done; }
a=("$@"); r ${a[0]} ${a[3]} & r ${a[1]} ${a[4]} & r ${a[2]} ${a[5]} & wait
grep -A9 Traceback rascunho/*.log | cut -c1-200
python - <<'P'
from PIL import Image
W=Image.new('RGB',(1560,1330))
for i,n in enumerate((('torre',),('nivel1','nivel24'),('engole',),('arremesso',),('caminho',))):
    x,y=i%2*780,i//2*440; k=0
    for m in n: im=Image.open(f'rascunho/{m}.png').convert('RGB'); W.paste(im,(x+k,y)); k+=384
    q=W.crop((x,y,x+768,y+432)).resize((176,99),Image.LANCZOS); W.paste(q,(790+i%4*190,890+i//4*210)); W.paste(q.convert('L').convert('RGB'),(790+i%4*190,995+i//4*210))
W.save('rascunho/_todas.png')
P
