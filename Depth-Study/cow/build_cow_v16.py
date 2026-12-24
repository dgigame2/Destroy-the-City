import bpy, math, sys, json
from mathutils import Vector
from pathlib import Path
P=Path(sys.argv[-1]); P.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
R=Vector((-.62,.7846,0)).normalized()
U=Vector((-.291,-.230,.929)); U=(U-U.dot(R)*R).normalized()
V=R.cross(U)
cx,cy=134.6,200.3
W,H=284,235
def project_at(u,v,axis,val):
    Q=R*((u-cx)/100)+U*((cy-v)/100)
    return Q+V*((val-Q[axis])/V[axis])
def co(s):
    q=[int(s[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((a/12.92 if a<=.04045 else ((a+.055)/1.055)**2.4) for a in q)
def mat(n,h,rough=.42):
    m=bpy.data.materials.new(n);m.diffuse_color=(*co(h),1);m.use_nodes=True
    nd=m.node_tree.nodes.get('Principled BSDF')
    nd.inputs['Base Color'].default_value=(*co(h),1);nd.inputs['Roughness'].default_value=rough
    return m
coat=mat('Warm biscuit coat','EDCCA6')
head=mat('Cream head','F4D7AD')
cocoa=mat('Espresso markings','4B3440')
hoof=mat('Charcoal hooves','34313E')
horn=mat('Apricot horns','F9B845')
pink=mat('Raspberry muzzle','E65084')
cheek=mat('Rosy cheeks','E46083')
earpink=mat('Inner ears','F1769A')
nostril=mat('Recess shadow','A5365A')
ink=mat('Glossy black eyes','21182C',.12)
shine=mat('White eye glints','FFFAEF',.18)
def bind(o,name,m):
    o.name=name;o.data.name=name;o.data.materials.append(m);return o
def bev(o,w,segments=1):
    b=o.modifiers.new('Chamfer','BEVEL');b.width=w;b.segments=segments
    return o
def box(n,m,c,size,w):
    bpy.ops.mesh.primitive_cube_add(size=1,location=c)
    o=bind(bpy.context.object,n,m)
    for v in o.data.vertices:
        for j in range(3):v.co[j]*=size[j]
    return bev(o,w)
def poly(n,m,L,delta,edge=.026):
    a=len(L)
    f=[tuple(range(a)),tuple(reversed(range(a,a*2)))]+[(j,(j+1)%a,a+(j+1)%a,a+j) for j in range(a)]
    me=bpy.data.meshes.new(n);me.from_pydata([Vector(v)+q*Vector(delta) for q in (0,1) for v in L],[],f);me.update()
    o=bpy.data.objects.new(n,me);S.collection.objects.link(o);o.data.materials.append(m)
    import bmesh
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
    if edge:bev(o,edge)
    return o
def paint(n,m,coords,axis,val,thickness=.018,edge=.012):
    a=[0,0,0];a[axis]=thickness
    L=[project_at(u,v,axis,val) for u,v in coords]
    if n.startswith('06'):
        for v in L: v.x=max(-.390,min(.452,v.x)); v.y=max(-.861,min(.515,v.y))
    return poly(n,m,L,a,edge)
def ellipse(n,m,p,r,axis):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=p)
    o=bind(bpy.context.object,n,m)
    for v in o.data.vertices:
        for j in range(3):v.co[j]*=r[j]
    for f in o.data.polygons:f.use_smooth=True
    return o
def tapered(n,m,rings,sides=5,phase=math.pi/4):
    c=[Vector(row[:3]) for row in rings]
    verts=[]
    for i,p in enumerate(c):
        d=(c[min(i+1,len(c)-1)]-c[max(i-1,0)]).normalized()
        q=d.cross(Vector((0,1,0))).normalized(); z=q.cross(d).normalized()
        for j in range(sides):
            h=phase+j*math.tau/sides
            verts.append(p+rings[i][3]*(q*math.cos(h)+z*math.sin(h)))
    K=len(verts)
    f=[tuple(range(sides)),tuple(reversed(range(K-sides,K)))]
    for a in range(0,K-sides,sides):
        f.extend((a+j,a+(j+1)%sides,a+sides+(j+1)%sides,a+sides+j) for j in range(sides))
    import bmesh
    me=bpy.data.meshes.new(n);me.from_pydata(verts,[],f)
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
    me.update();o=bpy.data.objects.new(n,me);S.collection.objects.link(o);o.data.materials.append(m);return o
box('01 • Stocky torso',coat,(.034,-.175,1.143),(1.035,1.59,1.056),.097)
for s in (-1,1):
    for k,y in enumerate((-.66,(.343 if s>0 else .43))):
        x=.37*s
        # Keep the four columns editable. Short bevel tightly follows the reference.
        box(f'02 • Leg {s}/{k}',coat,(x,y,.437),(.354,.341,.614),.024)
        box(f'03 • Hoof {s}/{k}',hoof,(x,y,.099),(.367,.356,.230),.032)
# The markings follow the actual face, rather than being separate chunky brown blocks.
paint('04 • Maple flank mark',cocoa,[(39,94),(56,73),(80,82),(82,98),(98,112),(98,128),(76,132),(70,140),(52,131),(39,113)],0,.549,.016)
paint('05 • Hip dot',cocoa,[(109,138),(115,127),(127,130),(134,142),(126,154),(115,151)],0,.549,.018)
paint('06 • Saddle marking',cocoa,[(72,53),(77,40),(97,25),(121,17),(149,25),(157,33),(149,40),(119,49),(98,63),(87,61)],2,1.666,.009)
poly('07 • Reverse flank marking',cocoa,[(-.487,y,z) for y,z in [(-.73,.90),(-.7,1.10),(-.49,1.26),(-.36,1.18),(-.29,1.04),(-.32,.82),(-.53,.79)]],(-.023,0,0))
tapered('08 • Tail stalk',coat,[(.034,-.924,1.38,.085),(.034,-1.116,1.20,.081),(.034,-1.233,.97,.065)],4)
box('09 • Tail tuft',cocoa,(.034,-1.233,.952),(.23,.22,.245),.033)
# Reference registration: coordinates in original ref3.png at 284x235.
body_parts=list(S.objects)
hcx=-.002
cream=mat('Ref3 head ivory','F4D2AC',.48)
muzzle_pink=mat('Ref3 rose','E65B8D',.48)
muzzle_inset=mat('Ref3 pink nostril walls','A73E5D',.53)
cup_pink=mat('Ref3 pink ear cups','E87091',.45)
warm_patch=mat('Ref3 smile Cheek','E76B92',.50)
eye_black=mat('Ref3 glossy espresso black','241C2A',.17)
high=mat('Ref3 specular glints','FFF6ED',.30)
horn_yellow=mat('Ref3 amber horn','FFBE55',.56)
dark_patch=mat('Ref3 cocoa faceted forelock','4C3645',.52)

def solid(name,material,vs,fs):
    import bmesh
    me=bpy.data.meshes.new(name)
    me.from_pydata(vs,[],fs);me.update()
    b=bmesh.new();b.from_mesh(me)
    bmesh.ops.recalc_face_normals(b,faces=list(b.faces))
    b.to_mesh(me);b.free()
    o=bpy.data.objects.new(name,me); S.collection.objects.link(o);me.materials.append(material)
    return o

# Cheek traced up to its contact with the pink snout. Four lateral sections give
# a real chamfer with a stable outer outline and a continuous volumetric forehead.
near=[(146,52),(190,63),(198,68),(204,78),(207,97),(204,109),(205,141),
      (199,147),(154,134),(146,129),(144,116),(145,83)]
P0=[project_at(u,v,0,.486) for u,v in near]
N=len(P0); vs=[]; pcent=sum(P0,Vector())/N
for x,k in [(-.490,1),(-.412,1.056),(.408,1.056),(.486,1)]:
    vs += [(x,pcent.y+(a.y-pcent.y)*k,pcent.z+(a.z-pcent.z)*k) for a in P0]
fs=[tuple(range(N)),tuple(range(3*N,4*N))]
for k in range(3):
    for j in range(N):
        m=(j+1)%N;fs.append((k*N+j,k*N+m,(k+1)*N+m,(k+1)*N+j))
skull=solid('REF3 | Skull: traced cheek and four-section chamfer',cream,vs,fs)

# Muzzle y=1.206..1.506 solved from the three visible faces in pixels; z fixed by
# y=86 (far top) and y=153 (near bottom). Retain a real beveled solid.
muzzle=box('REF3 | Pink muzzle: independently measured cuboid',muzzle_pink,(.011,1.358,1.220),(.994,.304,.413),.058)
bpy.context.view_layer.objects.active=muzzle;bpy.ops.object.modifier_apply(modifier='Chamfer')
for x in (.132,-.203):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,1.513,1.227))
    b=bpy.context.object;b.dimensions=(.084,.108,.133)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bev(b,.013);bpy.context.view_layer.objects.active=b;bpy.ops.object.modifier_apply(modifier=b.modifiers[-1].name)
    mod=muzzle.modifiers.new('Bored nostril','BOOLEAN');mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=b
    bpy.context.view_layer.objects.active=muzzle;bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(b,do_unlink=True)
    box('REF3 | Recess back',muzzle_inset,(x,1.464,1.227),(.071,.011,.115),.006)

# Eyes and cheek landmark centers projected onto the visible cheek.
for n in (-1,1):
    # Depth and camera-side overlap put these surfaces over the cheek, not in it.
    E=project_at(190.2,91.2,0,.493); E.x=hcx+n*(E.x-hcx)
    B=project_at(182.3,114.0,0,.489); B.x=hcx+n*(B.x-hcx)
    lens=ellipse(f'REF3 | Eye lens {n}',eye_black,E,(.043,.134,.142),0)
    lens.rotation_euler.z=.38*n
    G=project_at(192.8,86.9,0,.530);G.x=hcx+n*(G.x-hcx)
    ellipse(f'REF3 | Eye pearl {n}',high,G,(.011,.047,.048),0)
    ellipse(f'REF3 | Blush {n}',warm_patch,B,(.019,.126,.078),0)

# Individually trace the visible horn landings/peaks, using a shared five-sided section
# but recover their actual lean rather than repeating the old geometry.
for n,sx,rows in [(1,.379,[(176.2,51.1,.143),(174.2,36.0,.125),(172.7,25.3,.065),(173.6,22.2,.045)]),
                  (-1,-.392,[(223.4,35.1,.147),(221.7,20.6,.115),(221.1,10.0,.059),(221.7,7.4,.042)])]:
    pts=[(*project_at(u,v,0,sx),rad) for u,v,rad in rows]
    pts[0]=(pts[0][0],pts[0][1],pts[0][2]-.043,pts[0][3])
    horn_obj=tapered(f'REF3 | Amber horn {n}',horn_yellow,pts,5,phase=.29)
    bev(horn_obj,.010)

# New thick ear cup, shared mirrored sections. Shape traced from near reference;
# slightly favor head/ear occlusion over the impossible demand to match both
# sides exactly from one perspective while preserving bilateral symmetry.
ear=[(.287,1.738),(.458,1.852),(.646,1.833),(.816,1.774),(.980,1.697),
     (.944,1.579),(.772,1.532),(.573,1.558),(.425,1.618)]
inner=[(.425,1.727),(.527,1.796),(.654,1.777),(.798,1.727),(.902,1.671),
       (.876,1.614),(.758,1.567),(.610,1.597),(.508,1.650)]
for n in (-1,1):
    def ring(profile,Y):
        return [(hcx+n*(x+.035*max(0.,min(1.,(x-.49)/.43))-hcx),Y-.10*max(0,x-.54),z+.027+.075*max(0.,min(1.,(x-.49)/.43))) for x,z in profile]
    a=len(ear)
    outer=ring(ear,.836);rim_inner=ring(inner,.845)
    floor=ring(inner,.808);rear=ring(ear,.70)
    f=[]
    for i in range(a):
        j=(i+1)%a;f.extend([(i,j,a+j,a+i),(a+i,a+j,2*a+j,2*a+i),(i,3*a+i,3*a+j,j)])
    f.append(tuple(range(2*a,3*a)));f.append(tuple(range(3*a,4*a)))
    e=solid(f'REF3 | Sculpted ear cup {n}',cream,outer+rim_inner+floor+rear,f)
    e.data.materials.append(cup_pink)
    e.data.polygons[-2].material_index=1
    bev(e,.014)

# Trace the visible dark patch, then ray-sample its relief on the skull from the
# registered camera. The decal-like mark is a closed solid with a .014 relief.
from mathutils.geometry import tessellate_polygon
outline=[(198.3,53.1),(201.0,45.0),(214.7,39.1),(230.0,34.9),(249.5,37.6),
         (259.1,43.9),(263.1,56.8),(262.0,66.6),(228.2,84.0),(221.7,82.7),
         (214.1,72.1),(209.2,62.4),(202.5,57.5)]
def subdiv(a,b,c,level):
    if level==0:return [(a,b,c)]
    ab=(a+b)*.5;bc=(b+c)*.5;ca=(c+a)*.5
    return sum([subdiv(a,ab,ca,level-1),subdiv(ab,b,bc,level-1),subdiv(ca,bc,c,level-1),subdiv(ab,bc,ca,level-1)],[])
zs=[Vector((u,v,0)) for u,v in outline]
bpy.context.view_layer.update()
cen=sum(zs,Vector())/len(zs)
at={};pv=[];pf=[]
def lift(a):
    q=a.copy()
    for i in range(12):
        origin=R*((q.x-cx)/100)+U*((cy-q.y)/100)+V*8
        ok,pt,no,_=skull.ray_cast(origin,-V)
        if ok:return pt+V*.045
        q=q.lerp(cen,.08)
    raise ValueError('Forelock landmark cannot reach skull')
for base in tessellate_polygon([zs]):
    for t in subdiv(*(zs[j] if isinstance(j,int) else j for j in base),3):
        ids=[]
        for v in t:
            key=(round(v.x,5),round(v.y,5))
            if key not in at:at[key]=len(pv);pv.append(lift(v))
            ids.append(at[key])
        pf.append(tuple(ids))
mark=solid('REF3 | Forelock traced and projected onto crown',dark_patch,pv,pf)
for f in mark.data.polygons:f.use_smooth=False
g=mark.modifiers.new('Inlaid thickness','SOLIDIFY');g.thickness=.050;g.offset=-1
head_parts=list(set(S.objects)-set(body_parts))

# Keep export-ready meshes grouped, independently from the photography.
group=bpy.data.collections.new('MODEL / coastal cow');S.collection.children.link(group)
for o in list(S.objects):
    group.objects.link(o)
    for c in list(o.users_collection):
        if c!=group:c.objects.unlink(o)
def aim(obj,c,d):
    obj.location=Vector(c)+Vector(d)
    obj.rotation_euler=(-Vector(d)).to_track_quat('-Z','Y').to_euler()
center=R*((W*.5-cx)/100)+U*((cy-H*.5)/100)
camdata=bpy.data.cameras.new('Reference camera');cam=bpy.data.objects.new('CAM_ref3_LOCKED',camdata);S.collection.objects.link(cam)
aim(cam,center,8*V);camdata.type='ORTHO';camdata.ortho_scale=W/100; S.camera=cam
S.world=bpy.data.worlds.new('Neutral studio'); S.world.use_nodes=True
S.world.node_tree.nodes['Background'].inputs[0].default_value=(.29,.36,.52,1)
S.world.node_tree.nodes['Background'].inputs[1].default_value=.67
for name,d,power,size in [('Key',(2.1,2.8,4),235,4.8),('Fill',(4,1.2,1.9),130,5.0),('Rim',(0,-4,4),85,4)]:
    data=bpy.data.lights.new(name,'AREA');data.energy=power;data.shape='DISK';data.size=size
    o=bpy.data.objects.new(name,data);S.collection.objects.link(o);aim(o,(0,0,1),d)
S.render.engine='CYCLES';S.cycles.samples=16;S.cycles.use_denoising=True
S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA';S.render.film_transparent=True
S.render.resolution_x=W;S.render.resolution_y=H;S.render.resolution_percentage=100
S.view_settings.view_transform='Standard';S.view_settings.exposure=-.08
S.render.filepath='//match.png'
for o in bpy.context.selected_objects:o.select_set(False)
for ws in bpy.data.workspaces:
    for scr in ws.screens:
        for area in scr.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.region_3d.view_perspective='CAMERA'
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Cow_Depth.blend'))
def render(n):
    S.render.filepath=str(P/(n+'.png'));bpy.ops.render.render(write_still=True)
render('match')
for o in body_parts:o.hide_render=True
render('head-aligned')
for o in body_parts:o.hide_render=False
# Pad only the right of the image while keeping pixels registered in the original area.
S.render.resolution_x=316;camdata.ortho_scale=3.16
aim(cam,center+R*.16,8*V);render('match-padded')
S.render.resolution_x=S.render.resolution_y=640; camdata.ortho_scale=3.1*640/550
for n,d in [('side',(7,0,.22)),('nose-side',(7,0,0)),('front-square',(0,7,0)),('rear-square',(0,-7,0)),('rear',(0,-7,1.63)),('rear-three-quarter',(-5,-6,2.7))]:
    aim(cam,(0,.12,1.02),d);render(n)
# Geometry/readout derived from evaluated Blender assets.
sc=bpy.context.evaluated_depsgraph_get()
tris=0
for o in group.objects:
    v=o.evaluated_get(sc)
    me=v.to_mesh();me.calc_loop_triangles();tris+=len(me.loop_triangles);v.to_mesh_clear()
(P/'model.json').write_text(json.dumps({'triangles':tris,'mesh_objects':len(group.objects),'match_resolution':[W,H],'source':'source/ref3.png','projection':'orthographic approximately elevation 22 degrees; no automatic interpretation of hidden dimensions'},indent=2))














