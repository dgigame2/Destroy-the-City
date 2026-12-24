import bpy,bmesh,math,sys,json
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[-1]);p=json.loads((out/'ajuste_01.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
geom=bpy.data.collections.new('01 | Fundação');s.collection.children.link(geom)
studio=bpy.data.collections.new('90 | Prévia');s.collection.children.link(studio)
R=3.4; H=R*p['ratio']; outline=p['outline']; n=len(outline)
loops=[(.982,0),(1,.038),(1,H-.050),(.984,H)]
vs=[(R*x*k,R*y*k,z) for k,z in loops for x,y in outline]
faces=[tuple(reversed(range(n))),tuple(3*n+i for i in range(n))]
ma=[2,0]
for l in range(3):
    for i in range(n):
        j=(i+1)%n
        faces.append((n*l+i,n*l+j,n*(l+1)+j,n*(l+1)+i))
        ma.append((2 if i%2 else 3) if l==1 else (1 if l==2 else 2))
me=bpy.data.meshes.new('Laje octogonal, cantos e bordas chanfrados');me.from_pydata(vs,[],faces);me.update()
def mat(name,c):
    m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
    node=m.node_tree.nodes.get('Principled BSDF');node.inputs['Base Color'].default_value=(*c,1);node.inputs['Roughness'].default_value=.71
    return m
for name,c in [('Tampo cinza neutro',(.43,.458,.478)),('Chanfro claro',(.48,.505,.524)),('Face cinza',(.286,.315,.34)),('Faceta cinza',(.318,.343,.363))]:
    me.materials.append(mat(name,c))
for face,i in zip(me.polygons,ma):face.material_index=i
ob=bpy.data.objects.new('01.01 | Laje de fundação',me);geom.objects.link(ob)
bm=bmesh.new();bm.from_mesh(me)
assert all(e.is_manifold for e in bm.edges) and bm.calc_volume(signed=True)>0
me.calc_loop_triangles()
def new(name,data,loc):
    o=bpy.data.objects.new(name,data);studio.objects.link(o);o.location=loc;return o
def aim(o,p):o.rotation_euler=(p-o.location).to_track_quat('-Z','Y').to_euler()
def camera(name,focus,direction,scale):
    d=bpy.data.cameras.new(name);d.type='ORTHO';d.ortho_scale=scale
    o=new(name,d,Vector(focus)+10*Vector(direction));aim(o,Vector(focus));return o
ph,el=p['phase'],p['elev']
right=Vector((math.cos(ph),-math.sin(ph),0))
direction=Vector((-math.sin(ph)*math.cos(el),-math.cos(ph)*math.cos(el),math.sin(el)))
up=direction.cross(right)
w,h=p['crop_size'];step=R/p['scale']
focus=Vector((0,0,H))+right*(w/2-p['cx'])*step+up*(p['cy']-h/2)*step
compare=camera('01 | Câmera calibrada pela silhueta',focus,direction,w*step)
desk=camera('02 | Vista superior',Vector((0,0,H/2)),(0,-.0001,1),w*step*1.1)
for name,loc,energy,size in [('Luz principal',(-4,-4,8),390,6),('Preenchimento',(5,-2,6),235,5),('Recorte',(2,5,7),310,5)]:
    d=bpy.data.lights.new(name,type='AREA');d.energy=energy;d.size=size;aim(new(name,d,loc),Vector())
s.world=bpy.data.worlds.new('Estúdio neutro');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.52,.55,.59,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.55
s.render.engine='CYCLES';s.cycles.samples=20;s.cycles.use_denoising=True;s.view_settings.view_transform='Standard'
s.render.film_transparent=True;s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
s.render.resolution_x=2*w;s.render.resolution_y=2*h;s.render.resolution_percentage=100
s.camera=compare;s.render.filepath='//Render_01.png'
bpy.context.view_layer.objects.active=ob;ob.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Passo_01_Fundacao.blend'))
for cam,nm in [(compare,'Render_01.png'),(desk,'Topo_01.png')]:
    s.camera=cam;s.render.filepath=str(out/nm);bpy.ops.render.render(write_still=True)
(out/'malha_01.json').write_text(json.dumps(dict(meshes=1,main_sides=8,closed=True,triangles=len(me.loop_triangles),height=H,diameter=max(v[0] for v in vs)-min(v[0] for v in vs),volume=bm.calc_volume()),indent=2))
bm.free()

