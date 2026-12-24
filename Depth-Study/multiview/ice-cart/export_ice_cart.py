import bpy,sys,struct,json,hashlib
from pathlib import Path
from mathutils import Vector
src=Path(sys.argv[-2]).resolve()
out=Path(sys.argv[-1]).resolve()
out.mkdir(parents=True,exist_ok=True)
key='IceCreamStand'
bpy.ops.wm.open_mainfile(filepath=str(src))
col=bpy.data.collections[key]
def srgb(x):return int(round(255*(12.92*x if x<=.0031308 else 1.055*x**(1/2.4)-.055)))
def lin(x):
 x=x/255
 return x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4
def rg(v):return [float(v.x),float(v.z),float(-v.y)]
def dim(v):return [float(v.x),float(v.z),float(v.y)]
def bounds(vs):
 return (Vector([min(v[i] for v in vs) for i in range(3)]),Vector([max(v[i] for v in vs) for i in range(3)]))
dg=bpy.context.evaluated_depsgraph_get();B={};num=0
for o in sorted(col.all_objects,key=lambda o:o.name):
 if o.type!='MESH':continue
 eo=o.evaluated_get(dg);m=eo.to_mesh();m.calc_loop_triangles()
 num+=len(m.loop_triangles)
 for tri in m.loop_triangles:
  rb=tuple(srgb(t) for t in m.materials[tri.material_index].diffuse_color[:3])
  pts,faces,L=B.setdefault(rb,([],[],{}));f=[]
  for i in tri.vertices:
   k=(o.name,i)
   if k not in L:L[k]=len(pts);pts.append(eo.matrix_world@m.vertices[i].co)
   f.append(L[k])
  faces.append(tuple(f))
 eo.to_mesh_clear()
allp=[v for pts,_,_ in B.values() for v in pts];lo,hi=bounds(allp)
ground=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
expected=dim(hi-lo)
bpy.ops.wm.read_factory_settings(use_empty=True)
C=bpy.data.collections.new('Export IceCreamStand');bpy.context.scene.collection.children.link(C)
pieces=[]
for i,(rgb,(v,f,_)) in enumerate(sorted(B.items()),1):
 n=f'DE_{key}_P{i:02d}';a,b=bounds(v);cen=(a+b)/2
 # Build pieces centered around their own AABBs. Wire the centered assembly via manifest.
 d=b-a; assert min(d)>.002,(n,list(d))
 m=bpy.data.meshes.new(n);m.from_pydata([p-cen for p in v],[],f);m.update()
 ma=bpy.data.materials.new('Mat%02x%02x%02x'%rgb);ma.diffuse_color=tuple(lin(x) for x in rgb)+(1.,)
 ma.use_nodes=True;q=ma.node_tree.nodes.get('Principled BSDF')
 q.inputs['Base Color'].default_value=ma.diffuse_color;q.inputs['Roughness'].default_value=.44
 m.materials.append(ma)
 o=bpy.data.objects.new(n,m);C.objects.link(o);o.location=cen-ground;o.select_set(True)
 pieces.append(dict(name=n,rgb=list(rgb),material='SmoothPlastic',center=rg(cen-ground),size=dim(d),triangles=len(f),yaw=0,batch_center=rg(cen-ground)))
bpy.context.view_layer.update()
name='DE_Orbit_IceCreamStand.glb'
f=out/name
bpy.ops.export_scene.gltf(filepath=str(f),export_format='GLB',use_selection=True,use_active_scene=True,export_cameras=False,export_lights=False,export_apply=False)
raw=f.read_bytes();js=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert {x['name'] for x in js['nodes']}=={x['name'] for x in pieces}
t=sum(js['accessors'][p['indices']]['count']//3 for m in js['meshes'] for p in m['primitives'])
assert t==num==sum(x['triangles'] for x in pieces)
assert len(js['nodes'])==len(pieces)
meta={key:{'source_collection':key,'source_file':str(src),'kind':'orbit','triangles':num,'size':expected,'pivot':'Ground centered','face':'+X','asset_file':name,'pieces':pieces,'upload_offset':[0.,0.,0.]}}
manifest=out/'DE_Orbit_IceCreamStand.json'
manifest.write_text(json.dumps(meta,indent=2),encoding='utf8')
(out/'manifest.json').write_text(json.dumps(meta,indent=2),encoding='utf8')
(out/'batches.json').write_text(json.dumps({name:{'keys':[key],'parts':len(pieces),'triangles':num,'bytes':len(raw)}},indent=2),encoding='utf8')
# Re-open the GLB in an empty Blender scene as an ordinary importer would.
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(f))
found=[o for o in bpy.context.scene.objects if o.type=='MESH']
assert len(found)==len(pieces),[(o.name,o.type) for o in bpy.context.scene.objects]
vs=[o.matrix_world@p.co for o in found for p in o.data.vertices]
l,h=bounds(vs)
meshsize=dim(h-l)
assert max(abs(x-y) for x,y in zip(meshsize,expected))<.0001,(meshsize,expected)
assert abs(l.z)<.0001,l
hash=hashlib.sha256(raw).hexdigest()
(out/'gltf-verification.json').write_text(json.dumps({'roundTripBlender':True,'partCount':len(pieces),'triangles':num,'sizeXYZRoblox':meshsize,'sha256':hash,'face':'+X','noLiveMutations':True},indent=2),encoding='utf8')
print('EXPORTED / REIMPORTED',len(pieces),num,meshsize,l.z,hash,flush=True)

