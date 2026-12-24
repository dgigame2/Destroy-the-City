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
face = box('10 - Head block / sloped nasal bridge',head,(-.002,.927,1.397),(1.008,.796,.900),.107)
# Preserve the rear block, cheek accessories, lower chin and nose. Add control cuts solely
# to slope the cream part between the dark fringe and the upper muzzle.
bpy.context.view_layer.objects.active=face
bpy.ops.object.modifier_apply(modifier='Chamfer')
import bmesh
bm=bmesh.new();bm.from_mesh(face.data)
for z in (1.715,1.674,1.628,1.569,1.507,1.448,1.397,1.353,1.295,1.265):
    bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=1e-6,
        plane_co=(0,0,z-face.location.z),plane_no=(0,0,1),clear_inner=False,clear_outer=False)
def smoothstep(t):
    t=max(0,min(1,t))
    return t*t*(3.-2.*t)
for v in bm.verts:
    y,z=v.co.y+face.location.y,v.co.z+face.location.z
    if y<1.208 or z>=1.715 or z<=1.265:continue
    q=smoothstep((1.715-z)/.318) if z>=1.397 else smoothstep((z-1.265)/.132)
    front=max(0.,min(1.,(y-1.208)/.117))
    # Face advances more than the adjacent cheek. The crest sits over the flat
    # pink top, behind its rounded front corner, so the cream edge cannot hang past it.
    v.co.y+=.123*q*(.38+.62*front)
    # Draw the face panel in toward the muzzle near the crest, not at the eye socket.
    v.co.x-=.026*q*front*(1 if v.co.x>0 else -1)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
def band(f):
    a=[(v.co.y+face.location.y,v.co.z+face.location.z) for v in f.verts]
    return min(k[0] for k in a)>=1.207 and max(k[1] for k in a)>1.26 and min(k[1] for k in a)<1.76
for f in bm.faces:f.smooth=band(f)
for e in bm.edges:
    # Blend the cream bridge, but retain hard corners on the rest of the original block.
    adj=list(e.link_faces)
    e.smooth=len(adj)==2 and all(f.smooth for f in adj) and adj[0].normal.dot(adj[1].normal)>.60
bm.to_mesh(face.data);bm.free();face.data.update()
# Define the cut-in nose slots in the solid muzzle itself; no floating graphical squares.
SNOUT_ADVANCE=.12
muzzle=box('11 • Pink muzzle',pink,(-.029,1.326+SNOUT_ADVANCE*.5,1.191),(.954,.437+SNOUT_ADVANCE,.409),.070)
bpy.context.view_layer.objects.active=muzzle
bpy.ops.object.modifier_apply(modifier='Chamfer')
for s in (-1,1):
    x=-.029+.203*s
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,1.535+SNOUT_ADVANCE,1.207))
    b=bpy.context.object;b.dimensions=(.092,.117,.14)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mod=muzzle.modifiers.new('Inset nostril','BOOLEAN');mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=b
    bpy.context.view_layer.objects.active=muzzle
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(b,do_unlink=True)
    box('12 • Nostril interior',nostril,(x,1.482+SNOUT_ADVANCE,1.207),(.081,.013,.127),.007)
for s in (-1,1):
    # Eyes on the bevel-adjacent cheeks, underneath the brow marking.
    x=-.002+.511*s
    eyez=1.594
    ellipse(f'13 • Bead eye {s}',ink,(x,1.075,eyez),(.042,.152,.144),0)
    ellipse(f'14 • Glint {s}',shine,(x+.038*s,1.106,eyez+.043),(.015,.048,.047),0)
    ellipse(f'15 • Cheek {s}',cheek,(x+.003*s,1.007,1.315),(.022,.133,.080),0)
    # Same anatomical placement on back shoulder side; hoof and sockets remain separate.
    x=.27 if s>0 else -.397
    tapered(f'16 • Stub horn {s}',horn,[(x,.794,1.790,.165),(x-.015*s,.795,2.019,.123),(x-.035*s,.81,2.154+(-.010 if s<0 else .0),.052)],5)
# Physically matched ears: generate both from exactly the same orthographic trace.
# The common patch depth and the head center plane guarantee that only occlusion differs.
def mirrored_ear(label,material,outline,hinge_depth,thickness,w):
    shell=[Vector((x,hinge_depth,z)) for x,z in outline]
    for side in (-1,1):
        points=[Vector((-.002+side*(pos.x+.002),pos.y,pos.z)) for pos in shell]
        poly(f'{label}.{side:+d}',material,points,(0,thickness,0),w)
mirrored_ear("17 - Mirrored Ear Rim",head,[(.33,1.720),(.47,1.798),(.79,1.806),(.978,1.754),(.978,1.627),(.822,1.544),(.60,1.545),(.40,1.625)],.815,-.157,.018)
mirrored_ear("18 - Mirrored Ear Inner",earpink,[(.47,1.711),(.595,1.757),(.774,1.757),(.896,1.716),(.900,1.657),(.791,1.596),(.611,1.597)],.825,-.021,.011)
# Cut an inset cavity through just the outer cream shell; lining is behind the rim.
for s in (-1,1):
    key=f'{s:+d}'
    ear=bpy.data.objects["17 - Mirrored Ear Rim."+key]
    pink_insert=bpy.data.objects["18 - Mirrored Ear Inner."+key]
    b=pink_insert.copy();b.data=pink_insert.data.copy();S.collection.objects.link(b)
    for v in b.data.vertices:v.co.y=.788+(v.co.y-.804)*6.0
    bevel=b.modifiers.get('Chamfer')
    if bevel: b.modifiers.remove(bevel)
    shell=ear.modifiers.get('Chamfer')
    if shell:ear.modifiers.remove(shell)
    diff=ear.modifiers.new('Recess','BOOLEAN');diff.operation='DIFFERENCE';diff.solver='EXACT';diff.object=b
    bpy.context.view_layer.objects.active=ear;bpy.ops.object.modifier_apply(modifier=diff.name)
    bpy.data.objects.remove(b,do_unlink=True)
    pink_insert.location.y=-.028
    bev(ear,.010)
# Brow patch follows the upper/front chamfer and then wraps downward.
fore=[(-.45,.985,1.851),(-.315,.91,1.852),(-.102,.94,1.852),(.013,1.029,1.852),
      (.025,1.225,1.852),(.027,1.291,1.77),(-.065,1.293,1.706),(-.36,1.293,1.697),(-.468,1.254,1.77)]
# A UV-divergent edge is modelled as two separate editable colour patches.
poly('19 • Forelock crown',cocoa,fore[:5]+[(-.448,1.228,1.852)],(0,0,.017),.016)
poly('20 - Forelock wrap bevel',cocoa,[(-.418,1.208,1.850),(.037,1.208,1.850),(.070,1.322,1.762),(-.388,1.322,1.762),(-.445,1.263,1.795)],(0,.009,.009),.012)
poly('21 - Forelock front',cocoa,[(-.384,1.326,1.770),(.135,1.326,1.770),(.111,1.326,1.691),(-.094,1.326,1.660),(-.353,1.326,1.678)],(0,.012,0),.013)
# Verify both front/rear-observable structural requests against the generated geometry.
for key in ("18 - Mirrored Ear Inner",):
    a=bpy.data.objects[key+".+1"]
    b=bpy.data.objects[key+".-1"]
    assert len(a.data.vertices)==len(b.data.vertices)
    assert all(any((Vector((-.004-v.co.x,v.co.y,v.co.z))-w.co).length<1e-6 for w in b.data.vertices) for v in a.data.vertices)
assert all(abs(v.co.x-.034)<.090 for o in bpy.context.scene.objects if 'Tail stalk' in o.name for v in o.data.vertices)
assert any(abs(o.location.x-.034)<1e-6 for o in bpy.context.scene.objects if 'Tail tuft' in o.name)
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










