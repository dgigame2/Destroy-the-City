import bpy,sys,math
from pathlib import Path
from mathutils import Vector
from math import sin,cos,radians,pi
out=Path(sys.argv[-1]); out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
mat={}
def m(name,h,rough=.49,emit=0):
    x=bpy.data.materials.new(name); x.use_nodes=True
    rgb=tuple((int(h[i:i+2],16)/255+0.055)**2.4/1.055**2.4 for i in (0,2,4))
    x.diffuse_color=(*rgb,1)
    b=x.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value=(*rgb,1);b.inputs['Roughness'].default_value=rough
    if emit:
        b.inputs['Emission Color'].default_value=(*rgb,1);b.inputs['Emission Strength'].default_value=emit
    mat[name]=x
for n,h in [('Lilac','A779C5'),('Face','9D63BB'),('Main','8F60AD'),('Shadows','704B90'),('Belly','B992C6'),('Toe','604379'),('Gold','F6B334'),('Pink','E58EB2'),('Membrane','B588BF'),('Nostril','735282')]:m(n,h)
m('Eye','191520',.26);m('Catchlight','FAF8FD',.32,.3)
root=bpy.data.objects.new('01 Baby Dragon · editable prop',None);sc.collection.objects.link(root)
def assign(obj,name,c):
    obj.name=name;obj.data.name=name;obj.data.materials.append(mat[c]);obj.parent=root
    return obj
def bevel(o,w):
    b=o.modifiers.new('Hand-cut edge','BEVEL');b.width=w;b.segments=1
    return o
def box(name,c,center,sz,w=.05):
    bpy.ops.mesh.primitive_cube_add(size=2,location=center)
    o=bpy.context.object
    for v in o.data.vertices:
        for i in range(3):v.co[i]*=sz[i]/2
    assign(o,name,c)
    return bevel(o,w) if w else o
def mesh(name,c,verts,faces,w=0):
    import bmesh
    d=bpy.data.meshes.new(name);d.from_pydata(verts,[],faces);d.update()
    bm=bmesh.new();bm.from_mesh(d);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(d);bm.free()
    o=bpy.data.objects.new(name,d);sc.collection.objects.link(o);assign(o,name,c)
    return bevel(o,w) if w else o
def poly(name,c,points,delta,be=.015):
    n=len(points);d=Vector(delta)*.5
    vv=[Vector(v)+d*s for s in (-1,1) for v in points]
    ff=[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(name,c,vv,ff,be)
def oval(name,c,xyz,sz):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=xyz)
    o=bpy.context.object
    for v in o.data.vertices:
        for i in range(3):v.co[i]*=sz[i]
    for p in o.data.polygons:p.use_smooth=True
    return assign(o,name,c)
def path(name,c,rows,n=4,be=.018):
    vv=[]
    for j,(a,b,c0,r,w) in enumerate(rows):
        co=Vector((a,b,c0));lo=Vector(rows[max(j-1,0)][:3]);hi=Vector(rows[min(j+1,len(rows)-1)][:3])
        T=(hi-lo).normalized();X=Vector((1,0,0));X=(X-T*X.dot(T)).normalized();Y=T.cross(X).normalized()
        for k in range(n):
            t=(k+.5)*2*pi/n
            vv.append(co+X*(cos(t)*r)+Y*(sin(t)*w))
    ff=[tuple(range(n)),tuple(range(len(vv)-n,len(vv)))]
    for j in range(len(rows)-1):
        ff.extend((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for i in range(n))
    return mesh(name,c,vv,ff,be)
# Main volumes: surfaces flow from the face into a calf-like four-footed body.
box('Torso volume','Main',(0,.93,1.45),(1.54,2.30,1.56),.20)
box('Soft underbody','Belly',(0,.91,.83),(1.32,2.22,.63),.17)
box('Neck','Main',(0,-.22,2.05),(1.31,1.23,1.05),.20)
for i,(z,w,d) in enumerate(((1.77,1.03,.17),(1.37,1.09,.19),(1.02,.94,.18))):
    box('Ventral shield %02d'%i,'Belly',(0,-.250,z),(w,d+.16,.36),.068)
for s in (-1,1):
    for j,(y,height) in enumerate(((.245,1.34),(2.23,1.43))):
        x=s*(.80+.05*j)+.055
        box(f'Leg {s} {j}','Face',(x,y,height/2+.02),(.58+.10*j,.58+.17*j,height),.085)
        box(f'Planted paw {s} {j}','Shadows',(x,y-.10,.147),(.57+.10*j,.75,.294),.038)
        for t in range(3):
            box(f'Claw {s} {j} {t}','Toe',(x+(t-1)*.181,y-.49,.13),(.158,.17,.255),.018)
box('Head, beveled block','Face',(-.02,-.185,2.835),(2.08,1.77,1.58),.155)
box('Muzzle, projecting cube','Face',(-.01,-1.196,2.398),(1.41,.82,.69),.103)
box('Lower jaw','Shadows',(-.009,-1.19,2.10),(1.36,.73,.29),.080)
# True square nostril recesses via boolean.
mz=bpy.data.objects['Muzzle, projecting cube']
for i,x in enumerate((-.42,.43)):
    cut=box('nostril_tool','Nostril',(x,-1.593,2.46),(.14,.21,.15),0)
    bpy.context.view_layer.objects.active=mz
    mod=mz.modifiers.new('Square nostril boolean','BOOLEAN');mod.object=cut
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(cut,do_unlink=True)
    box(f'Inset nostril {i}','Nostril',(x,-1.508,2.46),(.139,.018,.149),0)
for i,x in enumerate((-.655,.553)):
    oval(f'Black glossy eye {i}','Eye',(x,-1.078,2.940),(.197,.073,.244))
    oval(f'Eye catchlight {i}','Catchlight',(x-.038,-1.146,3.015),(.067,.017,.082))
for s in (-1,1):
    ear=[(s*.88,-.58,3.08),(s*1.12,-.60,3.40),(s*1.54,-.58,3.40),(s*1.66,-.58,3.13),(s*1.47,-.58,2.94),(s*1.08,-.58,2.96)]
    d=Vector((.30,.35,.44) if s==1 else (.13,.225,.47))
    ear=[Vector(p)+d for p in ear]
    poly(f'Shell ear {s}','Lilac',ear,(0,.29,0),.042)
    ear2=[(s*1.06,-.732,3.09),(s*1.22,-.732,3.29),(s*1.47,-.732,3.30),(s*1.54,-.732,3.14),(s*1.39,-.732,3.04),(s*1.11,-.732,3.05)]
    ear2=[Vector(p)+d for p in ear2]
    # Inside attachment bridges the shell recess back to the head.
    p=Vector((s*.98,-.39,3.34))
    k=ear[0]
    path(f'Ear root {s}','Face',[(*p,.12,.13),(*k,.14,.14)],4,.018)
    poly(f'Inset pink ear {s}','Pink',ear2,(0,.044,0),.02)
    path(f'Golden bent horn {s}','Gold',[(s*.60,-.225,3.50,.32,.37),(s*.62,-.11,3.80,.29,.35),(s*.69,.06,4.03,.27,.30),(s*.76,.29,4.13,.20,.24),(s*.80,.42,4.32,.145,.15)],4,.026)
for j,y in enumerate((-.55,.28,.98,1.55,2.07)):
    z=3.55 if j<2 else 2.14
    poly(f'Dark lilac spine {j}','Shadows',[(0,y-.16,z-.08),(0,y-.07,z+.33),(0,y+.10,z+.36),(0,y+.20,z-.06)],(.30-.025*j,0,0),.016)
# Tail uses the same outline for its stepped upper and pale underside.
path('Curled tapered tail','Main',[(0,2.04,1.19,.49,.44),(.05,2.63,.91,.42,.38),(.13,3.27,.61,.36,.29),(.17,3.78,.59,.31,.27),(.21,4.19,.66,.28,.23),(.25,4.68,.85,.22,.20),(.25,4.93,1.05,.144,.153)],6,.025)
path('Tail pale keel','Belly',[(0,2.24,.87,.35,.12),(.06,2.67,.61,.32,.13),(.13,3.28,.36,.27,.11),(.17,3.79,.38,.24,.11),(.21,4.19,.48,.18,.08),(.24,4.67,.71,.105,.06)],6,.013)
for j,(y,z) in enumerate(((2.72,1.10),(3.46,.77),(4.12,.82),(4.63,.98))):
    x=.065+.060*j
    poly(f'Tail spine {j}','Shadows',[(x,y-.14,z-.13),(x,y-.03,z+.11),(x,y+.12,z+.12),(x,y+.17,z-.13)],(.21,0,0),.013)
# Two matching thick bat wings; spars and scalloped membrane make connected volumes.
for s in (-1,1):
    wing=[(.67,.52,1.79),(.94,.88,2.02),(1.074,1.25,2.58),(1.074,2.22,2.65),(1.074,3.37,2.08),(1.074,3.30,1.94),(1.074,2.40,2.22),(1.074,2.72,1.61),(1.074,2.60,1.52),(1.074,1.97,1.91),(1.074,1.93,1.28),(1.074,1.72,1.25),(1.074,1.40,1.73),(.88,.62,1.62)]
    poly(f'Wing scallop silhouette {s}','Main',[(s*x,y,z) for x,y,z in wing],(.16,0,0),.036)
    # Continuous membrane integrated behind the lilac spars.
    panel=[(1.163,1.20,2.46),(1.163,2.21,2.54),(1.163,3.20,2.04),(1.163,2.39,2.29),(1.163,2.56,1.68),(1.163,1.97,1.99),(1.163,1.83,1.38),(1.163,1.39,1.86),(1.163,1.09,1.94)]
    poly(f'Wing inset membrane {s}','Membrane',[(s*x,y,z) for x,y,z in panel],(.095,0,0),.025)
    for i,(y,z) in enumerate(((2.56,1.64),(1.84,1.36))):
        path(f'Wing rib {s} {i}','Main',[(s*1.22,1.32,2.43,.045,.060),(s*1.22,y,z,.034,.049)],4,.012)
    path(f'Shoulder wing arm {s}','Main',[(s*.52,.49,1.62,.16,.16),(s*.79,.78,1.83,.16,.16),(s*1.08,1.24,2.46,.145,.14)],4,.025)
# Camera projection is pinned by the head front and side edges: rise/run .265 and -.433.
world=bpy.data.worlds.new('Neutral blue-gray studio');sc.world=world;world.use_nodes=True
world.node_tree.nodes.get('Background').inputs[0].default_value=(.29,.32,.38,1)
world.node_tree.nodes.get('Background').inputs[1].default_value=.52
sc.render.engine='CYCLES';sc.cycles.samples=10;sc.cycles.use_denoising=True;sc.cycles.max_bounces=4
sc.render.film_transparent=True;sc.render.resolution_percentage=100
sc.render.resolution_x=1152;sc.render.resolution_y=864
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
for label,loc,energy,diam,target in [('Key',(-3,-6,10),1150,7,(0,0,2)),('Fill',(5,-2,6),500,7,(0,0,1.9)),('Rim',(1,6,8),900,7,(0,1,2))]:
    d=bpy.data.lights.new(label,'AREA');d.energy=energy;d.shape='DISK';d.size=diam
    o=bpy.data.objects.new(label,d);sc.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def camera(name,dir,center=None,scale=9.216,pix=(503,705)):
    d=bpy.data.cameras.new(name);d.type='ORTHO';d.ortho_scale=scale
    o=bpy.data.objects.new(name,d);sc.collection.objects.link(o)
    f=Vector(dir).normalized();q=(-f).to_track_quat('-Z','Y')
    o.rotation_euler=q.to_euler()
    if center is None:
        V=scale/1152
        center=q@Vector(((576-pix[0])*V,(pix[1]-432)*V,0))
    o.location=Vector(center)+f*16
    return o
al=math.asin(math.sqrt(.265*.433));az=math.atan(.265/math.sin(al))
match=camera('Camera · LOCKED reference match',(sin(az)*cos(al),-cos(az)*cos(al),sin(al)))
side=camera('Camera · side',(1,0,.04),(0,1.48,2.17),8.05)
rear=camera('Camera · rear',(0,1,.13),(0,.54,2.22),7.20)
off=camera('Camera · back three quarter',(1,1,.48),(0,1.38,2.20),8.05)
# Pack the original reference into a camera background for editable inspection.
ri=bpy.data.images.load(str(out.parents[1]/'source'/'ref2.png'),check_existing=True);ri.pack()
match.data.show_background_images=True
bg=match.data.background_images.new();bg.image=ri;bg.alpha=.28;bg.display_depth='FRONT'
sc.camera=match
bpy.ops.object.select_all(action='DESELECT')
for ob in sc.objects:
    if ob.type=='MESH':ob.select_set(False)
root['Reference']='ref2.png; Depth Anything V2 Small, aligned 1152×864'
root['Depth landmarks']='Muzzle 4.526; near side 4.432; wing 3.238; tail 2.600'
root['Assumptions']='Inferred orthographic match, mirrored hidden side, arbitrary world scale.'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'BabyDragon_Depth.blend'))
for name,o in [('match',match),('side',side),('rear',rear),('rear-3quarter',off)]:
    sc.camera=o;sc.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)

