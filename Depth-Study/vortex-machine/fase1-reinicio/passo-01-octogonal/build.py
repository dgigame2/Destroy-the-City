import bpy,bmesh,math,sys,json
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
col=bpy.data.collections.new('01 | Fundação');s.collection.children.link(col)
studio=bpy.data.collections.new('90 | Câmeras e luzes');s.collection.children.link(studio)
width=6.300488
H=width*38/463
bevel=width*12/463
A=width/2
n=8
theta=[math.tau*i/n+math.pi/8 for i in range(n)]
rings=[(A,0),(A,H-bevel),(A-bevel,H)]
verts=[(a*math.cos(t)/math.cos(math.pi/8),a*math.sin(t)/math.cos(math.pi/8),z) for a,z in rings for t in theta]
faces=[tuple(reversed(range(n))),tuple(2*n+i for i in range(n))]
for j in (0,1):
    for i in range(n):
        ii=(i+1)%n;faces.append((n*j+i,n*j+ii,n*(j+1)+ii,n*(j+1)+i))
me=bpy.data.meshes.new('Prisma octogonal com 8 chanfros superiores');me.from_pydata(verts,[],faces);me.update()
m=bpy.data.materials.new('Cinza-claro fosco');m.diffuse_color=(.46,.47,.48,1);m.use_nodes=True
bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=m.diffuse_color;bs.inputs['Roughness'].default_value=.82
me.materials.append(m)
o=bpy.data.objects.new('01 | Laje octogonal',me);col.objects.link(o)
bm=bmesh.new();bm.from_mesh(me)
assert all(e.is_manifold for e in bm.edges) and bm.calc_volume(signed=True)>0
assert len(me.vertices)==24 and len(me.polygons)==18
assert len(me.polygons[0].vertices)==len(me.polygons[1].vertices)==8
assert all(abs(me.vertices[i].co.z)<1e-7 for i in me.polygons[0].vertices)
assert all(abs(me.vertices[i].co.z-H)<1e-7 for i in me.polygons[1].vertices)
angles=[math.degrees(math.acos(p.normal.z)) for p in me.polygons[10:]]
assert len(angles)==8 and all(abs(a-45)<.001 for a in angles)
me.calc_loop_triangles()
assert sum(o.type=='MESH' for o in s.objects)==1
(out/'auditoria.json').write_text(json.dumps(dict(main_sides=8,mesh_objects=1,bevel_angles_degrees=angles,flat_bottom_and_top=True,closed=True,width=width,height=H,bevel=bevel,triangles=len(me.loop_triangles)),indent=2),encoding='utf8')
bm.free()
def create(name,data,point):
    ob=bpy.data.objects.new(name,data);studio.objects.link(ob);ob.location=point
    return ob
def aim(ob,p):ob.rotation_euler=(Vector(p)-ob.location).to_track_quat('-Z','Y').to_euler()
def cam(name,loc,target):
    data=bpy.data.cameras.new(name);data.type='ORTHO';data.ortho_scale=7.65
    ob=create(name,data,loc);aim(ob,target);return ob
cameras=[cam('01 | Três quartos',(9,-9,9),(0,0,H/2)),cam('02 | Superior',(0,-.00001,12),(0,0,0)),cam('03 | Frontal',(0,-12,H/2),(0,0,H/2))]
for name,point,size,power in [('Principal',(-4,-4,7),6,370),('Preenchimento',(4,-5,4),6,200),('Traseira',(2,5,7),6,230)]:
    g=bpy.data.lights.new(name,'AREA');g.size=size;g.energy=power;aim(create(name,g,point),(0,0,0))
s.world=bpy.data.worlds.new('Estúdio neutro');s.world.use_nodes=True
w=s.world.node_tree.nodes['Background'];w.inputs[0].default_value=(.63,.65,.67,1);w.inputs[1].default_value=.47
s.render.engine='CYCLES';s.cycles.samples=15;s.cycles.use_denoising=True;s.view_settings.view_transform='Standard'
s.render.film_transparent=True;s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
s.camera=cameras[0];s.render.resolution_x=600;s.render.resolution_y=450;s.render.resolution_percentage=100;s.render.filepath='//Perspectiva.png'
bpy.context.view_layer.objects.active=o;o.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Passo_01_Laje_Octogonal.blend'))
for c,fn,h in zip(cameras,('Perspectiva','Topo','Frente'),(450,580,155)):
    s.camera=c;s.render.resolution_y=h;s.render.filepath=str(out/(fn+'.png'));bpy.ops.render.render(write_still=True)

