import bpy, bmesh, json, math, hashlib, struct, sys
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[-2]); out=Path(sys.argv[-1])
out.mkdir(exist_ok=False)
template=root/'v04'/'Maquina_Vortice_Editavel.blend'
bpy.ops.wm.open_mainfile(filepath=str(template))
scene=bpy.context.scene
find=lambda start:next(c for c in scene.collection.children if c.name.startswith(start))
base=find('12 |');core=find('05-10 |');fx=find('01-03 |');emit=find('04,11 |');rings=find('02b |')
cage=next(o for o in scene.objects if o.type=='LATTICE')
bpy.context.view_layer.update()
def fingerprint(coll):
 parts=sorted([o for o in coll.all_objects if o.type=='MESH'],key=lambda o:o.name)
 sha=hashlib.sha256()
 for o in parts:
  ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh()
  sha.update(o.name.encode());sha.update(str(len(me.vertices)).encode());sha.update(str(len(me.polygons)).encode())
  for v in me.vertices:
   sha.update(struct.pack('<3d',*tuple(round(x,6) for x in ev.matrix_world@v.co)))
  for p in me.polygons:
   sha.update(str((p.material_index,tuple(p.vertices))).encode())
  for mat in me.materials:
   if mat:sha.update(mat.name.encode());sha.update(struct.pack('<4d',*tuple(mat.diffuse_color)))
  ev.to_mesh_clear()
 return {'mesh_count':len(parts),'sha256':sha.hexdigest()}
before=fingerprint(base)
assert before['mesh_count']==149
def subtree_coll(root,obj):
 by=list(obj.users_collection)
 direct=[c for c in by if c!=root and c in root.children_recursive]
 return direct[0] if direct else root
def replace(old,other,prefix,count):
 assert other.is_file(),other
 with bpy.data.libraries.load(str(other),link=False) as (src,dst):
  hit=[x for x in src.collections if x.startswith(old.name.split(' |')[0]+' |')]
  assert len(hit)==1,(other,hit,src.collections)
  dst.collections=hit
 new=dst.collections[0]
 scene.collection.children.link(new)
 bpy.context.view_layer.update()
 selectable=lambda o:o.type=='MESH' and (not prefix or o.name.startswith(prefix))
 first=[o for o in old.all_objects if selectable(o)]
 second=[o for o in new.all_objects if selectable(o)]
 assert len(second)>=count,(new.name,len(first),len(second),count)
 poses=[(ob,ob.matrix_world.copy(),subtree_coll(new,ob).name) for ob in second]
 for ob in first:bpy.data.objects.remove(ob,do_unlink=True)
 for ob,cf,source in poses:
  coreprefix=source.split(' |')[0]+' |'
  target=next((c for c in old.children_recursive if c.name.startswith(coreprefix)),old)
  target.objects.link(ob)
  for c in list(ob.users_collection):
   if c!=target:c.objects.unlink(ob)
  ob.parent=None;ob.matrix_world=cf
  if ob.name.endswith('.001'):ob.name=ob.name[:-4]
  md=ob.modifiers.new('Ajuste medido da silhueta','LATTICE');md.object=cage
 scene.collection.children.unlink(new)
 bpy.context.view_layer.update()
 return {'previous':len(first),'new':len(second),'source':str(other)}
report={'base_before':before,'parts':{}}
report['parts']['core']=replace(core,root/'core'/'fit-v05'/'Core_Color.blend',('07.','08.','09.'),4)
report['parts']['emitters_pipes']=replace(emit,root/'emitters'/'fit-v06'/'Emitters_Pipes.blend',None,80)
report['parts']['vortex']=replace(fx,root/'atmosphere'/'fit-v05'/'Atmosphere.blend',('01.','02.'),17)
outlets=json.loads((root/'emitters'/'fit-v06'/'emitter_duct_QA.json').read_text(encoding='utf-8-sig'))['decorative_outlets']
assert len(outlets)==4
for obj in list(rings.objects):
 j,k=map(int,obj.name.split()[1].split('.'));idx=k-1
 q=outlets[j-1]
 center=Vector(q['position']);axis=Vector(q['axis']).normalized()
 dist=(.43,.85,1.25)[idx] # same distances from the new lens planes
 r=(.50,.375,.255)[idx]
 stroke=(.088,.065,.050)[idx]
 original=list(obj.data.materials)
 n=20;vertices=[];faces=[]
 for rad in (r,r-stroke):
  for i in range(n):
   th=2*math.pi*i/n
   vertices.append((math.cos(th)*rad,math.sin(th)*rad,0))
 for i in range(n):faces.append((i,(i+1)%n,n+(i+1)%n,n+i))
 mesh=bpy.data.meshes.new(obj.name+' thicker cyan');mesh.from_pydata(vertices,[],faces);mesh.update()
 for ma in original:mesh.materials.append(ma)
 obj.data=mesh;obj.scale=(1,1,1);obj.location=center+axis*dist
 obj.rotation_mode='QUATERNION';obj.rotation_quaternion=axis.to_track_quat('Z','Y')
 if not any(md.type=='LATTICE' for md in obj.modifiers):
  obj.modifiers.new('Ajuste medido da silhueta','LATTICE').object=cage
 for ma in original:
  nt=ma.node_tree
  mix=next(n for n in nt.nodes if n.type=='MIX_SHADER')
  mix.inputs[0].default_value=(.62,.47,.34)[idx]
bpy.context.view_layer.update()
after=fingerprint(base)
assert before==after,(before,after)
report['base_after']=after
report['lens_rings']={'count':len(rings.objects),'distance_from_lens_pre_lattice':[.43,.85,1.25],'radial_width_pre_lattice':[.088,.065,.050]}
tri=0
for o in scene.objects:
 if o.type=='MESH':
  ob=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ob.to_mesh()
  me.calc_loop_triangles();tri+=len(me.loop_triangles);ob.to_mesh_clear()
report['triangles']=tri
report['exported_to_studio']=False
(out/'core_and_upper_qa.json').write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8')
shots=('assembled-front','assembled-oblique','assembled-emitter-front','rear','side','top')
cams=('A | Frente do duto','B | Três quartos','C | Frente do emissor','D | Traseira','E | Lateral','F | Topo')
scene.camera=scene.objects[cams[1]];scene.render.filepath='//Preview_'
scene.cycles.samples=22
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Maquina_Vortice_Editavel.blend'))
for n,c in zip(shots,cams):
 scene.camera=scene.objects[c];scene.render.filepath=str(out/(n+'.png'));bpy.ops.render.render(write_still=True)
print('VERIFIED_BASE_UNCHANGED',report['base_after']['sha256'],report['triangles'],flush=True)

