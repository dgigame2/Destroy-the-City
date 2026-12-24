"""Build the twelve local motion studies from the approved geometry. Run inside Blender."""
import bpy, math, json, random, sys
from pathlib import Path
from mathutils import Vector, Matrix, Euler
from math import sin, cos, pi
from collections import defaultdict
R=Path.cwd()
D=Path(__file__).resolve().parent
V=Vector
O='.work/model-art/'
orbit=O+'approved-props/review-r2/Orbitais_Ativos.blend'
# batch, contact, release, decay, length, emitter, source, collection, heading
clips={
'Hydrant':(1,.30,.16,.68,1.10,'Bocal',O+'pilot-hydrant/Hydrant_Piloto_DisasterEvolution.blend','01 Hydrant',-90),
'Shark':(1,.57,.18,.64,1.25,'Mandíbula','Depth-Study/multiview/shark/v03/Tubarao_Multiview.blend','TUBARAO |',180),
'BabyDragon':(1,.47,.25,.91,1.55,'Garganta','Depth-Study/dragon/v03/BabyDragon_Depth.blend','@01 Baby Dragon',90),
'Plane':(1,.72,.30,1.04,1.75,'Compartimento','assets/blender/Plane.glb','',-90),
'Crane':(2,.72,.47,.73,1.35,'Gancho','assets/blender/Crane.glb','',-90),
'Helicopter':(2,.54,.48,.78,1.45,'Suporte',orbit,'Helicopter',0),
'Satellite':(2,.54,.48,.60,1.30,'Antena',orbit,'Satellite',0),
'CargoShip':(2,.76,.29,1.03,1.75,'Convés',O+'approved-props/landmarks/blends/CargoShip.blend','CargoShip',90),
'Skyscraper':(3,.73,.27,.98,1.70,'Cornija','assets/blender/Skyscraper.glb','',0),
'Jet':(3,.42,.35,.62,1.10,'Asa',orbit,'Jet',0),
'Rocket':(3,.62,.20,.78,1.40,'Motor',orbit,'Rocket',0),
'MiniBlackHole':(3,.55,.22,1.04,1.55,'Anel','Depth-Study/multiview/blackhole/v02/BlackHole_Editable.blend','01 BLACK',0)}
def group(n,p):
 x,y,z=p
 if ID=='Hydrant' and y>.65 and abs(x)<.23 and .9<z<1.45:return 'Cap'
 if ID=='Shark':
  for s,g in [('Mandibula','Jaw'),('Dente inferior','Jaw'),('cauda','Tail'),('Cauda','Tail'),('Peitoral D','FinL'),('Peitoral E','FinR')]:
   if s in n:return g
 if ID=='BabyDragon':
  if 'wing' in n.lower():return 'WingL' if x>0 else 'WingR'
  if 'Lower jaw' in n:return 'Jaw'
  if 'Torso' in n:return 'Chest'
 if ID=='Helicopter' and ('main rotor' in n or 'rotor tip' in n or 'Rotor hub' in n):return 'Rotor'
 if ID=='Satellite':
  if any(w in n for w in ('Panel','Photovoltaic','Frame metal')):return 'PanelL' if y>0 else 'PanelR'
  if any(w in n for w in ('Reflector','Dish','Feed cap')):return 'Dish'
 if ID=='MiniBlackHole' and 'annulus' in n:return 'Ring'
 if ID=='CargoShip' and n[:3] in ('038','040','044'):return 'Load'+n[:3]
 if ID=='Crane' and y>18 and z<19:return 'Hook'
 if ID=='Crane' and z>22:return 'Boom'
 if ID=='Skyscraper' and z>0 and z>high*.80:return 'Crown'
 return 'Body'
def read_base(file,collection,angle):
 global high
 if file.endswith('.blend'):
  bpy.ops.wm.open_mainfile(filepath=str(R/file))
  if collection.startswith('@'):
   obs=next(o for o in bpy.data.objects if o.name.startswith(collection[1:])).children_recursive
  else:
   c=next(c for c in bpy.data.collections if c.name.startswith(collection))
   c.hide_viewport=False
   obs=list(c.all_objects)
   for o in obs:
    if file==orbit and o.type=='EMPTY' and not o.parent:o.matrix_world=Matrix.Identity(4)
 else:
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(R/file))
  obs=list(bpy.context.scene.objects)
 bpy.context.view_layer.update()
 dg=bpy.context.evaluated_depsgraph_get(); tri=[]
 for o in obs:
  if o.type!='MESH' or o.hide_render:continue
  eo=o.evaluated_get(dg);m=eo.to_mesh();m.calc_loop_triangles()
  vs=[eo.matrix_world@v.co for v in m.vertices]
  for f in m.loop_triangles:
   if f.area<1e-12:continue
   mat=m.materials[f.material_index] if m.materials else None
   col=tuple(mat.diffuse_color[:3]) if mat else (.5,.5,.5)
   if mat and mat.node_tree:
    bs=next((n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
    if bs:col=tuple(bs.inputs['Base Color'].default_value[:3])
   tri.append((o.name,[vs[i] for i in f.vertices],col))
  eo.to_mesh_clear()
 assert tri,(ID,collection)
 high=max(p.z for _,ps,_ in tri for p in ps)
 rot=Matrix.Rotation(math.radians(angle),3,'Z')
 corners=[rot@p for _,ps,_ in tri for p in ps]
 lo,hi=[V([fn(p[i] for p in corners) for i in range(3)]) for fn in (min,max)]
 center=(lo+hi)/2; unit=2.8/max(hi-lo)
 buckets=defaultdict(list)
 for name,pts,col in tri:
  g=group(name,sum(pts,V())/3)
  buckets[g].append(([((rot@p)-center)*unit for p in pts],col))
 return buckets
def obj(name,mesh=None):
 o=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(o);return o
def material(c):
 c=tuple(round(x,4) for x in c)
 if c not in mats:
  m=bpy.data.materials.new('Pigment '+str(len(mats)+1));m.diffuse_color=(*c,1);mats[c]=m
 return mats[c]
def surface(n,tri,parent=None,pivot=None):
 pts=[p for ps,c in tri for p in ps]; pivot=V(pivot) if pivot is not None else sum(pts,V())/len(pts)
 vs=[];fs=[];colors=[];lut={};pal=[]
 for ps,c in tri:
  face=[]
  for p in ps:
   k=tuple(round(q,5) for q in p-pivot)
   if k not in lut:lut[k]=len(vs);vs.append(k)
   face.append(lut[k])
  if len(set(face))<3:continue
  fs.append(face);m=material(c)
  if m not in pal:pal.append(m)
  colors.append(pal.index(m))
 me=bpy.data.meshes.new(n);me.from_pydata(vs,[],fs);me.update()
 for m in pal:me.materials.append(m)
 for f,c in zip(me.polygons,colors):f.material_index=c
 o=obj(n,me);o.parent=parent;o.location=pivot;return o
def mark(o,path,t):
 o.keyframe_insert(data_path=path,frame=1+round(t*60))
 o.animation_data.action.name=ID+' · '+o.name
def at(o,t,p=None,r=None,s=None):
 if p is not None:o.location=p;mark(o,'location',t)
 if r is not None:o.rotation_euler=[math.radians(x) for x in r];mark(o,'rotation_euler',t)
 if s is not None:o.scale=(s,s,s) if isinstance(s,(int,float)) else s;mark(o,'scale',t)
def swing(o,keys):
 for t,r in keys:at(o,t,r=r)
def solid(n,color,shape='chip',parent=None):
 # Chamfered and tapered cross-sections, longitudinal axis X.
 profile={'chip':[(0,.55),(.17,1),(.79,.86),(1,.38)],'dart':[(0,.22),(.12,.9),(.65,1),(1,.04)],'tube':[(0,1),(.5,1.02),(1,1)],'ribbon':[(0,.35),(.14,.95),(.6,.72),(1,.045)],'puff':[(0,.08),(.19,.76),(.55,1),(.82,.70),(1,.1)],'box':[(0,.84),(.06,1),(.94,1),(1,.84)]}[shape]
 N=4 if shape=='box' else 7
 rings=[[V((x-.5,r*cos((j+.5)*2*pi/N),r*sin((j+.5)*2*pi/N))) for j in range(N)] for x,r in profile]
 polys=[rings[0][::-1],rings[-1]]
 for a,b in zip(rings,rings[1:]):
  polys += [[a[j],a[(j+1)%N],b[(j+1)%N],b[j]] for j in range(N)]
 tris=[([f[0],f[i],f[i+1]],color) for f in polys for i in range(1,len(f)-1)]
 return surface(n,tris,parent,(0,0,0))
def chip(n,c,a,b,start,end,size,arc=0,spin=60,shape='chip',parent=None):
 o=solid(n,c,shape,parent);a=V(a);b=V(b)
 at(o,0,s=0);at(o,max(0,start-.018),s=0);at(o,start,p=a,r=(0,0,0),s=size)
 at(o,(start+end)/2,p=(a+b)/2+V((0,0,arc)),r=(spin*.4,spin*.6,spin*.2))
 at(o,end,p=b,r=(spin,spin*.8,spin*.5),s=tuple(s*.20 for s in size));at(o,end+.025,s=0)
 return o
def socket(n,o,p):
 e=obj('EMIT · '+n);e.parent=o;e.location=V(p)-o.location if o!=root else p;e.empty_display_size=.10;return e
def world(o,t):
 scene.frame_set(1+round(t*60));return o.matrix_world.translation.copy()
def norm(q):return min(1,max(0,q))
ice=(.06,.52,.90);foam=(.64,.92,1);fire=(1,.19,.025);gold=(1,.77,.16);stone=(.45,.42,.37);smoke=(.27,.26,.30);metal=(.24,.40,.49);violet=(.44,.12,.85)
def stream(n,origin,start,end,color,width,style='water',dest=None):
 # Five tapered spans sample one curved centreline. Both ends follow the keyed actor.
 target=V(dest if dest is not None else hit)
 for layer in range(2):
  for j in range(5):
   o=solid(n+str(layer)+'·'+str(j),color if layer==0 else (gold if style=='fire' else foam),'ribbon')
   at(o,0,s=0);at(o,max(0,start-.017),s=0)
   for fr in range(round(start*60),round(end*60)+1,2):
    t=fr/60;src=world(origin,t);reach=norm((t-start)/max(.015,min(contact-start,.11)))
    def point(q):
     p=src.lerp(target,q*reach);p.y+=sin(q*11+t*31+layer)*width*.7*sin(pi*q)
     p.z+=(sin(q*8-t*22+layer)*width+layer*width*.5)*sin(pi*q);return p
    a,b=point(j/5),point((j+1)/5);v=b-a
    rad=width*(.38 if layer else 1)*((.25+j*.24) if style=='fire' else (1-j*.13))
    o.location=(a+b)/2;o.rotation_euler=(v if v.length>.001 else V((1,0,0))).to_track_quat('X','Z').to_euler()
    o.scale=(max(.001,v.length*1.12),rad,rad*(.55 if style=='water' else .8))
    for path in ('location','rotation_euler','scale'):mark(o,path,t)
   at(o,end+.017,s=0)
def burst(t,c,kind='chip',spot=None,count=12):
 p=V(spot if spot is not None else hit)
 for i in range(count):
  a=2*pi*i/count+.14*rnd.random();reach=rnd.uniform(.29,1.18);z=rnd.uniform(-.35,.30)
  b=p+V((-abs(cos(a))*reach,sin(a)*reach,z));s=rnd.uniform(.055,.15)
  o=chip('Contato · '+str(i),c if i%3 else tuple(min(1,v*1.42) for v in c),p,b,t,t+rnd.uniform(.19,.44),(s*1.8,s,s*.58),.26+rnd.random()*.24,100,kind)
  o['contact_layer']=True
def camera(n,eye,look,scale):
 d=bpy.data.cameras.new(n);o=obj(n,d);o.location=eye;o.rotation_euler=(V(look)-o.location).to_track_quat('-Z','Y').to_euler();d.type='ORTHO';d.ortho_scale=scale;return o
# Hydrant layers: core (jet), secondary (spray), contact (splash), dissipation (drips).
water=(.02,.36,.86);light=(.16,.72,.98);white=(.80,1,1)
def hydrant(parts,duration):
 cap=parts['Cap'];pts=[cap.location+v.co for v in cap.data.vertices]
 lo,hi=[V([fn(p[i] for p in pts) for i in range(3)]) for fn in (min,max)]
 c=(lo+hi)/2;rad=(hi.z-lo.z)/2
 # mouth revealed behind the cap (hidden inside the body while closed)
 mouth=solid('Boca',(.015,.05,.13),'box',root);x=lo.x+.015
 at(mouth,0,p=(x-.03,c.y,c.z),s=(.02,rad*.5,rad*.5));at(mouth,.05,p=(x-.03,c.y,c.z),s=(.02,rad*.5,rad*.5));at(mouth,.10,p=(x+.02,c.y,c.z),s=(.07,rad*.82,rad*.82))
 at(mouth,.82,p=(x+.02,c.y,c.z),s=(.07,rad*.82,rad*.82));at(mouth,.94,p=(x-.03,c.y,c.z),s=(.02,rad*.5,rad*.5))
 src=socket('Bocal',root,V((x+.06,c.y,c.z)))
 # pressure bead building in the mouth
 bead=solid('Pressão',light,'puff',root)
 for t,z in [(0,0),(.07,0),(.11,.20),(.135,.13),(.16,.30),(.20,0)]:at(bead,t,p=(x+.11,c.y,c.z),s=(z,z,z))
 jet(src,.16,.74)
 # secondary: spray peeling off the jet edges
 for i in range(10):
  t=.18+i*.052;a=world(src,t);u=.25+(i%4)*.18;a=a.lerp(hit,u);side=(-1)**i
  chip('Gota solta',white if i%3==0 else light,a,a+V((.55,side*(.30+.05*(i%3)),-.28-.06*(i%4))),t,t+.24,(.30,.13,.13),.22,30,'puff')
 # contact: foam mass that swells on the facade, then crown of water
 h=hit
 for i,(dy,dz,size,t0,t1) in enumerate([(0,0,.92,.30,.80),(.34,.22,.46,.31,.72),(-.36,.18,.50,.32,.76),(.10,.42,.40,.34,.68),(-.14,-.30,.38,.33,.70)]):
  o=solid('Espuma '+str(i),white,'puff');q=h+V((-.45,dy*1.6,dz*1.6))
  at(o,0,s=0);at(o,t0-.017,s=0);at(o,t0,p=q,s=size*.35);at(o,t0+.07,p=q+V((-.08,dy*.35,dz*.35)),s=size*1.18,r=(0,0,30*i))
  at(o,(t0+t1)/2,p=q+V((-.10,dy*.45,dz*.30)),s=size*.86,r=(25,0,30*i+40));at(o,t1,p=q+V((-.06,dy*.6,dz*.1-.30)),s=size*.45);at(o,t1+.09,p=q+V((0,dy*.65,dz*.1-.55)),s=0)
  o['contact_layer']=True
 for wave,(t,count,reach,size) in enumerate([(.30,14,2.5,1.8),(.46,9,1.9,1.4),(.60,6,1.5,1.1)]):
  for i in range(count):
   a=2*pi*(i+.35*wave)/count;r=reach*(.82+.3*rnd.random())
   end=h+V((-.45-.3*rnd.random(),cos(a)*r,sin(a)*r*.82-.18))
   o=chip('Respingo · '+str(wave)+'·'+str(i),white if i%3==0 else (water if i%3==1 else light),h+V((-.30,cos(a)*.25,sin(a)*.25)),end+V((0,0,.25)),t,t+.32,(.62*size,.19*size,.19*size),.85,0,'ribbon')
   o.rotation_euler=(0,0,0)
   v=(end-h).normalized().to_track_quat('X','Z').to_euler()
   for tt in (t,t+.15,t+.30):at(o,tt,r=[math.degrees(q) for q in v])
   o['contact_layer']=True
 # dissipation: drips down the wall, last drops from the nozzle
 for i in range(5):
  t=.62+i*.055;q=h+V((-.14,-.42+i*.21,.05-.07*(i%2)))
  o=chip('Escorre · '+str(i),light if i%2 else white,q,q+V((0,0,-1.05)),t,t+.30,(.18,.18,.34),0,0,'puff');o['contact_layer']=True
 for i in range(3):
  t=.76+i*.085;a=world(src,t)
  chip('Pingo',light,a,a+V((.10,0,-.85)),t,t+.20,(.10,.10,.16),0,0,'puff')
 return src
def jet(src,start,end):
 # Eight linked spans on one wavy centreline; thickness pulses travel toward the target.
 N=8;target=V(hit)+V((-.12,0,0))
 for layer,(color,w,lift) in enumerate([(water,.20,0),(white,.05,.37)]):
  for j in range(N):
   o=solid('Água ondulada '+str(layer)+'·'+str(j),color,'tube')
   at(o,0,s=0);at(o,max(0,start-.017),s=0)
   for fr in range(round(start*60),round(end*60)+1,2):
    t=fr/60;s=world(src,t);head=norm((t-start)/(contact-start));tail=norm((t-.62)/(end-.62))
    def point(q):
     u=tail+(head-tail)*q;p=s.lerp(target,u);bend=sin(pi*u)
     p.z+=(.16+.06*sin(u*15-t*30))*bend+lift*(.72+.95*u*u);p.y+=.085*sin(u*11-t*26+1.3*layer)*bend;return p
    a,b=point(j/N),point((j+1)/N);v=b-a;q=(j+.5)/N;u=tail+(head-tail)*q
    pulse=1+.10*sin(u*24-t*42+layer*2)
    r=w*(.72+.95*u*u)*pulse*(1-.55*tail)
    o.location=(a+b)/2;o.rotation_euler=(v if v.length>.001 else V((1,0,0))).to_track_quat('X','Z').to_euler()
    o.scale=(max(.001,v.length*(1.16 if layer==0 else 1.04 if j%3!=2 else 0)),r*2 if v.length>.03 else 0,r*2 if v.length>.03 else 0)
    for path in ('location','rotation_euler','scale'):mark(o,path,t)
   at(o,end+.017,s=0)
def build(key):
 global ID,root,scene,mats,rnd,hit,contact
 ID=key;batch,contact,release,decay,duration,em,file,collection,yaw=clips[key];base=read_base(file,collection,yaw)
 bpy.ops.wm.read_factory_settings(use_empty=True);scene=bpy.context.scene;scene.render.fps=60;scene.frame_end=1+round(duration*60)
 mats={};rnd=random.Random(ID);root=obj(ID+' · Órbita');root.empty_display_size=.22;parts={}
 for g,tr in base.items():
  pts=[p for ps,_ in tr for p in ps];lo,hi=[V([fn(p[i] for p in pts) for i in range(3)]) for fn in (min,max)];mid=(lo+hi)/2
  if g in ('Jaw','Tail'):mid.x=lo.x if g=='Jaw' else hi.x
  if g=='Cap':mid.y=lo.y;mid.x=lo.x
  if g.startswith(('Wing','Panel','Fin')):mid.y=lo.y if mid.y>0 else hi.y
  parts[g]=surface(g,tr,root,mid)
 hit=V((3.15,0,1.55));zero=(0,0,0);start=V((-2.05,0,1.62))
 home=(start,zero)
 poses={'Hydrant':[(.06,(-1.98,0,1.54),(0,14,0)),(.13,(-1.90,0,1.66),(0,22,0)),(.19,(-2.45,0,1.74),(0,-20,0)),(.26,(-2.30,0,1.68),(0,-9,3)),(.31,(-2.42,0,1.70),(0,-15,-3)),(.38,(-2.30,0,1.66),(0,-10,3)),(.45,(-2.40,0,1.68),(0,-13,-3)),(.52,(-2.30,0,1.66),(0,-10,2)),(.59,(-2.37,0,1.67),(0,-12,-2)),(.68,(-2.25,0,1.64),(0,-7,0)),(.82,(-2.02,0,1.58),(0,9,0)),(.95,(-2.07,0,1.66),(0,-4,0))],
 'Shark':[(.17,(-2.33,.16,1.52),(-18,-13,-19)),(.38,(-.30,.12,2.52),(-16,-10,-7)),(.57,(1.84,0,1.57),(0,9,0)),(.66,(1.50,0,1.69),(17,-8,12)),(.93,(-.18,.42,2.12),(25,-12,108))],
 'BabyDragon':[(.25,(-1.88,0,2.60),(0,-13,4)),(.42,(-1.66,0,2.48),(0,8,0)),(.58,(-1.92,0,2.56),(0,12,0)),(.91,(-1.99,0,2.44),(0,7,0))],
 'Plane':[(.30,(-.62,-.05,3.40),(-16,-6,7)),(.66,(1.47,0,3.67),(-4,-4,0)),(1.04,(3.48,.48,3.85),(22,-16,22)),(1.40,(1.68,1.2,4.18),(38,-8,149))],
 'Crane':[(.26,(1.82,0,2.83),(0,-2,-10)),(.47,(1.92,0,2.68),(0,0,0)),(.82,(1.91,0,2.8),(0,-2,2))],
 'Helicopter':[(.20,(-2.10,0,2.04),(8,14,-12)),(.48,(-.61,-.49,2.44),(-18,8,12)),(.78,(.73,-.13,2.75),(8,5,16)),(1.05,(1.18,.76,3.10),(32,-14,110))],
 'Satellite':[(.25,(-2.0,0,2.23),(0,2,10)),(.48,(-1.6,0,3.05),(2,15,0)),(.60,(-1.71,0,3.11),(6,20,0))],
 'CargoShip':[(.29,(-1.62,0,2.06),(-18,4,24)),(.69,(-1.29,.1,2.17),(12,-5,13)),(1.03,(-1.32,.23,1.93),(3,2,8))],
 'Skyscraper':[(.27,(-1.74,0,1.81),(5,-7,15)),(.58,(-1.56,.12,2.01),(-6,10,8)),(.98,(-1.75,0,1.78),(2,-3,0))],
 'Jet':[(.17,(-2.17,-.48,1.97),(-38,6,-19)),(.35,(-.70,-.79,1.43),(-17,12,9)),(.62,(2.15,-.38,1.46),(12,-4,14)),(.85,(3.19,.72,2.89),(41,-27,83))],
 'Rocket':[(.20,(-2.01,0,1.92),(0,72,0)),(.42,(-.75,-.13,2.21),(0,88,3)),(.62,(1.83,0,1.65),(0,94,0)),(.78,(1.86,0,1.60),(0,94,0))],
 'MiniBlackHole':[(.22,(-1.99,0,1.76),(14,0,13)),(.52,(2.83,0,1.61),(24,0,-7)),(1.04,(2.88,0,1.60),(17,0,5))]}
 at(root,0,*home);at(root,duration,*home)
 for t,p,r in poses[key]:at(root,t,p,r)
 for g,axis,seq in [('Cap',2,[(0,0),(.04,6),(.12,-132),(.19,-100),(.25,-118),(.33,-112),(.82,-115),(.95,8),(1.01,-4),(1.10,0)]),('Tail',2,[(0,0),(.1,28),(.19,-32),(.38,12),(.64,-12),(1.25,0)]),('Jaw',1,[(0,0),(.45,3),(.52,32),(.57,-4),(.68,7),(duration,0)] if key=='Shark' else [(0,0),(.22,4),(.42,32),(.91,23),(1.12,0)]),('Rotor',2,[(0,0),(.2,180),(.78,2040),(duration,3410)]),('Dish',1,[(0,0),(.24,23),(.55,15),(duration,0)]),('Boom',2,[(0,-15),(.26,9),(.47,0),(duration,-15)]),('Hook',1,[(0,0),(.26,9),(.47,-17),(.53,-28),(.68,9),(duration,0)]),('Ring',2,[(0,0),(.22,110),(.52,290),(1.04,700),(duration,870)])]:
  if g in parts:
   for t,deg in seq:
    a=[0,0,0];a[axis]=deg;at(parts[g],t,r=a)
 for g,o in parts.items():
  if g.startswith(('Wing','Panel','Fin')):
   sign=1 if o.location.y>0 else -1
   for t,a in ([(0,0),(.25,36),(.44,12),(.58,-20),(.74,28),(.91,-12),(duration,0)] if g.startswith('Wing') else [(0,0),(.24+(0.06 if sign<0 else 0),38),(.62,32),(duration,0)]):at(o,t,r=(a*sign,0,0))
 if 'Chest' in parts:
  for t,s in [(0,1),(.25,1.16),(.44,.96),(.93,1.03),(duration,1)]:at(parts['Chest'],t,s=s)
 if key=='Hydrant':
  src=hydrant(parts,duration)
 elif key=='BabyDragon':
  jaw=parts['Jaw'];p=jaw.location.copy();p.x+=.22;p.z+=.075;src=socket(em,jaw,p);stream('Sopro de brasa',src,.27,.91,fire,.245,'fire')
  for i in range(24):
   t=.25+i*.026;a=world(src,t);b=hit+V((0,rnd.uniform(-.24,.24),rnd.uniform(.05,.82)))
   chip('Língua de fogo',fire if i%3 else gold,a,b,t,t+.22,(.55,.14,.20),.1,24,'dart')
  burst(contact,gold,count=9)
  for i in range(8):chip('Fumaça',smoke,hit,hit+V((-.15,i*.06-.24,.64+i*.06)),.78+i*.035,1.40+i*.015,(.31,.18,.22),.14,36,'puff')
 elif key=='Shark':
  src=socket(em,parts['Jaw'],parts['Jaw'].location+V((.29,0,.06)))
  for i in range(16):
   t=.18+i*.027;a=world(src,t);chip('Espuma da curva',ice if i%3 else foam,a,a+V((-.57,(-1)**i*.29,-.39)),t,t+.22,(.27,.047,.06),.16,28,'ribbon')
  for side in (-1,1):
   for i in range(6):
    a=i*pi/10;p=hit+V((-.56*cos(a),side*.49*sin(a),.35*cos(a)))
    chip('Meia-lua',foam,p,hit,.50+i*.003,.595+i*.004,(.22,.051,.064),.085,side*48,'ribbon')
  burst(contact,stone,count=6)
 elif key in ('Helicopter','Jet','Satellite'):
  if key=='Satellite':
   o=parts['Dish'];src=socket(em,o,o.location+V((.19,0,.01)))
   for i in range(5):
    light=solid('Segmento ciano',ice,'box',root);light.location=(.30,.46-i*.11,.21+i*.025)
    at(light,0,s=0);at(light,.05+i*.037,s=(.076,.04,.035));at(light,.59,s=(.076,.04,.035));at(light,.70,s=0)
   stream('Foco',src,.28,.475,ice,.021);stream('Pulso',src,.48,.59,ice,.115);burst(contact,foam,count=10)
  else:
   for side in (-1,1):
    p=(.18,side*(.50 if key=='Jet' else .33),-.12);pod=solid('Suporte '+str(side),metal,'box',root);pod.location=p;pod.scale=(.34,.07,.07)
    src=socket(em+str(side),root,V(p)+V((.17,0,0)))
    for i in range(3 if key=='Jet' else 2):
     j=i*2+(1 if side>0 else 0)
     if key=='Helicopter' and j>=3:continue
     t=release+j*(.087 if key=='Helicopter' else .045);p2=hit+V((0,j*.08,j*.095))
     stream('Traçante',src,t,t+.072,gold,.030,dest=p2);burst(t+.06,stone,spot=p2,count=3)
    for i in range(6):
     t=.18+i*.11;a=world(src,t);chip('Filete de ar',foam,a,a+V((-.73,.04*side,-.07)),t,t+.19,(.49,.021,.028),0,0,'ribbon')
 elif key in ('Plane','CargoShip','Skyscraper','Crane'):
  loads=[]
  if key=='Plane':
   for side in (-1,1):
    door=solid('Porta ventral '+str(side),metal,'box',root);door.location=(.03,side*.105,-.23);door.scale=(.74,.15,.043)
    swing(door,[(0,zero),(.28,(side*74,0,0)),(.94,(side*74,0,0)),(1.16,zero)])
   for i in range(3):
    o=solid('Carga com aletas '+str(i),metal,'dart',root);o.location=(.16-i*.21,0,-.25);o.scale=(.31,.085,.085);loads.append(o)
  if key=='CargoShip':loads=[parts[n] for n in sorted(parts) if n.startswith('Load')]
  if key=='Skyscraper':
   loads=[parts['Crown']]
   for i in range(2):
    o=solid('Placa de fachada '+str(i),metal,'box',root);o.location=(.30,-.15+i*.3,.37);o.scale=(.11,.19,.33);loads.append(o)
  if key=='Crane':
   hook=parts['Hook'];o=solid('Caixote suspenso',(.52,.255,.085),'box',root);o.location=hook.location+V((0,0,-.39));o.scale=(.53,.36,.32);loads=[o]
  assert loads,key
  for i,o in enumerate(loads):
   t=release+i*.095;end=contact+i*.12;scene.frame_set(1);p=o.location.copy();s=o.scale.copy()
   src=socket(em+str(i+1),root,p)
   o['destination']=i+1
   if key=='CargoShip':
    latch=solid('Trava do convés '+str(i),metal,'box',root);latch.location=p+V((.03,-.09,-.03));latch.scale=(.14,.042,.11)
    swing(latch,[(0,zero),(t-.13,zero),(t,(72,0,0)),(1.03,(72,0,0)),(1.29,zero)])
   # Animate in the parent frame, compensating its motion to land on the facade.
   at(o,0,p=p,s=s);at(o,t,p=p,s=s);a=world(src,t);b=hit+V((0,i*.34-.12,i*.07))
   for u in (.22,.50,.8,1):
    tt=t+(end-t)*u;scene.frame_set(1+round(tt*60))
    dest=a.lerp(b,u)+V((0,0,4*u*(1-u)*(.92 if key in ('CargoShip','Skyscraper') else .22)))
    at(o,tt,p=root.matrix_world.inverted()@dest,r=(i*13+u*36,u*62,u*15))
   at(o,end,s=s);at(o,end+.025,s=0);at(o,duration-.035,s=0);at(o,duration,p=p,r=zero,s=s)
   existing=set(scene.objects)
   burst(end,(.51,.25,.083) if key=='Crane' else metal if key=='CargoShip' else stone,spot=b,count=9)
   if key=='Plane':burst(end,gold,'puff',spot=b,count=5)
   for k in range(3):chip('Poeira baixa',(.54,.44,.33),b,b+V((-.55-k*.12,k*.25-.24,-.25)),end,end+.35,(.41,.19,.13),.06,25,'puff')
   for debris in set(scene.objects)-existing:debris['destination']=i+1
 elif key=='Rocket':
  src=socket(em,root,(0,0,-1.34))
  for i in range(22):
   t=.05+i*.026;p=world(src,t);direction=src.matrix_world.to_quaternion()@V((0,0,-1))
   chip('Exaustão',gold if i%2 else fire,p,p+direction*.70,t,t+.12,(.44,.14,.14),0,10,'dart')
   chip('Fumaça cinza',smoke,p,p+direction*.9+V((0,.02,.17)),t+.04,t+.34,(.36,.18,.19),.13,65,'puff')
  at(root,.62,s=1);at(root,.65,s=0);at(root,1.35,s=0);at(root,duration,s=1);burst(contact,gold,'dart');burst(contact+.02,smoke)
 else:
  src=socket(em,parts['Ring'],parts['Ring'].location)
  for i in range(25):
   t=.04+i*.044;end=t+.34;phase=i*2.4;o=solid('Caco em espiral',metal if i%2 else violet)
   at(o,0,s=0);at(o,max(0,t-.017),s=0)
   for k in range(6):
    u=k/5;tt=t+(end-t)*u;p=world(src,tt);a=phase+u*3.8;r=(1-u)*1.65
    at(o,tt,p=p+V((cos(a)*r,sin(a)*r,.42*sin(a)*r)),r=(u*105,phase*34,u*180),s=(.17*(1-u),.066*(1-u),.09*(1-u)))
  for t,s in [(0,1),(.22,.79),(.52,1),(1.04,.88),(1.40,.03),(1.46,0),(duration,1)]:at(root,t,s=s)
 for name,t in [('Preparar',0),('Emitir',release),('Contato',contact),('Dissipar',decay),('Órbita',duration)]:scene.timeline_markers.new(name,frame=1+round(t*60))
 scene.frame_set(1)
 destination=D/f'Lote-{batch}';destination.mkdir(exist_ok=True)
 export_motion(destination,src,root,em)
 # Review geometry stays out of runtime exports.
 wall=solid('Fachada de referência',(.20,.31,.40),'box');wall.location=(3.78,.1,1.18);wall.scale=(1.2,1.12,1.65)
 for i in range(4):
  for j in range(3):
   o=solid('Janela',(.43,.68,.75),'box');o.location=(3.16,-.54+i*.38,.42+j*.72);o.scale=(.036,.13,.18)
 ground=solid('Quadra',(.16,.23,.23),'box');ground.location=(0,0,-.26);ground.scale=(15,7,.25)
 for k in range(6):
  o=solid('Faixa viária',(.70,.69,.54),'box');o.location=(-5+2*k,-2,.01);o.scale=(.84,.08,.025)
 for k in range(6):
  o=solid('Quadra ao fundo',(.22+.018*k,.32+.013*k,.39+.012*k),'box')
  o.location=(-7+k*2.9,8.6,-.05);o.scale=(1.8,1.5,.65+.3*sin(k))
 scene.camera=camera('Detalhe',(-2.8,-14,6.9),(.48,0,2.05),9.8)
 camera('Distância do jogador',(-6,-13,10.9),(.55,0,1.35),12.9)
 scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.color_type='MATERIAL';scene.display.shading.light='STUDIO'
 scene.world=bpy.data.worlds.new('Luz da tarde');scene.world.color=(.19,.25,.33)
 scene.display.shading.background_type='WORLD';scene.display.shading.show_shadows=False
 scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='WORLD'
 scene.render.resolution_x=720;scene.render.resolution_y=400;scene.render.resolution_percentage=100
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(destination/(key+'.blend')),compress=True)
 print('BUILT',ID,sorted(parts),flush=True)
def export_motion(destination,src,root,em):
 meshes=[];nodes=[];objs=[];centers=[];lookup={};scene.frame_set(1)
 def sr(v):return round(255*(12.92*v if v<.0031308 else 1.055*v**(1/2.4)-.055))
 for o in scene.objects:
  if o.type!='MESH':continue
  m=o.data;m.calc_loop_triangles()
  pts=[v.co for v in m.vertices]
  center=V([.5*(max(p[i] for p in pts)+min(p[i] for p in pts)) for i in range(3)])
  vs=[[round(x*10000) for x in v-center] for v in pts]
  fs=[[*[i+1 for i in f.vertices],f.material_index+1] for f in m.loop_triangles]
  pal=[[sr(v) for v in m.diffuse_color[:3]] for m in m.materials]
  shape=[vs,fs,pal];tag=str(shape)
  if tag not in lookup:lookup[tag]=len(meshes)+1;meshes.append(shape)
  nodes.append({'name':o.name,'mesh':lookup[tag],'poses':[],'actor':o.parent==root and 'destination' not in o,'dest':o.get('destination',1),'contact':o.get('contact_layer',False)});objs.append(o);centers.append(center)
 samples=list(range(1,scene.frame_end+1,2))
 if samples[-1]!=scene.frame_end:samples.append(scene.frame_end)
 rootpath=[]
 for f in samples:
  scene.frame_set(f)
  rootpath.append([round(root.location.x,4),round(root.location.z,4)])
  for n,o,c in zip(nodes,objs,centers):
   mat=o.matrix_world;p=mat@c;q=mat.to_quaternion();s=mat.to_scale()
   vals=[round(v,4) for v in [*p,*q,*s]]
   if max(s)<.001:vals=[0]*10
   keys=n['poses']
   if len(keys)>1 and keys[-1][1:]==keys[-2][1:]==vals:keys[-1][0]=f-1
   else:keys.append([f-1,*vals])
 # Low and remote players only get the first 48/54 tracks: jet first, then splash foam.
 if ID=='Hydrant':nodes.sort(key=lambda n:0 if 'ondulada' in n['name'] else 1 if n['name'].startswith(('Boca','Espuma','Respingo · 0')) else 2)
 data={'id':ID,'source':clips[ID][6],'endFrame':scene.frame_end-1,'impact':contact,'socket':em,'root':rootpath,'meshes':meshes,'nodes':nodes}
 path=D/'Studio';path.mkdir(exist_ok=True)
 (path/(ID+'.txt')).write_text(json.dumps(data,separators=(',',':'),ensure_ascii=False),'utf8')
for k in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else clips):build(k)

