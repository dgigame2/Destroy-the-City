"""One sphere and one annulus. No extra bands or VFX."""
import bpy,bmesh,math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import tau,cos,sin,radians
root=Path(sys.argv[sys.argv.index('--')+1])
out=root/'blackhole'/'v03';out.mkdir(exist_ok=False)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
sc=bpy.context.scene
def material(name,rgb,rough,metal=0,emission=0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
    n=m.node_tree.nodes.get('Principled BSDF')
    n.inputs['Base Color'].default_value=(*rgb,1);n.inputs['Roughness'].default_value=rough
    n.inputs['Metallic'].default_value=metal;n.inputs['Emission Color'].default_value=(*rgb,1)
    n.inputs['Emission Strength'].default_value=emission
    return m
coremat=material('Obsidiana violeta',(.025,.013,.050),.42,.28)
ringmat=material('Violeta do anel',(.139,.017,.72),.37,.17,.22)
bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,radius=1.40,location=(0,0,0))
core=bpy.context.object;core.name='01 | Esfera';core.data.materials.append(coremat)
for f in core.data.polygons:f.use_smooth=True
N=72
profile=[(2.48,-.097),(2.52,-.065),(2.52,.064),(2.48,.097),(1.81,.097),(1.76,.057),(1.76,-.057),(1.81,-.097)]
vertices=[(r*cos(tau*j/N),r*sin(tau*j/N),z) for r,z in profile for j in range(N)]
faces=[(k*N+j,k*N+(j+1)%N,((k+1)%len(profile))*N+(j+1)%N,((k+1)%len(profile))*N+j) for k in range(len(profile)) for j in range(N)]
m=bpy.data.meshes.new('Anel fechado');m.from_pydata(vertices,[],faces);m.update()
ring=bpy.data.objects.new('02 | Anel único',m);sc.collection.objects.link(ring);ring.data.materials.append(ringmat)
bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
assert all(e.is_manifold for e in bm.edges)
visited=set()
def walk(v):
    pending=[v]
    while pending:
        w=pending.pop()
        if w in visited:continue
        visited.add(w)
        pending.extend(e.other_vert(w) for e in w.link_edges)
walk(next(iter(bm.verts)));assert len(visited)==len(bm.verts)
bm.to_mesh(m);bm.free()
for f in m.polygons:
    f.use_smooth=abs(f.normal.z)<.98
assert len([o for o in sc.objects if o.type=='MESH'])==2
radii=[v.co.length for v in core.data.vertices];assert max(abs(r-1.4) for r in radii)<1e-5
assert core.location.length<1e-6 and ring.location.length<1e-6
def light(name,co,energy,size,col):
    d=bpy.data.lights.new(name,'AREA');d.energy=energy;d.shape='DISK';d.size=size;d.color=col
    o=bpy.data.objects.new(name,d);sc.collection.objects.link(o);o.location=co
    o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
light('Key soft',(-3,-5,6),480,5,(.77,.82,1))
light('Soft rim',(3,4,4),540,4,(.65,.35,1))
light('Fill',(5,-2,-1),105,5,(.69,.52,1))
sc.world.use_nodes=True
bg=sc.world.node_tree.nodes.get('Background')
bg.inputs[0].default_value=(.26,.30,.43,1);bg.inputs[1].default_value=.31
sc.render.engine='CYCLES';sc.cycles.samples=16;sc.cycles.use_denoising=True
sc.view_settings.view_transform='Standard';sc.view_settings.look='None';sc.view_settings.exposure=-.23
sc.render.resolution_x=648;sc.render.resolution_y=470;sc.render.resolution_percentage=100
sc.render.film_transparent=True;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
d=bpy.data.cameras.new('Camera');d.type='ORTHO';d.ortho_scale=5.82
o=bpy.data.objects.new('Camera',d);sc.collection.objects.link(o);sc.camera=o
def camera(direction,roll=0):
    o.location=Vector(direction).normalized()*10
    o.rotation_mode='QUATERNION'
    o.rotation_quaternion=(-Vector(direction)).to_track_quat('-Z','Y') @ Quaternion((0,0,1),radians(roll))
camera((0,-1,.51),-17)
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA'
sc['spec']='True spherical core and one closed concentric annulus. No subrings or VFX.'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Mini_Buraco_Negro.blend'))
for name,vec,rr in [('three-quarter',(0,-1,.51),-17),('side',(1,0,.02),0),('rear',(0,1,.18),0)]:
    camera(vec,rr);sc.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)
for ob in (core,ring):ob.data.calc_loop_triangles()
(out/'verificacao.json').write_text(json.dumps({'esferas':1,'aneis':1,'raio_esfera':round(max(radii),5),'erro_de_raio':max(abs(r-1.4) for r in radii),'triangulos':{ob.name:len(ob.data.loop_triangles) for ob in (core,ring)}},indent=2))

