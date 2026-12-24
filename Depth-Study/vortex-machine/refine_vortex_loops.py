import bpy, math, sys, json
from pathlib import Path
from mathutils import Vector, Matrix
root=Path(sys.argv[-2])
mode=sys.argv[-1]
variants={
 'r04d':dict(radial=1.0,vertical=1.0,vortex_shift=0.0,arc_span=1.0,arc_tint=1.30,core=1.08,oblique=38,echo_haze=.52),
 'r04c':dict(radial=1.0,vertical=1.0,vortex_shift=0.0,arc_span=1.0,arc_tint=1.19,core=1.08,oblique=31,echo_haze=.52),
 'r04a':dict(radial=.92,vertical=.89,vortex_shift=.12,arc_span=1.18,arc_tint=1.22,core=1.05,oblique=28,echo_haze=.44),
 'r04b':dict(radial=.85,vertical=.84,vortex_shift=.18,arc_span=1.29,arc_tint=1.48,core=1.11,oblique=38,echo_haze=.51),
}
shots=('assembled-front','assembled-oblique','assembled-emitter-front','rear','side','top')
camera_names=('A | Frente do duto','B | Três quartos','C | Frente do emissor','D | Traseira','E | Lateral','F | Topo')
def compose(name,out,high=False):
 opt=variants[name]
 bpy.ops.wm.open_mainfile(filepath=str(root/'v03'/'Maquina_Vortice_Editavel.blend'))
 s=bpy.context.scene
 atmosphere=next(c for c in s.collection.children if c.name.startswith('01-03 |'))
 if name in {'r04c','r04d'}:
  alt=root/'atmosphere'/'refine'/'Atmosphere.blend'
  assert alt.is_file()
  with bpy.data.libraries.load(str(alt),link=False) as (src,dst):
   dst.collections=[n for n in src.collections if n.startswith('01-03 |')]
  assert len(dst.collections)==1
  new=dst.collections[0]
  # Rename the prior parts only long enough to keep the new modular names intact.
  oldparts=[o for o in atmosphere.all_objects if o.type=='MESH' and o.name.startswith(('01.','02.'))]
  for ob in oldparts:bpy.data.objects.remove(ob,do_unlink=True)
  cage=next(o for o in s.objects if o.type=='LATTICE')
  count=0
  for ob in list(new.all_objects):
   if ob.type=='MESH' and ob.name.startswith(('01.','02.')):
    cf=ob.matrix_world.copy()
    atmosphere.objects.link(ob)
    for c in list(ob.users_collection):
     if c!=atmosphere:c.objects.unlink(ob)
    if ob.name.endswith('.001'):ob.name=ob.name[:-4]
    ob.matrix_world=cf
    x=ob.modifiers.new('Ajuste medido da silhueta','LATTICE');x.object=cage
    count+=1
  assert count==17,count
 for o in atmosphere.all_objects:
  if o.type!='MESH' or not o.name.startswith(('01.','02.')):continue
  # Compress the funnel from the nozzle, with a gentle bend toward the upper lip.
  anchor=5.24
  t=Matrix.Translation(Vector((0,0,anchor)))@Matrix.Diagonal((opt['radial'],opt['radial'],opt['vertical'],1.0))@Matrix.Translation(Vector((0,0,-anchor)))
  o.matrix_world=t@o.matrix_world
  if o.name.startswith(('01.','02.')):
   m=o.matrix_world.copy()
   # Shear in world coordinates only above the throat to keep the tip seated.
   sh=Matrix.Identity(4);sh[0][2]=opt['vortex_shift']/3;sh[0][3]=-anchor*sh[0][2]
   o.matrix_world=sh@m
 # Emphasise the layered turquoise ripples visible in the ref using the same four sockets.
 qa=json.loads((root/'emitters'/'emitter_duct_QA.json').read_text(encoding='utf-8-sig'))['decorative_outlets']
 ripple=next(c for c in s.collection.children if c.name.startswith('02b |'))
 assert len(ripple.objects)==12
 for o in ripple.objects:
  j,k=map(int,o.name.split()[1].split('.'))
  start=Vector(qa[j-1]['position']);axis=Vector(qa[j-1]['axis']).normalized()
  dist=((.43,.85,1.25) if name in {"r04c","r04d"} else (.32,.67,1.0))[k-1]
  o.location=start+axis*dist*opt['arc_span']
  rs=((1.12,.93,.72)[k-1] if name in {"r04c","r04d"} else 1.06);o.scale=(rs,rs,1)
  data=o.data
  assert len(data.vertices)==32
  for v in list(data.vertices)[16:]:
   v.co.x*=.93;v.co.y*=.93
 for mat in bpy.data.materials:
  if mat.name.startswith('Echo mist cyan'):
   mix=next(n for n in mat.node_tree.nodes if n.type=='MIX_SHADER')
   mix.inputs[0].default_value=min(.8,mix.inputs[0].default_value*opt['arc_tint'])
 if name in {'r04c','r04d'}:
  for mat in bpy.data.materials:
   if mat.name.startswith('04 Vidro ciano') and mat.node_tree:
    for n in mat.node_tree.nodes:
     if n.type=='BSDF_PRINCIPLED':n.inputs['Emission Strength'].default_value=.55
  cam=s.objects[camera_names[2]]
  a,e=math.radians(45),math.radians(8 if name=="r04c" else 13)
  direction=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))
  cam.location=Vector((0,0,4.17))+25*direction;cam.rotation_euler=(-direction).to_track_quat('-Z','Y').to_euler()
 # Existing core stays in its shell. Only increase the crystal itself, centred at the orb's origin.
 core=next(c for c in s.collection.children if c.name.startswith('05-10 |'))
 for ob in core.all_objects:
  if ob.type=='MESH' and ob.name.startswith('08'):
   pivot=Vector((0,0,2.89))
   ob.matrix_world=Matrix.Translation(pivot)@Matrix.Scale(opt['core'],4)@Matrix.Translation(-pivot)@ob.matrix_world
 # Lock the front and emitter cameras to original azimuths; only calibrate the uncertain mid view.
 camera=s.objects[camera_names[1]]
 a,e=math.radians(opt['oblique']),math.radians(15)
 d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))
 target=Vector((0,0,4.17))
 camera.location=target+25*d;camera.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
 out.mkdir(exist_ok=False)
 if high:
  s.camera=s.objects[camera_names[1]]
  s.render.filepath='//Preview_'
  s.render.resolution_x=s.render.resolution_y=800;s.cycles.samples=24
  bpy.ops.wm.save_as_mainfile(filepath=str(out/'Maquina_Vortice_Editavel.blend'))
 else:
  s.render.resolution_x=s.render.resolution_y=480;s.cycles.samples=10
 for key,cam in zip(shots if high else shots[:3],camera_names):
  s.camera=s.objects[cam];s.render.filepath=str(out/(key+'.png'))
  bpy.ops.render.render(write_still=True)
 (out/'iteration.json').write_text(json.dumps(dict(variant=name,settings=opt,static=high),indent=2),encoding='utf-8')
if mode=='trials':
 for c in variants:compose(c,root/'trials'/c)
elif mode in {'trial-c','trial-d'}:
 choice='r04'+mode[-1]
 compose(choice,root/'trials'/choice)
else:
 assert mode in variants
 compose(mode,root/'v04',True)

