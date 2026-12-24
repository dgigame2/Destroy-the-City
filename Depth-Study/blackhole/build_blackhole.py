import bpy, math, sys, json
from mathutils import Vector, Quaternion
from pathlib import Path
from math import sin, cos, pi, tau, radians
root=Path(sys.argv[sys.argv.index('--')+1])
out=root/(sys.argv[-1]); out.mkdir(exist_ok=False)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
sc=bpy.context.scene
meshcol=bpy.data.collections.new("Black hole | editable geometry");sc.collection.children.link(meshcol)
refcol=bpy.data.collections.new("Source reference | alignment");sc.collection.children.link(refcol)
def mat(n,hex,rough=.47,glow=0):
    rgb=tuple(int(hex[i:i+2],16)/255 for i in (0,2,4))
    color=tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in rgb)+(1,)
    m=bpy.data.materials.new(n);m.diffuse_color=color;m.use_nodes=True
    b=m.node_tree.nodes.get("Principled BSDF");b.inputs['Base Color'].default_value=color
    b.inputs['Specular IOR Level'].default_value=.16;b.inputs['Roughness'].default_value=rough;b.inputs['Emission Color'].default_value=color;b.inputs['Emission Strength'].default_value=glow
    return m
def mesh(n,coords,faces,material,ids):
    m=bpy.data.meshes.new(n);m.from_pydata(coords,[],faces);m.update()
    o=bpy.data.objects.new(n,m);meshcol.objects.link(o)
    for ma in material:m.materials.append(ma)
    for p,index in zip(m.polygons,ids):p.material_index=index
    return o
def loft(n,loops,mats,ids,closed=False):
    W=len(loops[0]);L=len(loops)
    v=[q for r in loops for q in r]; faces=[]; face_ids=[]
    if not closed:faces=[tuple(reversed(range(W)))];face_ids=[0]
    for k in range(L if closed else L-1):
        kn=(k+1)%L
        for j in range(W):
            jn=(j+1)%W; faces.append((k*W+j,k*W+jn,kn*W+jn,kn*W+j));face_ids.append(ids(k,j))
    if not closed:faces.append(tuple((L-1)*W+j for j in range(W)));face_ids.append(3)
    return mesh(n,v,faces,mats,face_ids)
pr=root/'blackhole'/'fit.json'
p=json.loads(pr.read_text()) if pr.exists() else {}
elev=p.get('elevation',27.5); roll=p.get('roll',-20); ortho=p.get('ortho',5.95); aim=p.get('aim',[.00,-.025,.11])
ring_scale=p.get('ring_scale',1); s=p.get('core_size',[1,1,1]); off=p.get('core_offset',[0,0,0])
tex=[mat('Core / obsidian','221B2F'),mat('Core / indigo face','312B45'),mat('Core / lit facet','423D57'),mat('Core / top cap','51506A')]
Z=[(-.56,.76,.10),(-.32,1.17,.08),(.46,1.47,.04),(1.28,1.30,.06),(1.77,.85,.11),(2.05,.48,.11)]
N=10
angles=[tau*j/N+radians(18) for j in range(N)]
fac=[1.0,.98,1.045,.97,.98,1.01,1.045,.96,1,1.025]
loops=[]
for i,(z,r,x0) in enumerate(Z):
    loops.append([(s[0]*(x0+fac[j]*r*cos(a)) + off[0]+p.get('core_slant',.31)*max(z,0),s[1]*(.04+fac[j]*r*sin(a)) + off[1],s[2]*(z+(.025*sin(3*a) if i not in (0,5) else 0))+off[2]) for j,a in enumerate(angles)])
tile=[
 [0,0,0,0,0,0,0,0,0,0],
 [0,0,0,0,0,1,0,0,0,0],
 [0,0,1,0,1,2,2,1,1,0],
 [1,1,1,1,0,1,0,1,1,2],
 [1,1,1,1,1,2,1,1,2,2]]
core=loft("Core | irregular polygonal loft",loops,tex,lambda i,j:tile[i][j])
mats=[mat('Ring / underside','301272',.32,.12),mat('Ring / saturated rim','4008BB',.31,.52),mat('Ring / top violet A','4108C4',.32,.75),mat('Ring / top violet B','460AC7',.32,.76),mat('Ring / inner lavender strip','A62AF2',.30,1.08),mat('Ring / inner wall','7F23DE',.32,.27)]
# One closed annular shell. Inset lavender channel is actual surface geometry.
profile=[(2.86,-.232),(2.96,-.169),(2.96,-.008),(2.89,.043),(2.21,.043),(2.11,.036),(2.035,.014),(2.012,-.042),(2.012,-.119),(2.070,-.192)]
def ring_loop(r,z):
    return [(ring_scale*r*cos(tau*j/48),ring_scale*r*sin(tau*j/48),z) for j in range(48)]
ring=loft("Ring | unified annulus with inner lip",[ring_loop(r,z) for r,z in profile],mats,lambda i,j: [0,1,2,2,4,4,4,5,0,0][i] if i!=3 or j%5 else 3,True)
# Annulus winding is corrected without applying modifiers or merging materials.
import bmesh
for ob in (core,ring):
    bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges),ob.name
    bm.to_mesh(ob.data);bm.free()
    ob.data.calc_loop_triangles()
    ob['triangle_count']=len(ob.data.loop_triangles)
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=True
sc.render.resolution_x=548;sc.render.resolution_y=398
sc.render.resolution_percentage=100;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
sc.render.film_transparent=True
sc.world.use_nodes=True; bg=sc.world.node_tree.nodes.get('Background')
bg.inputs['Color'].default_value=(.20,.238,.33,1);bg.inputs['Strength'].default_value=.32
sc.view_settings.view_transform='Standard';sc.view_settings.look='None';sc.view_settings.exposure=-.24
def lamp(n,pos,power,diam,col):
    dat=bpy.data.lights.new(n,'AREA');dat.energy=power;dat.shape='DISK';dat.size=diam;dat.color=col
    o=bpy.data.objects.new(n,dat);sc.collection.objects.link(o);o.location=pos;o.rotation_euler=(Vector((0,0,.5))-o.location).to_track_quat('-Z','Y').to_euler()
lamp("Key | soft editorial",(-4,-3,8),750,5,(.84,.90,1))
lamp("Fill | minimal",(5,-2,4),145,5,(.78,.72,1))
lamp("Rim | slate",(3,4,7),150,4,(.7,.69,1))
camd=bpy.data.cameras.new('Aligned 548 × 398');camd.type='ORTHO'
cam=bpy.data.objects.new('CAM | reference registration',camd);sc.collection.objects.link(cam);sc.camera=cam
def camera(n,center,d,scale,rr=0):
    cam.location=Vector(center)+Vector(d)*10
    cam.rotation_mode='QUATERNION';cam.rotation_quaternion=(-Vector(d)).to_track_quat('-Z','Y') @ Quaternion((0,0,1),radians(rr))
    camd.ortho_scale=scale
def match_camera():camera('match',aim,(0,-cos(radians(elev)),sin(radians(elev))),ortho,roll)
match_camera()
img=bpy.data.images.load(str(root/'source'/'ref4.png'));img.pack()
bgi=camd.background_images.new();bgi.image=img;bgi.alpha=.42;bgi.display_depth='FRONT';camd.show_background_images=False
sc['method']='Depth Anything V2 Small + reference contour. Back inferred from symmetry; no metric dimensions.'
sc['visible_depth_order']='Near ring crosses in front of core; far ring passes behind it; inner lavender lip is inset.'
bpy.ops.object.select_all(action='DESELECT');core.select_set(True);bpy.context.view_layer.objects.active=core
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Mini_Buraco_Negro.blend'))
for n,c,d,scal,rr in [('match',aim,(0,-cos(radians(elev)),sin(radians(elev))),ortho,roll),('side',(0,0,.48),(1,0,.07),6.8,0),('rear',(0,0,.61),(.08,1,.14),6.8,0),('three-quarter',(0,0,.60),(.72,-1,.64),6.75,-5)]:
    camera(n,c,d,scal,rr)
    sc.render.filepath=str(out/(n+'.png'))
    bpy.ops.render.render(write_still=True)

