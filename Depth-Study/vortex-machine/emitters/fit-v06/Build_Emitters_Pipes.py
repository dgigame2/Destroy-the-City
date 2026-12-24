"""Decorative modules 04 & 11 for the Blender-only fictional tornado generator."""
import bpy, math, json, sys, bmesh
from pathlib import Path
from mathutils import Vector, Matrix
D = Path(sys.argv[-1])
D.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
C = bpy.data.collections.new("04,11 | Emissores e dutos")
scene.collection.children.link(C)

def collection(name, parent=C):
    c = bpy.data.collections.new(name)
    parent.children.link(c)
    return c

def rgb(h):
    q=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in q)

def material(name,h,metal=.15,rough=.48,glow=0):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb(h),1)
    m.use_nodes=True
    s=m.node_tree.nodes.get("Principled BSDF")
    s.inputs["Base Color"].default_value=m.diffuse_color
    s.inputs["Metallic"].default_value=metal
    s.inputs["Roughness"].default_value=rough
    s.inputs["Emission Color"].default_value=m.diffuse_color
    s.inputs["Emission Strength"].default_value=glow
    return m

navy=material("04 Naval escuro | 233752","233752")
medium=material("04 Azul aço | 4B6380","4B6380")
shadow=material("04 Cavidades e juntas","1B293C")
lightblue=material("04 Papel azul frio","668098")
navylic=material("11 Face azul do duto","3A567A")
steel=material("11 Prata médio | 667989","667989")
steelhi=material("11 Prata luz | 92A3AE","92A3AE")
edge=material("11 Chanfro prata | BCC8CB","BCC8CB")
orange=material("04,11 Laranja | C3732F","C3732F",.1,.48)
orangehi=material("04,11 Borda laranja | E8A457","E8A457",.1,.51)
orangedark=material("04,11 Interior cobre","86512D")
cyan=material("04 Ciano base | 60DAE9","60DAE9",.08,.34,.52)
cyanhi=material("04 Vidro ciano | A1F8F4","A1F8F4",.09,.28,.56)
cyanmid=material("04 Ciano borda","328AAF",.08,.43,.25)

arms=collection("04 | Quatro projetores cenográficos")
pipes=collection("11 | Quatro dutos cenográficos")
a0=collection("04.1 | Projetor original",arms)
p0=collection("11.1 | Duto original",pipes)

def mesh(name,verts,faces,mats,groups,coll):
    me=bpy.data.meshes.new(name)
    me.from_pydata(verts,[],faces)
    me.update()
    for m in mats: me.materials.append(m)
    for f,i in zip(me.polygons,groups): f.material_index=i
    bm=bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges),name
    bm.to_mesh(me)
    bm.free()
    ob=bpy.data.objects.new(name,me)
    coll.objects.link(ob)
    return ob

angles=[math.radians(22.5+45*i) for i in range(8)]
def circle(rx,ry):
    return [(rx*math.cos(t),ry*math.sin(t)) for t in angles]
def octrect(w,h,ch):
    return [(w-ch,-h),(w,-h+ch),(w,h-ch),(w-ch,h),(-w+ch,h),(-w,h-ch),(-w,-h+ch),(-w+ch,-h)]
def loft(name, world, sections, mats, side_indices, collection, closed_section=False, caps=True):
    verts=[tuple(world(u,v,t)) for t,ring in sections for u,v in ring]
    N=len(sections[0][1]); faces=[]; groups=[]
    k=len(sections)
    if caps and not closed_section:
        faces+=[tuple(range(N)),tuple(range((k-1)*N,k*N))]
        groups += [0,0]
    for j in range(k if closed_section else k-1):
        a=j*N; b=((j+1)%k)*N
        for i in range(N):
            x=(i+1)%N
            faces.append((a+i,a+x,b+x,b+i))
            groups.append(side_indices(j,i))
    return mesh(name,verts,faces,mats,groups,collection)

mount=Vector((.98,0,4.17))
tip=Vector((2.27,0,5.37))
W=(tip-mount).normalized(); U=Vector((0,1,0)); V=W.cross(U)
length=(tip-mount).length
def face_frame(u,v,t): return mount+U*u+V*v+W*t

def frame(u,v,t): return face_frame(1.25*u,1.25*v,(length/1.9204426573)*t)

# Seated thick, angled mounting collar and smaller cyan insert before the large shell.
for name, ds, r, m in [
    ("04 Base azul do encaixe",(-.15,.25),.32,medium),
    ("04 Aro pequeno de apoio",(.19,.33),.26,edge),
    ("04 Célula ciano interna",(.24,.66),.18,cyan),
    ("04 Encaixe interno",(.51,.69),.245,steel),
]:
    loft(name,frame,[(t,circle(r,r)) for t in ds],[m],lambda j,i:0,a0)
# Main octagonal housing: side inset graphics sit between the lifted chamfer and keel.
loft("04 Carcaça oitavada azul",frame,[
    (.57,octrect(.257,.239,.080)),
    (.67,octrect(.333,.283,.094)),
    (1.60,octrect(.333,.283,.094)),
    (1.73,octrect(.284,.236,.075)),
], [navy,medium,lightblue],lambda j,i:(2 if i in (2,3) else 1) if j!=1 else (1 if i in (2,3,4) else 0),a0)
# 2 mirrored panels with rims, broad opaque void and cyan cells; slots are flat-faced geometry.
def arm_box(name,u,v,t,du,dv,dt,mat):
    ring=[(u-du/2,v-dv/2),(u+du/2,v-dv/2),(u+du/2,v+dv/2),(u-du/2,v+dv/2)]
    return loft(name, frame, [(t-dt/2,ring),(t+dt/2,ring)], [mat], lambda j,i:0, a0)
for side in (-1,1):
    arm_box("04 Canal escuro lateral "+str(side),side*.334, .007,1.145,.022,.187,.775,shadow)
    arm_box("04 Trilho lateral "+str(side),side*.340,.136,1.141,.025,.023,.837,steel)
    for k in range(4):
        arm_box("04 Janela ciano %s·%d"%(side,k+1),side*.349,.007,.862+k*.177,.027,.106,.078,cyan)
arm_box("04 Ranhura longa de cima",0,.284,1.15,.154,.026,.773,shadow)
arm_box("04 Linha luminosa de cima",0,.303,1.15,.063,.017,.597,cyanmid)

# Sculpted support forks on either side of the cell at the collar; wide roots, narrow tips.
for side in (-1,1):
    us=side*.26
    def armsec(w,v,h):
        return octrect(w,h,min(w,h)*.39)
    def bent_frame(u,v,t):
        d=max(0,min(1,(t-.11)/.67))
        return frame(u+us,v-(1-d)*.065-.011,t)
    loft("04 Garfo chanfrado "+str(side),bent_frame,[
        (.04,armsec(.103,0,.115)),(.14,armsec(.113,0,.127)),
        (.59,armsec(.091,0,.079)),(.76,armsec(.065,0,.071)),
    ],[steel,steelhi,edge],lambda j,i:2 if i in (2,3) else (1 if i in (1,4,5) else 0),a0)
    arm_box("04 Pino de garfo "+str(side),side*.287,-.027,.19,.125,.089,.122,navy)

# Bevelled orange single octagonal fascia; cyan lens ends slightly behind orange lip.
n=length
ring_specs=[(n-.28,.380),(n-.193,.482),(n-.028,.482),(n+.034,.419),
            (n+.034,.310),(n-.014,.255),(n-.175,.255),(n-.28,.308)]
loft("04 Aro laranja oitavado",face_frame,[(t,circle(r,r)) for t,r in ring_specs],
     [orange,orangehi,orangedark],lambda j,i:0 if j in (0,1) else (1 if j in (2,3,4) else 2),a0,True)
loft("04 Lente ciano facetada",face_frame,[
    (n-.074,circle(.258,.258)),(n-.035,circle(.266,.266)),
    (n-.003,circle(.224,.224)),(n+.001,circle(.144,.144)),
], [cyanhi,cyan,cyanmid],lambda j,i:[2,1,0][j],a0)

# Modular bent ducts: continuous tangent elbow between two intersecting, seated straight sections.
def circlepipe(name, sections, mats, group, coll):
    # Sections: (radial X, Z, tangent angle in XZ, radius).
    N=8
    verts=[]
    for x,z,d,r in sections:
        for a in angles:
            # Roughly faces at the four cardinal directions; rectangular flats are intentional.
            verts.append((x+math.sin(d)*math.sin(a)*r,math.cos(a)*r,z-math.cos(d)*math.sin(a)*r))
    faces=[tuple(range(N)),tuple(range((len(sections)-1)*N,len(verts)))]
    groups=[0,0]
    for j in range(len(sections)-1):
        for i in range(N):
            a=j*N; b=a+N; x=(i+1)%N
            faces.append((a+i,a+x,b+x,b+i))
            groups.append(group(j,i))
    return mesh(name,verts,faces,mats,groups,coll)

def straight(name,r0,z0,r1,z1,width,mats,coll,blue=False):
    d=math.atan2(z1-z0,r1-r0)
    return circlepipe(name,[(r0,z0,d,width),(r1,z1,d,width)],mats,
      lambda j,i:(2 if blue and i in (1,2) else (1 if i in (0,1,6,7) else 0)),coll)

# Outer base seating as a collar in carved silver. Radius .30 mates the base mounts.
def cuff(name, center, direction, outer, inner, thick, mats):
    P=Vector(center); A=Vector(direction).normalized(); B=Vector((0,1,0)); E=A.cross(B)
    def local(u,v,x): return P+B*u+E*v+A*x
    stations=[(-thick/2,outer),(thick*.25,outer),(thick/2,outer*.88),(thick/2,inner),(-thick/2,inner)]
    return loft(name,local,[(d,circle(r,r)) for d,r in stations],mats,
                lambda j,i:1 if j in (1,2) else (2 if j in (3,4) else 0),p0,True)

curve=[]
for k in range(6):
    th=(math.pi/2)*k/5
    curve.append((2.19 + .43*math.cos(th),2.37 + .43*math.sin(th),math.pi/2+th,.244))
def duct_material(j,i):
    if j==0:
        return 2 if i in (1,2) else (1 if i in (0,1,6,7) else 0)
    if j==len(curve):
        return 1 if i in (0,1,6,7) else 0
    return 3 if i in (5,6) else (1 if i in (0,1,7) else 0)
pipe_path=[(2.62,1.398,math.pi/2,.244)]+curve+[(.925,2.80,math.pi,.244)]
circlepipe("11 Duto continuo de 90 graus",pipe_path,[steel,steelhi,navylic,edge],duct_material,p0)
cuff("11 Base dourada modular",(2.62,0,1.515),(0,0,1),.347,.225,.196,[orange,orangehi,orangedark])
cuff("11 Flange de base",(2.62,0,1.43),(0,0,1),.344,.228,.088,[steel,edge,shadow])
cuff("11 Abraçadeira junto ao núcleo",(1.075,0,2.80),(1,0,0),.343,.226,.210,[orange,orangehi,orangedark])
cuff("11 Flange cinza escura no núcleo",(.977,0,2.80),(1,0,0),.321,.221,.106,[steel,edge,shadow])
cuff("11 Colar da seção linear",(2.05,0,2.80),(1,0,0),.253,.220,.053,[steel,edge,shadow])

# Clone exact orthogonal placements; each decorative piece retains its own named object.
endpoints=[]
for k in range(4):
    rot=Matrix.Rotation(k*math.tau/4,4,"Z")
    arm_rot=Matrix.Rotation(k*math.tau/4+math.pi/4,4,"Z")
    endpoints.append({"position":list(arm_rot@tip),"axis":list(arm_rot.to_3x3()@W),"rim_outer_radius":.482,"lens_front_plane_offset":.001})
    if k:
        for src, dst in [(a0,collection(f"04.{k+1} | Projetor simétrico",arms)),(p0,collection(f"11.{k+1} | Duto simétrico",pipes))]:
            for ob in list(src.objects):
                dup=ob.copy()
                dup.name=f"{ob.name} · {k+1}"
                dup.matrix_world=rot@ob.matrix_world
                dst.objects.link(dup)
phase=Matrix.Rotation(math.pi/4,4,"Z")
for ob in arms.all_objects: ob.matrix_world=phase @ ob.matrix_world
bpy.context.view_layer.update()
for ob in C.all_objects: ob.select_set(False)

# Only asset collections are present in the saved file.
audit={"collection":C.name,"mesh_objects":len(C.all_objects),"unique_meshes":len({ob.data for ob in C.all_objects}),
       "emitters":len(arms.children),"ducts":len(pipes.children),"decorative_outlets":endpoints,
       "mount_radius":.98,"mount_z":4.17,"pipe_tube_radius":.244,"continuous_duct_meshes":4,"body_cross_section_scale":1.25,"pipe_deck_radius":2.62,"pipe_deck_z":1.43,
       "refs":{"parts":"../../source/parts.png","assembly":"../../source/assembled.png","exploded":"../../source/exploded.png"}}
tri=0
for ob in C.all_objects:
    ob.data.calc_loop_triangles()
    tri+=len(ob.data.loop_triangles)
audit["triangles"]=tri
audit["quartet_identical"]=all(sum(len(o.data.loop_triangles) for o in ch.objects)==sum(len(o.data.loop_triangles) for o in tree.children[0].objects) for tree in [arms,pipes] for ch in tree.children)
assert audit["quartet_identical"] and tri<5100,(audit["quartet_identical"],tri)
(D/"emitter_duct_QA.json").write_text(json.dumps(audit,indent=2),encoding="utf-8")
bpy.ops.wm.save_as_mainfile(filepath=str(D/"Emitters_Pipes.blend"),compress=True)

# A film-transparent contact render only; camera and lighting are never saved with the assets.
def aim(ob,p): ob.rotation_euler=(Vector(p)-ob.location).to_track_quat("-Z","Y").to_euler()
camd=bpy.data.cameras.new("Preview")
cam=bpy.data.objects.new("Preview",camd);scene.collection.objects.link(cam)
cam.location=(8,-11,7.2);aim(cam,(0,0,3.44));camd.type="ORTHO";camd.ortho_scale=7.5;scene.camera=cam
def lamp(n,p,e,l,c):
    d=bpy.data.lights.new(n,"AREA");d.energy=e;d.shape="DISK";d.size=l;d.color=c
    ob=bpy.data.objects.new(n,d);ob.location=p;scene.collection.objects.link(ob);aim(ob,(0,0,3.25))
lamp("Key",(4,-7,10),1200,6,(.91,.96,1))
lamp("Fill",(-5,-4,7),670,6,(1,.93,.85))
lamp("Rim",(1,6,10),900,6,(.64,.83,1))
world=bpy.data.worlds.new("Cool studio");world.use_nodes=True
node=world.node_tree.nodes.get("Background");node.inputs[0].default_value=(.21,.27,.38,1);node.inputs[1].default_value=.57
scene.world=world
scene.render.engine="CYCLES";scene.cycles.samples=8;scene.cycles.use_denoising=True
scene.view_settings.view_transform="Standard";scene.view_settings.exposure=-.15
scene.render.film_transparent=True;scene.render.resolution_x=530;scene.render.resolution_y=450;scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG";scene.render.image_settings.color_mode="RGBA"
scene.render.filepath=str(D/"Emitters_Pipes_Preview.png")
bpy.ops.render.render(write_still=True)
print("VERIFIED",json.dumps(audit,ensure_ascii=False),flush=True)

