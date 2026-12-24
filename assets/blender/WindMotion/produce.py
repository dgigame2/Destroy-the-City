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
'MiniBlackHole':(3,.55,.22,1.04,1.55,'Anel','Depth-Study/multiview/blackhole/v02/BlackHole_Editable.blend','01 BLACK',0),
'Barrel':(3,.50,.16,.90,1.40,'Tampa',O+'approved-props/industrial/models/Barrel.blend','ART',0),
'Train':(3,.55,.18,.95,1.45,'Frente',O+'approved-props/review-r2/roblox-models/DE_Train_Art.glb','',0),
'Meteor':(3,.55,.20,.95,1.45,'Nucleo',O+'approved-props/review-r2/roblox-models/DE_Meteor_Art.glb','',0),
'Cow':(3,.60,.18,.95,1.45,'Cascos','assets/blender/Orbit_Cow.glb','',0)}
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
    # palette-textured models: take the colour under the face's UVs
    link=bs.inputs['Base Color'].links if bs else ()
    if link and link[0].from_node.type=='TEX_IMAGE' and m.uv_layers:
     img=link[0].from_node.image;w,h=img.size;uv=m.uv_layers.active.data
     u=sum(uv[i].uv.x for i in f.loops)/3;v=sum(uv[i].uv.y for i in f.loops)/3
     k=(int(v%1*h)*w+int(u%1*w))*4;col=tuple(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in img.pixels[k:k+3])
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
 profile={'chip':[(0,.55),(.17,1),(.79,.86),(1,.38)],'dart':[(0,.22),(.12,.9),(.65,1),(1,.04)],'cone':[(0,.82),(1,1.08)],'tube':[(0,1),(.5,1.02),(1,1)],'ribbon':[(0,.35),(.14,.95),(.6,.72),(1,.045)],'puff':[(0,.08),(.19,.76),(.55,1),(.82,.70),(1,.1)],'box':[(0,.84),(.06,1),(.94,1),(1,.84)]}[shape]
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
water=(.02,.36,.86);light=(.16,.72,.98);white=(.80,1,1)
def shark(parts):
 duration=1.25
 jaw=parts['Jaw'];src=socket('Mandíbula',jaw,jaw.location+V((.29,0,.06)))
 # thick foam arc left behind along the leap
 for i in range(14):
  t=.17+i*.025;p=world(root,t);q=world(root,max(0,t-.035));d=(p-q)
  d=d.normalized() if d.length>.001 else V((1,0,0));p=p-d*.9
  o=solid('Arco '+str(i),white if i%3==0 else light,'ribbon');w=.20+.16*sin(pi*i/13)
  rot=d.to_track_quat('X','Z').to_euler()
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=p,r=[math.degrees(v) for v in rot],s=(1.0,w,w));at(o,t+.14,s=(.7,w*.55,w*.55));at(o,t+.26,s=0)
 # jaws of water: two rows of teeth snapping shut on the contact point
 for side in (-1,1):
  for i in range(6):
   a=(i/5-.5)*2.3;o=solid('Dente '+str(side)+'·'+str(i),white,'dart')
   y=sin(a)*2.0;zopen=side*(1.75-.45*abs(a));zshut=side*(.20+.05*(i%2))
   tilt=(0,90*side,0)
   at(o,0,s=0);at(o,.455,s=0)
   at(o,.48,p=hit+V((-.55,y,zopen)),r=tilt,s=(.6,.15,.15));at(o,.535,p=hit+V((-.55,y,zopen*1.12)),r=tilt,s=(1.2,.24,.24))
   at(o,.585,p=hit+V((-.55,y*.82,zshut)),r=tilt,s=(1.25,.27,.27));at(o,.68,p=hit+V((-.55,y*.82,zshut)),r=tilt,s=(1.0,.20,.20));at(o,.76,s=0)
 for i in range(16):
  a=2*pi*i/16+.1*rnd.random();r=1.7+.8*rnd.random()
  b=hit+V((-.55-.5*rnd.random(),cos(a)*r,sin(a)*r*.85))
  o=solid('Estouro '+str(i),white if i%3==0 else (water if i%3==1 else light),'ribbon')
  rot=[math.degrees(v) for v in (b-hit).normalized().to_track_quat('X','Z').to_euler()]
  t=.58+(i%2)*.012
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=hit+V((-.4,cos(a)*.35,sin(a)*.35)),r=rot,s=(.7,.30,.30))
  at(o,t+.13,p=b,r=rot,s=(1.15,.34,.34));at(o,t+.30,p=b+V((0,0,-.45)),r=rot,s=(.45,.12,.12));at(o,t+.36,s=0)
 for i,(dy,dz,size) in enumerate([(0,0,1.25),(.55,.35,.7),(-.55,.30,.75),(.10,-.55,.65)]):
  o=solid('Espuma '+str(i),white,'puff');q=hit+V((-.5,dy,dz))
  at(o,0,s=0);at(o,.563,s=0);at(o,.58,p=q,s=size*.5);at(o,.65,s=size*1.15,r=(0,0,40*i));at(o,.78,p=q+V((-.1,dy*.4,-.25)),s=size*.6);at(o,.92,s=0)
  o['contact_layer']=True
 burst(.59,stone,count=8)
 return src
def dragon(parts):
 fire=(1,.19,.025);gold=(1,.77,.16);smoke=(.27,.26,.30)
 jaw=parts['Jaw'];p=jaw.location.copy();p.x+=.22;p.z+=.075;src=socket('Garganta',jaw,p)
 start,end,hitT=.30,.95,.47
 # glow gathering in the throat before the breath
 o=solid('Brasa na garganta',gold,'puff')
 for t,z in [(0,0),(.17,0),(.22,.28),(.25,.18),(.29,.55),(.34,0)]:
  at(o,t,p=world(src,max(.02,t))+V((.12,0,0)),s=(z,z,z))
 # cone of fire: orange shell widening toward the facade, gold core riding on top
 N=7;target=V(hit)+V((-.20,0,0))
 for layer,(color,w,lift) in enumerate([(fire,.27,0),(gold,.12,.56)]):
  for j in range(N):
   o=solid('Sopro de brasa '+str(layer)+'·'+str(j),color,'cone')
   at(o,0,s=0);at(o,start-.017,s=0)
   for fr in range(round(start*60),round(end*60)+1,4):
    t=fr/60;s=world(src,t);head=norm((t-start)/(hitT-start));tail=norm((t-.76)/(end-.76))
    def point(q):
     u=tail+(head-tail)*q;a=s.lerp(target,u);bend=sin(pi*u)
     a.z+=.12*bend+.07*sin(u*13-t*34+layer)*bend+lift*(.30+1.65*u);a.y+=.10*sin(u*10-t*27+2*layer)*bend;return a
    a,b=point(j/N),point((j+1)/N);v=b-a;u=tail+(head-tail)*(j+.5)/N
    r=w*(.30+1.65*u)*(1+.22*sin(u*21-t*46+layer*2))*(1-.6*tail)
    o.location=(a+b)/2;o.rotation_euler=(v if v.length>.001 else V((1,0,0))).to_track_quat('X','Z').to_euler()
    o.scale=(max(.001,v.length*1.10),r*2,r*2) if v.length>.03 else (.001,0,0)
    for path in ('location','rotation_euler','scale'):mark(o,path,t)
   at(o,end+.017,s=0)
 def fly(n,c,shape,t,life,a,b,s0,s1):
  o=solid(n,c,shape)
  rot=[math.degrees(v) for v in (b-a).normalized().to_track_quat('X','Z').to_euler()]
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=a,r=rot,s=s0);at(o,t+life*.55,p=a.lerp(b,.65),r=rot,s=s1);at(o,t+life,p=b,r=rot,s=(.02,.02,.02));at(o,t+life+.017,s=0)
  return o
 for i in range(12):
  t=.31+i*.052;a=world(src,t).lerp(hit,.25+(i%4)*.17);side=(-1)**i
  fly('Fagulha '+str(i),gold if i%2 else fire,'dart',t,.24,a,a+V((.7,side*(.45+.08*(i%3)),.15+.14*(i%4))),(.34,.15,.15),(.50,.16,.16))
 # facade: fire blooms in three pulses, licks upward
 for wave,(t,count,reach,size) in enumerate([(hitT,9,1.6,1.0),(.64,6,1.3,.85),(.80,5,1.0,.7)]):
  for i in range(count):
   a=2*pi*(i+.4*wave)/count;r=reach*(.75+.4*rnd.random())
   q=hit+V((-.55,cos(a)*.25,sin(a)*.25));b=hit+V((-.6-.3*rnd.random(),cos(a)*r,sin(a)*r*.7+.55))
   o=fly('Chama · '+str(wave)+'·'+str(i),fire if i%3 else gold,'puff',t+.004*i,.30,q,b,(.55*size,)*3,(.95*size,)*3);o['contact_layer']=True
  o=solid('Clarão '+str(wave),gold,'puff')
  for tt,z in [(0,0),(t-.017,0),(t,.7*size),(t+.05,1.7*size),(t+.17,.9*size),(t+.22,0)]:at(o,tt,p=hit+V((-.6,0,.1)),s=(z,z,z))
 for i in range(7):
  t=.80+i*.035;a=hit+V((-.45,(i-3)*.24,.45));o=fly('Fumaça '+str(i),smoke,'puff',t,.46,a,a+V((-.2,(i-3)*.12,1.3+.1*(i%3))),(.34,)*3,(.66,)*3);o['contact_layer']=True
 return src
def rot_to(v):return [math.degrees(x) for x in v.normalized().to_track_quat('X','Z').to_euler()]
def puffs(tag,c,t,count,reach,size,life=.32,up=0,shape='puff',at_=None,flat=False):
 p=V(at_ if at_ is not None else hit)
 for i in range(count):
  a=2*pi*(i+.3*rnd.random())/count;r=reach*(.75+.4*rnd.random())
  off=V((-abs(cos(a))*r*.8,sin(a)*r,0)) if flat else V((-.25,cos(a)*r,sin(a)*r*.75))
  b=p+off+V((0,0,up));o=solid(tag+' '+str(i),c,shape);R=rot_to(b-p)
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=p+off*.15,r=R,s=(size*.6,)*3);at(o,t+life*.4,p=p+off*.75+V((0,0,up*.5)),r=R,s=(size,)*3)
  at(o,t+life,p=b,r=R,s=(size*.2,)*3);at(o,t+life+.017,s=0);o['contact_layer']=True
def flash(tag,c,t,size,at_=None):
 o=solid(tag,c,'puff');p=V(at_ if at_ is not None else hit)+V((-.5,0,0))
 for tt,z in [(0,0),(t-.017,0),(t,size*.5),(t+.035,size),(t+.12,size*.45),(t+.16,0)]:at(o,tt,p=p,s=(z,z,z))
 o['contact_layer']=True
def crane(parts,duration):
 dust=(.62,.46,.24);wood=(.36,.16,.04);trim=(.72,.42,.12);gold=(1,.77,.16)
 for t,z in [(0,1),(.14,1.25),(.30,1.55),(.80,1.55),(1.05,1.2),(duration,1)]:at(root,t,s=z)
 release,contactT=.47,.72
 # place the crane so the hook hangs right above the facade when it lets go
 scene.frame_set(1+round(release*60));hk=parts['Hook'].matrix_world.translation-root.matrix_world.translation
 x=hit.x-hk.x;y=-hk.y
 for t,dx,z,r in [(.14,-2.6,2.2,(0,-6,-14)),(.30,-.8,3.1,(0,4,-6)),(.40,.0,3.0,(0,-3,0)),(release,0,3.0,(0,0,0)),(.56,-.05,3.16,(0,-5,0)),(contactT,0,3.02,(0,2,0)),(.86,-.15,3.06,(0,-1,0))]:at(root,t,(x+dx,y if t>.14 else 0,z),r)
 crate=solid('Caixote',wood,'box',root)
 slats=[solid('Ripa '+str(i),trim,'box',crate) for i in range(2)]
 for i,o in enumerate(slats):o.scale=(1.18,1.06,.13);o.rotation_euler=(0,math.radians(45 if i else -45),0)
 def hang(t):
  scene.frame_set(1+round(t*60));h=parts['Hook'].matrix_world.translation
  return h+V((0,0,-.62*root.scale.z))
 def put(t,w,s,r=(0,0,0)):
  scene.frame_set(1+round(t*60));at(crate,t,p=root.matrix_world.inverted()@w,s=s,r=r)
 at(crate,0,s=0);at(crate,.08,s=0)
 for t,z in [(.14,.35),(.22,.85),(.30,.72),(.38,.72),(release,.72)]:put(t,hang(t),z)
 a=hang(release);b=hit+V((-.45,0,.15))
 for u in (.2,.4,.6,.8,1):put(release+(contactT-release)*u,a.lerp(b,u*u),.72,(u*14,u*22,0))
 put(.76,b+V((0,0,.28)),.80,(10,8,0));put(.86,b,.72,(12,20,0));put(.98,b+V((-.2,0,-.25)),.5,(30,40,0));at(crate,1.04,s=0)
 for i in range(3):
  o=solid('Linha de queda '+str(i),(1,.95,.7),'ribbon');q=a.lerp(b,.45)+V((0,(i-1)*.5,.55))
  at(o,0,s=0);at(o,.53,s=0);at(o,.56,p=q,r=(0,90,0),s=(.5,.06,.06));at(o,.66,p=q+V((0,0,-.7)),r=(0,90,0),s=(1.2,.07,.07));at(o,.72,s=0)
 flash('Clarão',gold,contactT,1.9)
 puffs('Poeira',dust,contactT,12,2.1,.78,.42,flat=True)
 puffs('Lasca',wood,contactT+.01,9,1.9,.34,.34,up=.35,shape='chip')
 puffs('Nuvem',dust,contactT+.10,5,.9,.62,.40,up=.7)
 return socket('Gancho',parts['Hook'],parts['Hook'].location)
def helicopter(parts,duration):
 gold=(1,.77,.16);white=(.80,1,1);dust=(.62,.46,.24)
 for t,z in [(0,1),(.20,1.35),(.40,1.6),(.80,1.55),(1.10,1.15),(duration,1)]:at(root,t,s=z)
 src=socket('Suporte',root,(.95,0,-.35))
 # rotor wash
 for i in range(8):
  t=.16+i*.085;o=solid('Vento '+str(i),white,'ribbon');a=world(root,t);side=(-1)**i
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=a+V((-.6,side*.9,.35)),s=(1.3,.05,.05));at(o,t+.18,p=a+V((-2.0,side*1.3,.2)),s=(.7,.02,.02));at(o,t+.2,s=0)
 for i in range(6):
  t=.45+i*.05;a=world(src,t);b=hit+V((-.35,((i*37)%5-2)*.3,((i*23)%5-2)*.24));R=rot_to(b-a)
  for k,(c,w,ln) in enumerate([(gold,.20,1.1),(white,.09,.7)]):
   o=solid('Raio '+str(i)+'·'+str(k),c,'ribbon');lift=V((0,0,.16*k))
   at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=a+lift,r=R,s=(ln*.5,w,w));at(o,t+.045,p=a.lerp(b,.5)+lift,r=R,s=(ln,w,w));at(o,t+.09,p=b+lift,r=R,s=(ln*.6,w,w));at(o,t+.11,s=0)
  flash('Estalo '+str(i),gold,t+.09,1.25 if i==0 else .95,at_=b+V((.15,0,0)))
  if i%2==0:puffs('Faísca '+str(i),white if i%4 else gold,t+.09,5,1.4,.42,.24,shape='dart',at_=b)
 puffs('Poeira',dust,.62,7,1.3,.6,.45,up=.6)
 return src
def satellite(parts,duration):
 cyan=(.02,.62,.95);white=(.80,1,1)
 for t,z in [(0,1),(.20,1.45),(.40,1.75),(.90,1.65),(1.08,1.2),(duration,1)]:at(root,t,s=z)
 dish=parts['Dish'];src=socket('Antena',dish,dish.location+V((.3,0,.01)))
 for i in range(5):
  light=solid('Segmento ciano '+str(i),cyan,'box',root);light.location=(.30,.46-i*.23,.34)
  at(light,0,s=0);at(light,.05+i*.04,s=(.14,.12,.12));at(light,.09+i*.04,s=(.09,.08,.08));at(light,.80,s=(.09,.08,.08));at(light,.86+i*.03,s=0)
 orb=solid('Carga',white,'puff',root);halo=solid('Halo',cyan,'puff',root)
 for o,m in ((orb,.62),(halo,.92)):
  for t,z in [(0,0),(.16,0),(.30,.28),(.34,.18),(.44,.52),(.48,.36),(.53,.75),(.76,.55),(.86,0)]:
   scene.frame_set(1+round(max(t,.02)*60));at(o,t,p=root.matrix_world.inverted()@(src.matrix_world.translation+V((.12 if m==1 else .02,0,0))),s=(z*m*(.8 if m>1 else 1),z*m,z*m))
 def beam(name,color,w,start,end,lift=0):
  o=solid(name,color,'tube');at(o,0,s=0);at(o,start-.017,s=0)
  for fr in range(round(start*60),round(end*60)+1,3):
   t=fr/60;a=world(src,t);head=norm((t-start)/.05);tail=norm((t-end+.07)/.07)
   b=a.lerp(hit+V((-.4,0,0)),head);a=a.lerp(b,tail*.8);v=b-a;k=w*(1+.22*sin(t*75))*(1-tail*.6)
   o.location=(a+b)/2+V((0,0,lift));o.rotation_euler=v.to_track_quat('X','Z').to_euler() if v.length>.01 else (0,0,0)
   o.scale=(max(.001,v.length),k,k)
   for path in ('location','rotation_euler','scale'):mark(o,path,t)
  at(o,end+.017,s=0)
 beam('Foco',cyan,.04,.36,.50)
 beam('Pulso externo',cyan,.30,.50,.80);beam('Pulso núcleo',white,.13,.50,.80,.30)
 flash('Clarão frio',white,.54,2.1);flash('Clarão 2',cyan,.68,1.5)
 puffs('Cristal',cyan,.55,10,2.2,.55,.38,shape='dart')
 puffs('Caco',white,.66,7,1.6,.40,.34,shape='dart')
 puffs('Anel',cyan,.56,10,1.7,.30,.26)
 return src
MOUTH={}
gold=(1,.77,.16);dust=(.62,.46,.24);white=(.80,1,1);fire=(1,.19,.025);smoke=(.27,.26,.30);cyan=(.02,.62,.95);stone=(.45,.42,.37)
def rays(tag,color,t,count,reach,width):
 for i in range(count):
  a=2*pi*(i+.5)/count;o=solid(tag+str(i),color,'ribbon');b=hit+V((-.55,cos(a)*reach,sin(a)*reach*.8));R=rot_to(b-hit)
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=hit+(b-hit)*.2+V((-.4,0,0)),r=R,s=(reach*.4,width,width));at(o,t+.07,p=hit.lerp(b,.75),r=R,s=(reach*.9,width,width));at(o,t+.18,p=b,r=R,s=(reach*.3,width*.3,width*.3));at(o,t+.197,s=0)
  o['contact_layer']=True
def tagged(dest,fn):
 before=set(scene.objects);fn()
 for o in set(scene.objects)-before:o['destination']=dest
def lob(o,i,release,contactT,arc,grow,spin,duration,back=True):
 # o is keyed in the root frame; compensate the root so it lands on the facade of destination i
 scene.frame_set(1);p=o.location.copy();s=o.scale.copy();r=o.rotation_euler.copy()
 o['destination']=i+1;at(o,0,p=p,s=s,r=(0,0,0));at(o,release,p=p,s=s,r=(0,0,0))
 scene.frame_set(1+round(release*60));a=o.matrix_world.translation.copy();b=hit+V((-.45,0,0));z0=root.scale.z
 for u in (.15,.35,.55,.75,.9,1):
  tt=release+(contactT-release)*u;scene.frame_set(1+round(tt*60))
  dest=a.lerp(b,u)+V((0,0,4*u*(1-u)*arc));k=(1+(grow-1)*min(1,u*3))*z0/root.scale.z
  at(o,tt,p=root.matrix_world.inverted()@dest,s=s*k,r=(spin*u*.6,spin*u,spin*u*.4))
 at(o,contactT+.06,s=s*k*1.15);at(o,contactT+.12,s=0)
 if back:at(o,duration-.14,p=p,s=0,r=(0,0,0));at(o,duration,p=p,s=s,r=(0,0,0))
def mouth_of(loads,t):
 scene.frame_set(1+round(t*60));return max(o.matrix_world.translation.x for o in loads)-root.matrix_world.translation.x+.25
def plane(parts,duration):
 metal_=(.24,.40,.49);cols=[(.80,.04,.03),(.02,.22,.85),(1,.55,.02)]
 for t,z in [(0,1),(.20,1.3),(.34,1.7),(1.15,1.65),(1.45,1.2),(duration,1)]:at(root,t,s=z)
 for side in (-1,1):
  door=solid('Porta ventral '+str(side),metal_,'box',root);door.location=(.03,side*.2,-.30);door.scale=(.8,.22,.07)
  at(door,0,s=0);at(door,.12,s=0);at(door,.18,s=(.8,.22,.07))
  swing(door,[(0,(0,0,0)),(.22,(0,0,0)),(.34,(side*105,0,0)),(1.0,(side*105,0,0)),(1.2,(0,0,0))]);at(door,1.24,s=(.8,.22,.07));at(door,1.30,s=0)
 loads=[]
 for i,c in enumerate(cols):
  o=solid('Carga '+str(i),c,'box',root);o.location=(.22-i*.22,0,-.30);o.scale=(.40,.40,.40);loads.append(o)
  at(o,0,s=0);at(o,.30,s=0);at(o,.36,s=(.40,.40,.40))
 for i,o in enumerate(loads):
  release=.38+i*.11;end=.72+i*.12;scene.frame_set(1+round(release*60));a=o.matrix_world.translation.copy()
  lob(o,i,release,end,.35,1.55,200,duration,back=False)
  def fall(i=i,release=release,end=end,a=a,c=cols[i]):
   b=hit+V((-.45,0,0))
   for k in range(3):
    u=.3+k*.22;t=release+(end-release)*u;q=a.lerp(b,u-.08)+V((0,0,4*u*(1-u)*.35))
    s_=solid('Rastro '+str(i)+str(k),c,'ribbon');R=rot_to(b-a)
    at(s_,0,s=0);at(s_,t-.017,s=0);at(s_,t,p=q,r=R,s=(.9,.11,.11));at(s_,t+.13,s=(.4,.04,.04));at(s_,t+.147,s=0)
   flash('Clarão '+str(i),gold,end,1.7)
   rays('Estrela '+str(i)+'·',c,end,7,1.9,.20)
   puffs('Poeira '+str(i),dust,end+.03,5,1.6,.60,.36,flat=True)
  tagged(i+1,fall)
 return mouth_of(loads,.36)
def cargoship(parts,duration):
 metal_=(.24,.40,.49)
 for t,z in [(0,1),(.20,1.35),(.34,1.55),(1.25,1.5),(1.50,1.15),(duration,1)]:at(root,t,s=z)
 loads=[parts[n] for n in sorted(parts) if n.startswith('Load')]
 for i,o in enumerate(loads):
  release=.34+i*.12;end=.76+i*.12;scene.frame_set(1);p=o.location.copy();rest=o.scale.copy()
  latch=solid('Trava do convés '+str(i),metal_,'box',root);latch.location=p+V((.0,-.22,.0));latch.scale=(.16,.06,.22)
  at(latch,0,s=0);at(latch,.10,s=0);at(latch,.14,s=(.16,.06,.22));swing(latch,[(0,(0,0,0)),(release-.12,(0,0,0)),(release-.02,(100,0,0)),(1.20,(100,0,0)),(1.40,(0,0,0))]);at(latch,1.45,s=(.16,.06,.22));at(latch,1.52,s=0)
  at(o,release-.10,p=p,s=rest);at(o,release-.04,p=p+V((0,0,.18)),s=rest*1.12)
  lob(o,i,release,end,1.15,2.1,300,duration)
  def hitfx(i=i,end=end):
   flash('Clarão '+str(i),gold,end,1.6)
   puffs('Poeira '+str(i),dust,end,9,2.0,.70,.40,flat=True)
   puffs('Lasca '+str(i),metal_,end+.01,6,1.8,.34,.32,up=.5,shape='chip')
  tagged(i+1,hitfx)
 return mouth_of(loads,.30)
def skyscraper(parts,duration):
 glass=(.05,.30,.75);frame=(.80,.86,.92)
 for t,z in [(0,1),(.18,1.25),(.32,1.55),(1.20,1.5),(1.45,1.15),(duration,1)]:at(root,t,s=z)
 crown=parts['Crown'];pieces=[crown]
 for i in range(2):
  side=1 if i else -1
  o=solid('Placa de fachada '+str(i),glass,'box',root);o.location=(.10,side*.24,.30);o.scale=(.10,.38,.66)
  for k,(dy,dz,sy,sz) in enumerate([(0,.16,.40,.09),(0,-.16,.40,.09)]):
   f=solid('Moldura '+str(i)+str(k),frame,'box',o);f.location=(0,dy/.38*1.0,dz/.66*1.0);f.scale=(1.2,sy/.38,sz/.66)
  at(o,0,s=0);at(o,.14,s=0);pieces.append(o)
 scene.frame_set(1);cp=crown.location.copy();cs=crown.scale.copy()
 at(crown,.16,p=cp,s=cs);at(crown,.30,p=cp+V((0,0,.55)),s=cs*1.1)
 for i in range(2):
  o=pieces[i+1];side=1 if i else -1;p=V((.10,side*.24,.30))
  at(o,.18,p=p,s=(.10,.38,.66));at(o,.32,p=p+V((.15,side*.62,.12)),r=(side*18,0,side*25),s=(.11,.42,.72))
 for i,o in enumerate(pieces):
  release=.40+i*.10;end=.73+i*.12
  if i:
   scene.frame_set(1+round(release*60));p=o.location.copy();s=o.scale.copy();o['destination']=i+1
   scene.frame_set(1+round(release*60));a=o.matrix_world.translation.copy();b=hit+V((-.45,0,0))
   for u in (0,.2,.45,.7,.9,1):
    tt=release+(end-release)*u;scene.frame_set(1+round(tt*60));d=a.lerp(b,u)+V((0,0,4*u*(1-u)*.95))
    at(o,tt,p=root.matrix_world.inverted()@d,s=s*(1+.45*min(1,u*3)),r=(u*200,u*320,u*90))
   at(o,end+.10,s=0)
  else:
   scene.frame_set(1+round(release*60));o['destination']=1;a=o.matrix_world.translation.copy();b=hit+V((-.45,0,0));p=o.location.copy();s=o.scale.copy()
   for u in (0,.2,.45,.7,.9,1):
    tt=release+(end-release)*u;scene.frame_set(1+round(tt*60));d=a.lerp(b,u)+V((0,0,4*u*(1-u)*.95))
    at(o,tt,p=root.matrix_world.inverted()@d,s=s*(1+.45*min(1,u*3)),r=(u*140,u*220,0))
   at(o,end+.06,s=s*1.6);at(o,end+.12,s=0);at(o,duration-.16,p=cp+V((0,0,.6)),s=0,r=(0,0,0));at(o,duration-.08,p=cp+V((0,0,.25)),s=cs,r=(0,0,0));at(o,duration,p=cp,s=cs)
  def hitfx(i=i,end=end):
   flash('Clarão '+str(i),gold,end,1.5)
   puffs('Poeira '+str(i),dust,end,8,2.0,.72,.42,flat=True)
   puffs('Pedra '+str(i),stone,end+.01,6,1.8,.36,.34,up=.45,shape='chip')
  tagged(i+1,hitfx)
 scene.frame_set(1+round(.3*60));return max(o.matrix_world.translation.x for o in pieces)-root.matrix_world.translation.x+.25
def jet(parts,duration):
 for t,z in [(0,1),(.14,1.3),(.24,1.65),(.66,1.6),(.90,1.15),(duration,1)]:at(root,t,s=z)
 src=socket('Asa',root,(.75,0,-.12))
 for side in (-1,1):
  for i in range(9):
   t=.10+i*.065;scene.frame_set(1+round(t*60));a=root.matrix_world@V((-1.0,side*.45,0));scene.frame_set(1+round(max(0,t-.05)*60));b=root.matrix_world@V((-1.0,side*.45,0));d=a-b
   o=solid('Rastro '+str(side)+str(i),cyan,'ribbon');R=rot_to(d if d.length>.01 else V((1,0,0)))
   at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=a,r=R,s=(1.5,.15,.15));at(o,t+.15,s=(.8,.05,.05));at(o,t+.167,s=0)
 for i in range(6):
  t=.30+i*.05;a=world(src,t);side=(-1)**i;a=a+V((0,side*.55,0));b=hit+V((-.35,side*.45+((i*29)%3-1)*.15,((i*17)%5-2)*.22));R=rot_to(b-a)
  for k,(c,w,ln) in enumerate([(gold,.22,1.3),(white,.09,.8)]):
   o=solid('Raio '+str(i)+'·'+str(k),c,'ribbon');lift=V((0,0,.18*k))
   at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=a+lift,r=R,s=(ln*.5,w,w));at(o,t+.04,p=a.lerp(b,.5)+lift,r=R,s=(ln,w,w));at(o,t+.08,p=b+lift,r=R,s=(ln*.6,w,w));at(o,t+.097,s=0)
  flash('Estalo '+str(i),gold,t+.08,1.3 if i==2 else .95,at_=b+V((.15,0,0)))
 puffs('Faísca',gold,.44,8,1.9,.45,.28,shape='dart')
 puffs('Poeira',dust,.50,8,1.5,.62,.45,up=.6)
 return src
def rocket(parts,duration):
 for t,z in [(0,1),(.18,1.35),(.42,1.7),(.62,1.7)]:at(root,t,s=z)
 at(root,.65,s=0);at(root,1.20,s=0);at(root,1.30,s=1.25);at(root,duration,s=1)
 src=socket('Motor',root,(0,0,-1.34))
 for i in range(20):
  t=.06+i*.028;p=world(src,t);d=src.matrix_world.to_quaternion()@V((0,0,-1));R=rot_to(d);k=.6+.6*min(1,i/8)
  o=solid('Exaustão '+str(i),gold if i%2 else fire,'dart')
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=p+d*.25,r=R,s=(.9*k,.36*k,.36*k));at(o,t+.10,p=p+d*.9,r=R,s=(.7*k,.16*k,.16*k));at(o,t+.117,s=0)
  if i%2==0:
   s_=solid('Fumaça '+str(i),(.72,.75,.80),'puff')
   at(s_,0,s=0);at(s_,t+.02,s=0);at(s_,t+.04,p=p+d*.7,s=(.30,)*3);at(s_,t+.25,p=p+d*1.1+V((0,0,.12)),s=(.62,)*3);at(s_,t+.55,p=p+d*1.2+V((0,0,.45)),s=(.05,)*3);at(s_,t+.567,s=0)
 flash('Clarão',gold,.62,2.3);flash('Clarão 2',fire,.68,1.7)
 puffs('Fogo',fire,.63,9,2.0,1.0,.36,up=.2);puffs('Brasa',gold,.65,9,2.8,.45,.34,shape='dart')
 puffs('Nuvem',smoke,.76,7,1.5,.85,.50,up=1.0)
 return src
def blackhole(parts,duration):
 violet=(.44,.12,.85);pink=(.85,.35,1);dark=(.015,.008,.03)
 for t,z in [(0,1),(.14,.8),(.34,1.6),(.55,1.55),(1.05,1.5),(1.30,.5),(1.42,0),(1.47,0),(duration,1)]:at(root,t,s=z)
 src=socket('Anel',parts['Ring'],parts['Ring'].location)
 # swirl arms turning around the core
 for i in range(8):
  o=solid('Braço '+str(i),pink if i%2 else violet,'ribbon')
  at(o,0,s=0);at(o,.12,s=0)
  for fr in range(9,80,4):
   t=fr/60;p=world(src,t);u=(t-.15)/1.15;rad=(2.4-1.3*((t*2.4+i*.13)%1))*min(1,u*5)*max(0,1-max(0,u-.85)*6);a=i*pi/4+t*9
   q=p+V((cos(a)*rad*.55,sin(a)*rad,sin(a+.9)*rad*.5));tang=V((-sin(a)*.55,cos(a),cos(a+.9)*.5))
   o.location=q;o.rotation_euler=tang.to_track_quat('X','Z').to_euler();o.scale=(max(.001,rad*.9),.12*min(1,rad),.12*min(1,rad))
   for path in ('location','rotation_euler','scale'):mark(o,path,t)
  at(o,1.34,s=0)
 for i in range(24):
  t=.16+i*.040;end=t+.34;phase=i*2.4;o=solid('Caco '+str(i),stone if i%3==0 else (violet if i%3==1 else dark),'chip')
  at(o,0,s=0);at(o,max(0,t-.017),s=0)
  for k in range(6):
   u=k/5;tt=t+(end-t)*u;p=world(src,tt);a=phase+u*3.6;r=(1-u)**.8*3.0
   at(o,tt,p=p+V((cos(a)*r*.6,sin(a)*r,.5*sin(a+.7)*r)),r=(u*200,phase*34,u*260),s=V((.42,.30,.26))*(1-u*.8))
  at(o,end+.017,s=0);o['contact_layer']=True
 flash('Implosão',violet,.55,2.6);flash('Pulso',pink,.86,2.0);flash('Fim',pink,1.30,1.6,at_=hit+V((-.3,0,0)))
 puffs('Poeira',dust,.57,7,1.5,.55,.4,flat=True)
 return src
dust=(.62,.46,.24);white=(.80,1,1)
def grow(keys):
 for t,z in keys:at(root,t,s=z)
def trail(tag,colors,t0,t1,n,size,off=(0,0,0),life=.22):
 for i in range(n):
  t=t0+(t1-t0)*i/n;a=world(root,max(0,t-.04));b=world(root,t);d=a-b
  o=solid(tag+' '+str(i),colors[i%len(colors)],'puff')
  p=b+V(off)+(d.normalized()*.5 if d.length>.01 else V((-.5,0,0)))
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=p,s=(size*.7,)*3);at(o,t+life*.45,p=p+V((-.1,0,.18)),s=(size,)*3);at(o,t+life,p=p+V((-.2,0,.45)),s=(size*.15,)*3);at(o,t+life+.017,s=0)
def barrel(parts,duration):
 grow([(0,1),(.14,1.15),(.30,1.35),(.50,1.35)])
 at(root,.52,s=0);at(root,1.12,s=0);at(root,1.24,s=1.25);at(root,duration,s=1)
 trail('Pavio',[gold,fire],.12,.50,9,.30,(0,0,.35))
 flash('Clarão',gold,.50,2.4);flash('Clarão 2',fire,.56,1.9)
 puffs('Fogo',fire,.51,9,2.0,.95,.36,up=.2);puffs('Aro',metal,.52,6,2.6,.45,.42,up=.3,shape='ribbon');puffs('Ripa',(.45,.22,.07),.52,8,2.8,.42,.42,up=.5,shape='box')
 puffs('Nuvem',smoke,.66,7,1.5,.80,.50,up=1.1)
def train(parts,duration):
 grow([(0,1),(.16,1.45),(.36,1.9),(.75,1.85),(1.0,1.35),(duration,1)])
 trail('Vapor',[white,(.72,.75,.80)],.14,.55,13,.50,(0,0,.55),.34)
 for i in range(8):
  t=.20+i*.045;a=world(root,t);o=solid('Trilho '+str(i),gold,'ribbon');side=(-1)**i*.42
  at(o,0,s=0);at(o,t-.017,s=0);at(o,t,p=a+V((-.9,side,-.75)),s=(.9,.09,.09));at(o,t+.14,s=(.4,.03,.03));at(o,t+.157,s=0)
 flash('Clarão',gold,.55,2.3)
 puffs('Poeira',dust,.56,10,2.0,.78,.45,flat=True);puffs('Destroço',stone,.56,8,2.3,.38,.40,up=.6,shape='chip');puffs('Faísca',gold,.55,8,2.5,.42,.28,shape='dart')
def meteor(parts,duration):
 grow([(0,1),(.18,1.15),(.34,1.45),(.55,1.45)])
 at(root,.58,s=0);at(root,1.15,s=0);at(root,1.27,s=1.25);at(root,duration,s=1)
 trail('Chama',[fire,gold,fire],.10,.55,18,.62,(0,0,0),.24)
 trail('Fumaça',[smoke],.20,.55,7,.50,(-.35,0,.15),.45)
 flash('Clarão',gold,.55,2.6);flash('Clarão 2',fire,.62,2.0)
 puffs('Cratera',fire,.56,9,1.9,.85,.36,flat=True);puffs('Rocha',(.20,.13,.11),.56,9,2.7,.48,.45,up=.7,shape='chip');puffs('Brasa',gold,.58,8,2.8,.40,.34,shape='dart')
 puffs('Nuvem',smoke,.70,6,1.4,.82,.50,up=1.0)
def cow(parts,duration):
 for t,sc in [(0,(1,1,1)),(.14,(1.7,1.7,1.05)),(.26,(1.45,1.45,2.0)),(.40,(1.75,1.75,1.75)),(.57,(1.6,1.6,2.1)),(.62,(2.25,2.25,1.1)),(.72,(1.6,1.6,2.0)),(.88,(1.85,1.85,1.45)),(1.0,(1.55,1.55,1.6)),(duration,(1,1,1))]:at(root,t,s=sc)
 trail('Salto',[white],.16,.56,8,.34,(0,0,-.5))
 flash('Clarão',white,.60,2.0)
 puffs('Anel',dust,.61,12,2.6,.70,.45,flat=True);puffs('Leite',white,.61,9,2.2,.40,.40,up=.7);puffs('Feno',gold,.63,8,2.4,.40,.42,up=.9,shape='ribbon')
 puffs('Poeira 2',dust,.89,6,1.3,.45,.30,flat=True)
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
 'Shark':[(.14,(-2.55,.10,1.30),(-10,-26,-24)),(.24,(-1.95,.10,2.60),(-6,-48,-8)),(.38,(-.40,0,4.25),(0,-12,0)),(.49,(.80,0,3.55),(0,34,0)),(.57,(1.60,0,1.80),(0,22,0)),(.63,(1.66,0,1.74),(14,26,9)),(.69,(1.58,0,1.80),(-14,18,-9)),(.76,(1.50,0,1.90),(8,12,5)),(.94,(.10,.45,3.05),(30,-24,100)),(1.10,(-1.55,.20,2.20),(10,-6,200))],
 'BabyDragon':[(.13,(-2.20,0,2.05),(0,16,0)),(.26,(-1.95,0,3.05),(0,-22,0)),(.34,(-1.55,0,2.90),(0,18,0)),(.44,(-1.80,0,2.95),(0,8,0)),(.54,(-1.66,0,2.86),(0,14,3)),(.64,(-1.84,0,2.96),(0,6,-3)),(.74,(-1.68,0,2.87),(0,13,3)),(.86,(-1.84,0,2.95),(0,8,-2)),(.97,(-1.85,0,2.90),(0,-8,0)),(1.20,(-2.0,0,2.20),(0,5,0))],
 'Plane':[(.20,(-1.6,0,2.9),(-12,-14,8)),(.36,(-.9,0,3.8),(0,-6,0)),(.62,(.3,0,3.9),(0,0,0)),(.95,(1.4,0,3.8),(0,4,0)),(1.25,(1.6,1.0,4.0),(34,-8,100)),(1.50,(-1.2,.8,2.8),(20,0,260))],
 'Crane':[],
 'Helicopter':[(.14,(-2.20,0,2.30),(6,-10,-8)),(.30,(-1.85,0,3.10),(-10,14,6)),(.45,(-1.15,-.3,2.95),(-12,22,8)),(.60,(-.95,-.1,2.85),(0,18,0)),(.80,(-.55,.15,3.05),(10,8,14)),(1.05,(.0,.8,3.3),(30,-12,110))],
 'Satellite':[(.20,(-2.0,0,2.60),(0,-4,10)),(.38,(-1.75,0,3.30),(2,18,0)),(.48,(-1.70,0,3.36),(4,24,0)),(.55,(-2.00,0,3.46),(4,14,0)),(.66,(-1.82,0,3.34),(4,20,0)),(.90,(-1.85,0,3.20),(2,14,0))],
 'CargoShip':[(.18,(-2.0,0,2.3),(-20,6,20)),(.32,(-1.6,0,2.8),(24,-10,6)),(.46,(-1.6,0,2.75),(-14,8,6)),(.60,(-1.6,0,2.8),(18,-8,6)),(.74,(-1.6,0,2.75),(-12,6,6)),(1.10,(-1.7,0,2.6),(6,2,6))],
 'Skyscraper':[(.16,(-2.2,0,1.9),(0,-16,0)),(.34,(-1.6,0,2.7),(0,18,0)),(.55,(-1.75,0,2.7),(0,10,6)),(.75,(-1.68,0,2.65),(0,14,-6)),(1.20,(-1.9,0,2.4),(0,0,0))],
 'Jet':[(.17,(-2.17,-.48,1.97),(-38,6,-19)),(.35,(-.70,-.79,1.43),(-17,12,9)),(.62,(2.15,-.38,1.46),(12,-4,14)),(.85,(3.19,.72,2.89),(41,-27,83))],
 'Rocket':[(.20,(-2.01,0,1.92),(0,72,0)),(.42,(-.75,-.13,2.21),(0,88,3)),(.62,(1.83,0,1.65),(0,94,0)),(.78,(1.86,0,1.60),(0,94,0))],
 'Barrel':[(.14,(-2.35,0,2.3),(0,-25,0)),(.30,(.2,0,3.9),(0,110,0)),(.50,(2.7,0,1.7),(0,290,0))],
 'Train':[(.16,(-2.9,0,1.5),(0,-6,0)),(.36,(-.6,0,1.35),(0,0,0)),(.55,(2.1,0,1.35),(0,0,0)),(.68,(1.6,0,1.9),(0,-22,0)),(.86,(1.2,0,1.6),(0,0,0)),(1.15,(-.6,.8,2.5),(0,0,130))],
 'Meteor':[(.18,(-2.4,0,3.4),(0,40,0)),(.34,(-.7,0,4.8),(60,110,20)),(.55,(2.6,0,1.55),(150,300,60))],
 'Cow':[(.14,(-2.2,0,1.3),(0,-8,0)),(.36,(0,0,4.7),(0,-30,0)),(.60,(2.5,0,1.6),(0,32,0)),(.73,(2.2,0,2.6),(0,-14,0)),(.88,(2.3,0,1.75),(0,0,0)),(1.15,(0,.6,2.9),(14,0,130))],
 'MiniBlackHole':[(.22,(-1.99,0,1.76),(14,0,13)),(.52,(2.83,0,1.61),(24,0,-7)),(1.04,(2.88,0,1.60),(17,0,5))]}
 at(root,0,*home);at(root,duration,*home)
 for t,p,r in poses[key]:at(root,t,p,r)
 if key=='BabyDragon':
  for t,z in [(0,1),(.13,.94),(.26,1.55),(.36,1.70),(.95,1.62),(1.20,1.15),(duration,1)]:at(root,t,s=z)
 if key=='Shark':
  # cartoon growth during the lunge so the bite reads from the game camera
  for t,z in [(0,1),(.14,.92),(.38,1.55),(.49,1.85),(.57,1.9),(.76,1.75),(.94,1.3),(1.10,1.05),(duration,1)]:at(root,t,s=z)
 for g,axis,seq in [('Cap',2,[(0,0),(.04,6),(.12,-132),(.19,-100),(.25,-118),(.33,-112),(.82,-115),(.95,8),(1.01,-4),(1.10,0)]),('Tail',2,[(0,0),(.07,34),(.14,-42),(.21,38),(.30,-28),(.40,20),(.52,-10),(.62,30),(.69,-30),(.78,16),(.94,-22),(1.10,14),(1.25,0)]),('Jaw',1,[(0,0),(.20,8),(.34,44),(.50,58),(.555,62),(.585,-6),(.66,14),(.72,-3),(.88,0),(duration,0)] if key=='Shark' else [(0,0),(.20,6),(.31,52),(.44,44),(.58,50),(.72,44),(.90,48),(1.02,0),(1.10,8),(1.18,0)]),('Rotor',2,[(0,0),(.2,180),(.78,2040),(duration,3410)]),('Dish',1,[(0,0),(.24,23),(.55,15),(duration,0)]),('Boom',2,[(0,-15),(.26,9),(.47,0),(duration,-15)]),('Hook',1,[(0,0),(.26,9),(.47,-17),(.53,-28),(.68,9),(duration,0)]),('Ring',2,[(0,0),(.22,110),(.52,290),(1.04,700),(duration,870)])]:
  if g in parts:
   for t,deg in seq:
    a=[0,0,0];a[axis]=deg;at(parts[g],t,r=a)
 for g,o in parts.items():
  if g.startswith(('Wing','Panel','Fin')):
   sign=1 if o.location.y>0 else -1
   for t,a in ([(0,0),(.10,-28),(.22,55),(.33,-30),(.45,42),(.57,-28),(.69,40),(.81,-28),(.93,40),(1.07,-24),(1.22,28),(1.38,-10),(duration,0)] if g.startswith('Wing') else [(0,0),(.24+(0.06 if sign<0 else 0),38),(.62,32),(duration,0)]):at(o,t,r=(a*sign,0,0))
 if 'Chest' in parts:
  for t,s in [(0,1),(.26,1.38),(.36,.94),(.55,1.10),(.75,.96),(.95,1.06),(duration,1)]:at(parts['Chest'],t,s=s)
 if key=='Hydrant':
  src=hydrant(parts,duration)
 elif key=='BabyDragon':
  src=dragon(parts)
 elif key=='Shark':
  src=shark(parts)
 elif key=='Crane':
  src=crane(parts,duration)
 elif key=='Helicopter':
  src=helicopter(parts,duration)
 elif key=='Satellite':
  src=satellite(parts,duration)
 elif key in ('Barrel','Train','Meteor','Cow'):
  {'Barrel':barrel,'Train':train,'Meteor':meteor,'Cow':cow}[key](parts,duration);src=socket(em,root,(0,0,0))
 elif key=='Jet':
  src=jet(parts,duration)
 elif key=='Plane':
  extra=plane(parts,duration);src=socket(em,root,(0,0,-.3))
 elif key=='CargoShip':
  extra=cargoship(parts,duration);src=socket(em,root,(0,0,.4))
 elif key=='Skyscraper':
  extra=skyscraper(parts,duration);src=socket(em,root,(0,0,.4))
 elif key=='Rocket':
  src=rocket(parts,duration)
 else:
  src=blackhole(parts,duration)
 if key in ('Plane','CargoShip','Skyscraper'):MOUTH[key]=round(extra,3)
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
 if ID=='Shark':nodes.sort(key=lambda n:0 if n['name'].startswith('Dente') else 1 if n['name'].startswith(('Arco','Estouro')) else 2)
 if ID=='BabyDragon':nodes.sort(key=lambda n:0 if n['name'].startswith('Sopro') else 1 if n['name'].startswith(('Clarão','Chama · 0')) else 2)
 if ID in ('Crane','Helicopter','Satellite'):nodes.sort(key=lambda n:0 if n['name'].startswith(('Caixote','Ripa','Raio','Pulso','Carga','Halo')) else 1 if n['name'].startswith(('Clarão','Estalo 0','Poeira','Cristal')) else 2)
 if ID in ('Plane','CargoShip','Skyscraper','Jet','Rocket','MiniBlackHole'):nodes.sort(key=lambda n:0 if n['name'].startswith(('Carga','Trava','Porta','Placa','Moldura','Raio','Exaustão','Braço')) else 1 if n['name'].startswith(('Clarão','Estalo 2','Implosão')) else 2)
 if ID=='Hydrant':nodes.sort(key=lambda n:0 if 'ondulada' in n['name'] else 1 if n['name'].startswith(('Boca','Espuma','Respingo · 0')) else 2)
 if ID in ('Barrel','Train','Meteor','Cow'):nodes.sort(key=lambda n:0 if n['actor'] else 1 if n['name'].startswith(('Clarão','Fogo','Cratera','Anel','Poeira')) else 2)
 data={'id':ID,'source':clips[ID][6],'endFrame':scene.frame_end-1,'impact':contact,'socket':em,'root':rootpath,'meshes':meshes,'nodes':nodes}
 if ID in MOUTH:data['mouth']=MOUTH[ID]
 if ID=='Rocket':data['lunge']=round(world(root,.62).x+2.05,3);data['mouth']=round(world(src,.45).x-world(root,.45).x,3)
 if ID=='MiniBlackHole':data['lunge']=round(world(root,.56).x+2.05,3);data['mouth']=0.0
 if ID in ('Barrel','Train','Meteor','Cow'):data['lunge']=round(world(root,clips[ID][1]).x+2.05,3)
 t={'Jet':.36,'Hydrant':.30,'BabyDragon':.50,'Shark':.57,'Crane':.72,'Helicopter':.55,'Satellite':.62}.get(ID)
 if t:
  if ID in ('Shark','Crane'):data['lunge']=round(world(root,t).x+2.05,3)
  else:data['mouth']=round(world(src,t).x-world(root,t).x,3)
 path=D/'Studio';path.mkdir(exist_ok=True)
 (path/(ID+'.txt')).write_text(json.dumps(data,separators=(',',':'),ensure_ascii=False),'utf8')
for k in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else clips):build(k)

