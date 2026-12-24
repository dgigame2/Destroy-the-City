import sys,json
from pathlib import Path
root=Path(sys.argv[-1]); exec((root/'compare_vortex_machine.py').read_text(encoding='utf-8-sig').split("sheet=Image.new('RGB',(1516,1550)")[0].replace("root=Path(sys.argv[1]); out=Path(sys.argv[2]); src=root/'source'","out=root/'v03'; src=root/'source'"))
versions=[('V03 · anterior',root/'v03'),('Teste A · ajuste leve',root/'trials'/'r04a'),('Teste B · ajuste mais curto',root/'trials'/'r04b'),('Teste C · funil refeito',root/'trials'/'r04c'),('Teste D · refinamento combinado',root/'trials'/'r04d')]
comp=Image.new('RGB',(1790,1274),DARK);draw=ImageDraw.Draw(comp)
draw.text((24,18),'RODADAS DE REFINAMENTO',font=font(40,True),fill=P)
draw.text((25,67),'Registro pela base. As porcentagens comparam as máscaras, incluindo partes translúcidas.',font=font(18),fill=BLUE)
stats=[]
for j,(label,path) in enumerate(versions):
 out=path
 x=24+j*352
 draw.text((x,108),label,font=font(20,True),fill=GOLD)
 sc=[]
 for i,n in enumerate(hero_names):
  Y=148+i*364
  q=path/(n+'.png')
  if not q.exists():continue
  result,stats_i=pair(n);sc.append(stats_i['iou'])
  draw.rounded_rectangle((x,Y,x+328,Y+316),radius=12,fill=PANEL)
  panel(comp,result[1],x,Y,328,316)
  draw.text((x+4,Y+325),ref_titles[i]+f" · {stats_i['iou']*100:.1f}%",font=font(16,True),fill=P)
 stats.append({'label':label,'path':str(path),'score':sc,'mean':sum(sc)/len(sc) if sc else None})
out=root/'trials'
comp.save(out/'Maquina_Tornado_Rodadas.png',optimize=True)
(out/'scores.json').write_text(json.dumps(stats,indent=2),encoding='utf-8')
print([(r['label'],[round(s,3) for s in r['score']],r['mean']) for r in stats])

