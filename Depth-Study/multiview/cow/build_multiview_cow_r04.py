import bpy, bmesh, math, sys, json
from pathlib import Path
from mathutils import Vector
D=Path(sys.argv[-1]); D.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene
def color(h):
    q=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(a/12.92 if a<=.04045 else ((a+.055)/1.055)**2.4 for a in q)
def mat(n,h,r=.47):
    m=bpy.data.materials.new(n);m.diffuse_color=(*color(h),1);m.use_nodes=True
    d=m.node_tree.nodes.get('Principled BSDF')
    d.inputs['Base Color'].default_value=(*color(h),1);d.inputs['Roughness'].default_value=r
    return m
coat=mat('01 Vanilla hide','EAC7A4'); cream=mat('02 Head ivory','F3D1AC')
patch=mat('03 Cocoa patches','4A363F')
hoof=mat('04 Charcoal hooves','363139')
gold=mat('05 Honey horns','F8B84F')
rose=mat('06 Rose muzzle','E76391')
deep=mat('07 Nose recess','AD4064')
petal=mat('08 Rose ear / blush','E97799')
eye=mat('09 Dark glossy lens','281E29',.20);pixel=mat('10 Eye pearl','FFF4E5',.25)
def group(n):
    c=bpy.data.collections.new(n);S.collection.children.link(c);return c
torso=group('01 Torso and markings'); limbs=group('02 Legs and hooves'); tail=group('03 Tail'); head=group('04 Head and face'); ears=group('05 Ears and horns')
def attach(o,c):
    c.objects.link(o)
    for C in list(o.users_collection):
        if C!=c:C.objects.unlink(o)
def normals(o):
    m=o.data;b=bmesh.new();b.from_mesh(m);bmesh.ops.recalc_face_normals(b,faces=list(b.faces));b.to_mesh(m);b.free();m.update()
def mesh(n,m,c,verts,fs):
    data=bpy.data.meshes.new(n);data.from_pydata(verts,[],fs);data.update()
    o=bpy.data.objects.new(n,data);c.objects.link(o);normals(o);data.materials.append(m);return o
def bevel(o,w,segments=1):
    if w:
        b=o.modifiers.new('Soft facet','BEVEL');b.width=w;b.segments=segments
    return o
def box(n,m,c,p,size,w,segments=1):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    o=bpy.context.object;o.name=n;o.data.name=n
    for v in o.data.vertices:
        for i in range(3):v.co[i]*=size[i]
    o.data.materials.append(m);attach(o,c);return bevel(o,w,segments)
def ellipse(n,m,c,p,r):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18 if n.startswith('Eye') else 12,ring_count=9 if n.startswith('Eye') else 7,location=p)
    o=bpy.context.object;o.name=n;o.data.name=n
    for v in o.data.vertices:
        for i in range(3):v.co[i]*=r[i]
    for f in o.data.polygons:f.use_smooth=True
    o.data.materials.append(m);attach(o,c);return o
def shell(n,m,c,rows,w=0):
    N=len(rows[0]); vs=sum([list(row) for row in rows],[])
    fs=[tuple(range(N)),tuple(range(N*(len(rows)-1),len(vs)))]
    for i in range(len(rows)-1):
        for j in range(N):
            k=(j+1)%N;fs.append((i*N+j,i*N+k,(i+1)*N+k,(i+1)*N+j))
    return bevel(mesh(n,m,c,vs,fs),w)
def plate(n,m,c,p,d,w):
    return shell(n,m,c,[p,[tuple(Vector(x)+Vector(d)) for x in p]],w)
def yz(x,y):return ((x-806)/100,(402-y)/100)
# Measured side width x695..922, front width x196..380, top width y557..742.
box('Torso · broad chamfered shell',coat,torso,(0,.023,1.814),(1.844,2.266,1.676),.147)
# Use independently traced motifs. Thickness is just enough to cast the original soft edge.
big=[(721,225),(756,185),(787,185),(805,211),(835,222),(834,249),(824,259),(796,268),(780,284),(742,282),(722,260)]
small=[(857,263),(866,244),(883,244),(898,264),(887,282),(870,282)]
for sig in (-1,1):
    for pts,n in [(big,'Broad flank patch'),(small,'Flank spot')]:
        P=[(sig*.918,*yz(x,y)) for x,y in pts]
        plate(n+f' {sig:+}',patch,torso,P,(.042*sig,0,0),.016)
top=[(747,611),(769,566),(816,564),(840,587),(852,613),(835,663),(847,708),(833,732),(781,730),(752,685)]
P=[(-(v-648)/100,(u-806)/100,2.649) for u,v in top]
plate('Broad crown saddle patch',patch,torso,P,(0,0,.046),.015)
for i,pts in enumerate([[(222,665),(238,655),(255,666),(255,686),(237,696),(219,684)],[(320,607),(338,597),(355,608),(355,627),(338,639),(318,629)]]):
    P=[((u-288)/100,-1.110,(826-v)/100) for u,v in pts]
    plate('Rear flank badge '+str(i+1),patch,torso,P,(0,-.044,0),.013)

for sx in (-1,1):
    for y,n in [(-.729,'Rear'),(.775,'Front')]:
        sign=f'{n} {sx:+}'
        box(sign+' leg',coat,limbs,(sx*.595,y,.687),(.531,.532,.754),.042)
        box(sign+' charcoal hoof',hoof,limbs,(sx*.595,y,.192),(.556,.553,.384),.046)
# Preserve the square dogleg and separate tapered tuft, fully seated at body and tip.
tail_trace=[(699,169),(699,194),(648,239),(647,264),(625,261),(626,227)]
plate('Tail square bent stalk',coat,tail,[(-.113,*yz(u,v)) for u,v in tail_trace],(.226,0,0),.022)
tuft=[(615,257),(648,260),(651,307),(643,315),(615,313),(610,304)]
plate('Tail cocoa tip',patch,tail,[(-.22,*yz(u,v)) for u,v in tuft],(.44,0,0),.047)

# Four leveled cross sections close the skull, matched to the side view and top span.
prof=[(918,107),(939,100),(977,99),(1006,101),(1019,111),(1031,131),
      (1041,153),(1038,167),(1032,213),(1027,237),(1015,245),(924,244),(916,235),(915,192),(914,130)]
A=[Vector(yz(u,v)) for u,v in prof]; cent=sum(A,Vector((0,0)))/len(A)
rows=[]
for x,k in [(-.847,.909),(-.738,1),(.738,1),(.847,.909)]:
    rows.append([(x,*(cent+(a-cent)*k)) for a in A])
skull=shell('Head block · traced stepped forehead and cheek',cream,head,rows,.029)
# Two actual planar cheek/forehead chamfers expose eye and blush in straight front view.
# They trim only the two front outside corners, not the body, back, or central forelock.
b=bmesh.new();b.from_mesh(skull.data)
for sx in (-1,1):
    bmesh.ops.bisect_plane(b,geom=list(b.verts)+list(b.edges)+list(b.faces),dist=1e-7,
        plane_co=(sx*2.006,0,0),plane_no=(sx,.630,0),clear_inner=False,clear_outer=True)
    e=[e for e in b.edges if e.is_boundary]
    bmesh.ops.holes_fill(b,edges=e)
bmesh.ops.recalc_face_normals(b,faces=list(b.faces));b.to_mesh(skull.data);b.free();skull.data.update()
# Compact front muzzle: projected height averaged across two contradictory source views,
# while the forward extent and ground registration follow the side and top images.
muzzle=box('Muzzle · pink bevelled shell',rose,head,(0,2.427,1.993),(1.374,.574,.799),.108,2)
bpy.context.view_layer.objects.active=muzzle;bpy.ops.object.modifier_apply(modifier=muzzle.modifiers[0].name)
for sx in (-1,1):
    x=.272*sx
    b=box('Temporary nostril cutter',deep,head,(x,2.715,1.929),(.174,.232,.239),.034,2)
    bpy.context.view_layer.objects.active=b;bpy.ops.object.modifier_apply(modifier=b.modifiers[0].name)
    mod=muzzle.modifiers.new('Recessed nostril','BOOLEAN');mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=b
    bpy.context.view_layer.objects.active=muzzle;bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(b,do_unlink=True)
    box('Nostril inner '+str(sx),deep,head,(x,2.602,1.929),(.151,.028,.205),.024,2)
    E=ellipse('Eye black glass '+str(sx),eye,head,(.748*sx,1.993,2.457),(.065,.166,.211))
    E.rotation_euler.z=.53*sx
    gl=ellipse('Glint pearl '+str(sx),pixel,head,(.796*sx,2.046,2.558),(.018,.061,.062));gl.rotation_euler.z=.53*sx
    blush=ellipse('Rosy cheek '+str(sx),petal,head,(.825*sx,1.878,2.092),(.026,.154,.110));blush.rotation_euler.z=.53*sx

# The tuft has a projectable rectangular crown, a turned forehead lip, and seated rear thickness.
fore=[(980,96),(1003,93),(1013,95),(1024,104),(1034,114),(1040,127),(1038,139),
      (1028,142),(1017,126),(1008,116),(998,109),(982,105)]
FP=[(.515,*yz(u,v)) for u,v in fore]
plate('Dark forelock · crown and forehead',patch,head,FP,(-1.03,0,0),.073)
# Attach both symmetric ear cups with a true recessed pink inner surface.
rim=[(.783,2.800),(1.070,2.928),(1.391,2.924),(1.459,2.867),(1.460,2.605),
     (1.203,2.390),(.908,2.368),(.795,2.494)]
inner=[(.880,2.750),(1.073,2.821),(1.354,2.819),(1.367,2.784),(1.367,2.635),
       (1.166,2.476),(.939,2.458),(.884,2.537)]
for sx in (-1,1):
    def ring(vals,depth):
        return [(x*sx,depth-.225*max(0,x-.80),z) for x,z in vals]
    a=len(rim)
    V=ring(rim,1.645)+ring(inner,1.649)+ring(inner,1.598)+ring(rim,1.350)
    F=[]
    for i in range(a):
        j=(i+1)%a;F.extend([(i,j,a+j,a+i),(a+i,a+j,2*a+j,2*a+i),(i,3*a+i,3*a+j,j)])
    F.extend([tuple(range(2*a,3*a)),tuple(range(3*a,4*a))])
    o=mesh(f'Ear cup {sx:+}',cream,ears,V,F);o.data.materials.append(petal);o.data.polygons[-2].material_index=1;bevel(o,.026)
    # Square-cut horn, tapered and angled outward. The base sits just inside the head.
    rows=[]
    for zz,cx,cy,wx,wy in [(2.976,.535,1.492,.331,.307),(3.072,.545,1.482,.337,.314),
                           (3.273,.581,1.468,.238,.233),(3.442,.602,1.457,.141,.149)]:
        rows.append([(sx*(cx+i*wx/2),cy+j*wy/2,zz) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    shell(f'Honey horn {sx:+}',gold,ears,rows,.032)

# Keep scales honest: same units on all four true ortho cameras, with the existing
# registration of reference ground lines and side/top alignment.
C=group('90 Cameras and lighting')
def camera(n,center,direction,scale,up=None):
    data=bpy.data.cameras.new(n);o=bpy.data.objects.new(n,data);C.objects.link(o)
    d=Vector(direction);o.location=Vector(center)+d*12;o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
    if up:
        from mathutils import Matrix
        Z=d.normalized();Y=Vector(up);X=Y.cross(Z);o.rotation_euler=Matrix((X,Y,Z)).transposed().to_quaternion().to_euler()
    data.type='ORTHO';data.ortho_scale=scale;return o
cams={}
# All cameras produce a 576x432 transparent image with 100 px/Blender unit.
cams['front']=camera('01 Front',(0,0,1.86),(0,1,0),5.76)
cams['side']=camera('02 Side',(.0,.58,1.86),(1,0,0),5.76)
cams['rear']=camera('03 Rear',(0,0,1.78),(0,-1,0),5.76)
cams['top']=camera('04 Top',(0,.58,0),(0,0,1),5.76,(-1,0,0))
cams['three-quarter']=camera('05 Presentation',(0,.46,1.52),(1.05,1.75,1.0),5.43)
S.world=bpy.data.worlds.new('Studio neutral');S.world.use_nodes=True
b=S.world.node_tree.nodes['Background'];b.inputs[0].default_value=(.29,.36,.52,1);b.inputs[1].default_value=.73
def lamp(n,d,energy,size,tint=(1,1,1)):
    a=bpy.data.lights.new(n,'AREA');a.energy=energy;a.shape='DISK';a.size=size;a.color=tint
    o=bpy.data.objects.new(n,a);C.objects.link(o);base=Vector((0,.4,1.5));o.location=base+Vector(d)
    o.rotation_euler=(base-o.location).to_track_quat('-Z','Y').to_euler()
lamp('Key',(3.5,4.5,6),610,5,(1,.90,.80));lamp('Fill',(-4,3,1),320,6,(.82,.89,1))
lamp('Back',(1,-4,3.6),230,5);lamp('Blue reflected',(5,-2,1),68,6,(.84,.91,1))
S.render.engine='CYCLES';S.cycles.samples=16;S.cycles.use_denoising=True
S.render.resolution_x=576;S.render.resolution_y=432;S.render.resolution_percentage=100
S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA';S.render.film_transparent=True
S.view_settings.view_transform='Standard';S.view_settings.exposure=-.17
S.camera=cams['three-quarter'];S.render.filepath='//render-'
for o in list(bpy.context.selected_objects):o.select_set(False)
for ws in bpy.data.workspaces:
    for scr in ws.screens:
        for area in scr.areas:
            if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA'
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Cow_Multiview.blend'))
for name,o in cams.items():
    S.camera=o
    S.render.filepath=str(D/(name+'.png'))
    bpy.ops.render.render(write_still=True)
de=bpy.context.evaluated_depsgraph_get()
tri=0; invalid=[]; meshes=[o for o in S.objects if o.type=='MESH']
for o in meshes:
    k=o.evaluated_get(de);m=k.to_mesh();m.calc_loop_triangles();tri+=len(m.loop_triangles)
    b=bmesh.new();b.from_mesh(m)
    err=sum(not e.is_manifold for e in b.edges); b.free(); k.to_mesh_clear()
    if err:invalid.append((o.name,err))
data={'triangles':tri,'editable_parts':len(meshes),'non_manifold_edges':invalid,
      'scale':'100 px per Blender unit on the four registered orthos','ground_plane':0,
      'width_body':1.844,'length_body':2.266,'height_body':1.676,
      'source_variation':'Muzzle/chin have about 8px vertical disagreement between front and side; balanced in solid geometry.'}
(D/'mesh-audit.json').write_text(json.dumps(data,indent=2),encoding='utf-8')




