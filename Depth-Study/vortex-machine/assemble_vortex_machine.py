import bpy, bmesh, math, sys, json, re
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[-2]); out=Path(sys.argv[-1]); out.mkdir(exist_ok=False)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
parts=[
 ('12',root/'base'/'Base.blend'),
 ('05-10',root/'core'/'v02'/'Core.blend'),
 ('04,11',root/'emitters'/'Emitters_Pipes.blend'),
 ('01-03',root/'atmosphere'/'Atmosphere.blend')
]
partcollections=[]
for token,path in parts:
 assert path.is_file(),path
 with bpy.data.libraries.load(str(path), link=False) as (source,dest):
  requested=[x for x in source.collections if x.startswith(token+' |')]
  assert len(requested)==1,(path,source.collections)
  dest.collections=requested
 c=dest.collections[0]
 scene.collection.children.link(c)
 partcollections.append(c)
 assert any(x.type=='MESH' for x in c.all_objects),c.name
# Extend each of the four cyan lenses with the detached translucent ripple rings of the ref.
rings=bpy.data.collections.new('02b | Ecos dos quatro emissores');scene.collection.children.link(rings)
frames=root/'emitters'/'emitter_duct_QA.json'
if frames.exists():
 raw=json.loads(frames.read_text(encoding='utf-8-sig'))
else:raw={}
found=[]
def consume(value):
 if isinstance(value, dict):
  pos=next((value[k] for k in ('center','position','origin','location','outlet','lens_center','world_center') if k in value and isinstance(value[k],list) and len(value[k])==3),None)
  normal=next((value[k] for k in ('direction','normal','axis','outward','world_normal') if k in value and isinstance(value[k],list) and len(value[k])==3),None)
  if pos is not None and normal is not None:found.append((Vector(pos),Vector(normal).normalized()))
  else:
   for v in value.values():consume(v)
 elif isinstance(value,list):
  for v in value:consume(v)
consume(raw)
if len(found)!=4:
 found=[(Vector((2.55*math.cos(a),2.55*math.sin(a),5.49)),Vector((.76*math.cos(a),.76*math.sin(a),.65)).normalized())
   for a in (math.radians(45+j*90) for j in range(4))]
def color(h):
 q=[int(h[i:i+2],16)/255 for i in (0,2,4)]
 return tuple(a/12.92 if a<=.04045 else ((a+.055)/1.055)**2.4 for a in q)
def phase_mat(i):
 m=bpy.data.materials.new('Echo mist cyan '+str(i+1));m.use_nodes=True
 nt=m.node_tree; nt.nodes.clear()
 mix=nt.nodes.new('ShaderNodeMixShader');mix.inputs[0].default_value=(.42,.32,.23)[i]
 tr=nt.nodes.new('ShaderNodeBsdfTransparent')
 em=nt.nodes.new('ShaderNodeEmission');em.inputs[0].default_value=(*color(('A2DCE8','97C9DA','82AFC9')[i]),1);em.inputs[1].default_value=.74
 output=nt.nodes.new('ShaderNodeOutputMaterial')
 nt.links.new(tr.outputs[0],mix.inputs[1]);nt.links.new(em.outputs[0],mix.inputs[2]);nt.links.new(mix.outputs[0],output.inputs[0])
 m.diffuse_color=(*color('9AD8DF'),.3)
 return m
mats=[phase_mat(i) for i in range(3)]
for j,(start,axis) in enumerate(found,1):
 assert abs(axis.length-1)<.001
 if axis.x*start.x+axis.y*start.y<0:axis=-axis
 assert axis.z>0, (start,axis)
 for idx,(dist,rad,width) in enumerate(((.32,.43,.066),(.67,.37,.045),(1.00,.28,.030))):
  count=16
  pts=[]
  for radius in (rad,rad-width):
   for k in range(count):
    a=2*math.pi*k/count
    pts.append((math.cos(a)*radius,math.sin(a)*radius,0))
  faces=[(k,(k+1)%count,count+(k+1)%count,count+k) for k in range(count)]
  name=f'Echo {j:02d}.{idx+1:02d}'
  data=bpy.data.meshes.new(name);data.from_pydata(pts,[],faces);data.materials.append(mats[idx]);data.update()
  ob=bpy.data.objects.new(name,data);rings.objects.link(ob);ob.location=start+axis*dist
  ob.rotation_mode='QUATERNION';ob.rotation_quaternion=axis.to_track_quat('Z','Y')
# Separate render rig keeps edits and future export organised.
rig=bpy.data.collections.new('90 | Câmeras e estúdio');scene.collection.children.link(rig)
def cam(n, yaw, elev, scale, z=4.17):
 a=math.radians(yaw); e=math.radians(elev)
 d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))
 target=Vector((0,0,z))
 data=bpy.data.cameras.new(n);data.type='ORTHO';data.ortho_scale=scale
 o=bpy.data.objects.new(n,data);rig.objects.link(o);o.location=target+d*25
 o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
 return o
cameras={
 'assembled-front':cam('A | Frente do duto',0,13,9.85),
 'assembled-oblique':cam('B | Três quartos',22.5,15,9.85),
 'assembled-emitter-front':cam('C | Frente do emissor',45,13,9.85),
 'rear':cam('D | Traseira',180,16,9.85),
 'side':cam('E | Lateral',90,9,9.85),
 'top':cam('F | Topo',0,89.9,9.85,3.5),
}
world=bpy.data.worlds.new('Azul neutro');world.use_nodes=True
world.node_tree.nodes.get('Background').inputs[0].default_value=(.26,.35,.50,1)
world.node_tree.nodes.get('Background').inputs[1].default_value=.56
scene.world=world
def light(n,pos,tgt,energy,size,rgb):
 d=bpy.data.lights.new(n,'AREA');d.energy=energy;d.shape='DISK';d.size=size;d.color=rgb
 o=bpy.data.objects.new(n,d);rig.objects.link(o);o.location=pos
 o.rotation_euler=(Vector(tgt)-o.location).to_track_quat('-Z','Y').to_euler()
light('Key',(-6,-10,14),(0,0,3.2),1900,9,(.93,.97,1))
light('Fill',(5,-6,7),(0,0,3),950,8,(.65,.86,1))
light('Rim',(5,6,13),(0,0,4),1600,8,(.79,.93,1))
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True
scene.cycles.max_bounces=7;scene.cycles.transparent_max_bounces=16
scene.view_settings.view_transform='Standard';scene.view_settings.exposure=0
scene.render.film_transparent=True
scene.render.resolution_x=800;scene.render.resolution_y=800
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
# Silhouette correction from matched assembled profile: broader deck, taller base,
# compact atmospheric segment. One editable cage keeps every seat attached.
lattice = bpy.data.lattices.new('Cage | Ajuste da silhueta')
lattice.points_u=2;lattice.points_v=2;lattice.points_w=10
lattice.interpolation_type_u='KEY_LINEAR';lattice.interpolation_type_v='KEY_LINEAR';lattice.interpolation_type_w='KEY_LINEAR'
cage=bpy.data.objects.new('Ajuste da silhueta',lattice)
rig.objects.link(cage);cage.location=(0,0,4.5);cage.scale=(8,8,1)
levels=((0,0),(1.45,1.93),(2.89,3.47),(5.20,5.54),(8.35,8.35),(9,9))
def height_map(z):
 for (za,fa),(zb,fb) in zip(levels,levels[1:]):
  if z<=zb: return fa+(fb-fa)*(z-za)/(zb-za)
 return z
for pt in lattice.points:
 x,y,z=pt.co_deform
 pt.co_deform=(x*1.115,y*1.115,height_map(z+4.5)-4.5)
for coll in [*partcollections,rings]:
 for ob in coll.all_objects:
  if ob.type=='MESH':
   mod=ob.modifiers.new('Ajuste medido da silhueta','LATTICE');mod.object=cage
cage.hide_set(True)
cage.hide_render=True
scene.camera=cameras['assembled-oblique'];scene.render.filepath='//render-'
for ws in bpy.data.workspaces:
 for scr in ws.screens:
  for area in scr.areas:
   if area.type=='VIEW_3D':
    area.spaces.active.region_3d.view_perspective='CAMERA'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Maquina_Vortice_Editavel.blend'))
def bbox(points):return [[min(v[i] for v in points) for i in range(3)],[max(v[i] for v in points) for i in range(3)]]
audit={};pts=[]
for coll in [*partcollections,rings]:
 stats={'objects':0,'triangles':0,'open_surfaces':[],'editable_materials':set()};cs=[]
 for ob in coll.all_objects:
  if ob.type!='MESH':continue
  stats['objects']+=1
  eo=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
  me=eo.to_mesh();me.calc_loop_triangles();stats['triangles']+=len(me.loop_triangles)
  for ma in me.materials:
   if ma:stats['editable_materials'].add(ma.name)
  bm=bmesh.new();bm.from_mesh(me)
  bad=sum(not e.is_manifold for e in bm.edges)
  if bad:stats['open_surfaces'].append([ob.name,bad])
  bm.free()
  for v in me.vertices:cs.append(eo.matrix_world@v.co)
  eo.to_mesh_clear()
 stats['bounds']=bbox(cs);pts.extend(cs)
 stats['editable_materials']=sorted(stats['editable_materials'])
 audit[coll.name]=stats
report={'modules':audit,'bounds':bbox(pts),'part_count':sum(x['objects'] for x in audit.values()),'triangle_count':sum(x['triangles'] for x in audit.values()),'outlet_axes':[{'center':list(p),'direction':list(n)} for p,n in found],'camera_shots':list(cameras)}
(out/'audit.json').write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8')
for name,c in cameras.items():
 scene.camera=c;scene.render.filepath=str(out/(name+'.png'))
 bpy.ops.render.render(write_still=True)
print('ASSEMBLY_OK',out,report['part_count'],report['triangle_count'],flush=True)

