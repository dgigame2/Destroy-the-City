# Blender 5.x / Shark rebuilt from four aligned orthographic views.
# Physical axes X nose-to-tail, Y symmetric width and Z up.
import bpy,bmesh,math,json,sys
from pathlib import Path
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).parent
D=ROOT/sys.argv[-1];D.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
S=bpy.context.scene;S.render.engine='CYCLES';S.cycles.samples=11;S.cycles.use_denoising=True
S.render.image_settings.color_mode='RGBA';S.render.image_settings.file_format='PNG';S.render.film_transparent=True;S.render.resolution_percentage=100
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast'
S.world.use_nodes=True;S.world.node_tree.nodes['Background'].inputs[0].default_value=(.18,.25,.37,1);S.world.node_tree.nodes['Background'].inputs[1].default_value=.47
def xyz(u,y,v): return ((u-826)/100,y,(330-v)/100)
def mat(n,hex,r=.46,em=0):
    m=bpy.data.materials.new(n);m.use_nodes=True
    c=[int(hex[k:k+2],16)/255 for k in (0,2,4)]
    c=tuple(((a+.055)/1.055)**2.4 if a>.04045 else a/12.92 for a in c)+(1,)
    m.diffuse_color=c
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=c;p.inputs['Roughness'].default_value=r
    p.inputs['Emission Color'].default_value=c;p.inputs['Emission Strength'].default_value=em
    return m
blue=mat('Azul oceano','6497B4')
roof=mat('Azul no topo e nas aletas','71A9C4')
belly=mat('Marfim sob o corpo','E9E0CB')
gum=mat('Interior rosa acetinado','A74757',.54,.068)
deep=mat('Fundo da boca vinho','552935',.56,.08)
enamel=mat('Dentinhos marfim','F1E6D0',.44,.095)
black=mat('Olho preto brilhante','12151B',.105)
eyeRim=mat('Base dos olhos','28516E',.40)
shine=mat('Brilho dos olhos','FFF8ED',.2,.33)
gill=mat('Dentro das guelras','315B74',.6)
nost=mat('Narinas azul escuro','49758A',.57)
ASSET=bpy.data.collections.new('TUBARAO | malhas editaveis montadas');S.collection.children.link(ASSET)
TOOLS=bpy.data.collections.new('MOLDES | recortes nao renderizaveis');S.collection.children.link(TOOLS)
def mesh(n,V,F,mats,ids=None,coll=None):
    me=bpy.data.meshes.new(n);me.from_pydata(V,[],F);me.update()
    for m in mats:me.materials.append(m)
    if ids is not None:
        for i,p in enumerate(me.polygons):p.material_index=ids[i]
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new(n,me);(coll or ASSET).objects.link(o)
    return o
def profile(n,p,offset,mats,edge=None,coll=None):
    L=len(p);off=Vector(offset)
    V=p+[tuple(Vector(v)+off) for v in p]
    F=[tuple(range(L)),tuple(range(L,L*2))]+[(i,(i+1)%L,(i+1)%L+L,i+L) for i in range(L)]
    ids=None if edge is None else [0,0]+[edge(i) for i in range(L)]
    return mesh(n,V,F,mats,ids,coll)
def shell(n,rings,mc=(blue,roof,belly),fill_blue=False):
    # 10 closed points per band. Each tuple gives side & top correspondences:
    # roof X, lowest X (tilts only snout), half width, roof screen Y,
    # upper bevel, paint seam Y, base screen Y, lower bevel.
    V=[]
    for X,X0,w,T,b,P,B,d in rings:
        S=T+b
        A=B-d
        tx=[]
        Y=[-w+b/101,w-b/101,w,w,w,w-d/120,-w+d/120,-w,-w,-w]
        Z=[T,T,S,P,A,B,B,A,P,S]
        tx=[X+(X0-X)*(z-T)/max(1,B-T) for z in Z]
        V.extend(xyz(a,y,z) for a,y,z in zip(tx,Y,Z))
    L=10;F=[];I=[]
    # preserve the distinct paint bands on the two endcaps
    for quad,j in zip([(0,1,2,9),(9,2,3,8),(8,3,4,7),(7,4,5,6)],[1,0,2,2]):
        F.append(quad);I.append(j)
    i0=(len(rings)-1)*L
    for quad,j in zip([(0,1,2,9),(9,2,3,8),(8,3,4,7),(7,4,5,6)],[1,0,2,2]):
        F.append(tuple(i0+i for i in quad));I.append(j)
    for r in range(len(rings)-1):
        for j in range(L):
            k=(j+1)%L
            F.append((r*L+j,r*L+k,(r+1)*L+k,(r+1)*L+j))
            I.append(1 if j in (0,1,9) else (2 if j in (3,4,5,6,7) else 0))
    return mesh(n,V,F,list(mc),I)
# Independently editable, overlapping by <= 1px at only hidden joint planes.
# Bilateral bulk and head measured from top; height, taper and paint from side.
head=shell('01 | Cabeca chanfrada e focinho',[
    (556,575,.376,231,5,257,283,4),
    (574,589,.404,225,5,259,285,4),
    (594,607,.445,219,6,265,286,6),
    (615,622,.487,215,8,270,285,6),
    (627,632,.510,212,9,277,284,5),
    (654,654,.545,209,10,280,288,8),
    (670,670,.670,199,15,290,315,10),
])
# Head/torso share a long architectural seam but not exposed pegs.
body=shell('02 | Tronco largo com barriga',[
    (670.0,670.0,.670,199,15,291,329,12),
    (682,682,.674,199,15,297,330,12),
    (849,849,.673,199,15,298,330,12),
    (861,861,.669,199,15,298,330,12),
    (877,877,.553,212,12,297,321,12),
])
tailbase=shell('03 | Pedunculo de cauda',[
    (875,875,.565,211,11,297,320,10),
    (895,895,.490,217,9,294,316,10),
    (928,928,.405,224,7,285,303,8),
    (942,942,.359,226,7,279,299,8),
    (980,980,.248,234,6,277,286,6),
    (1007,1007,.160,240,5,274,281,5),
    (1025,1025,.117,244,4,273,277,3),
])
def dorsal(n,xy,half):
    q=[xyz(x,-half,z) for x,z in xy]
    return profile(n,q,(0,2*half,0),[blue,roof],lambda j:1 if j in (0,1,2) else 0)
dorsal('04 | Dorsal principal',[(744,201),(782,145),(828,132),(821,173),(834,201)],.101)
dorsal('05 | Segunda dorsal',[(926,225),(951,203),(962,206),(966,233)],.077)
dorsal('06 | Cauda assimetrica',[(1003,242),(1059,181),(1097,170),(1093,197),(1075,200),(1080,215),(1055,258),(1069,303),(1078,306),(1081,334),(1058,333),(1010,283)],.101)
# Pectoral tops traced from ortho panels. Each slopes away from the body.
def sidefin(n,side,path,g,thick,mats):
    q=[((x-826)/100,side*y,g(x,y)) for x,y in path]
    return profile(n,q,(0,0,-thick),mats)
pec=[(713,.608),(768,.603),(780,.658),(791,1.100),(802,1.571),(769,1.577),(729,1.060)]
def finz(x,y): return .475-(y-.61)*.463-.025*((x-715)/85)
for side,key in [(-1,'D'),(1,'E')]:
    sidefin('07 | Peitoral '+key,side,pec,finz,.108,[roof,blue])
    sidefin('08 | Pelvica '+key,side,[(874,.497),(902,.651),(916,.597),(912,.442),(886,.486)],
           lambda x,y:.226-(y-.49)*.42,.099,[belly])
dorsal('09 | Pequena nadadeira inferior',[(952,286),(978,279),(983,308),(970,312)],.098).data.materials[0]=belly
# One solid lower jaw: closed bottom, ivory exterior and one contiguous pink U basin.
jaw_sections=[
    # X, 1/2 width, inner floor (side y), outer rim (side y), underside (side y)
    (594,.329,305,299,313),
    (601,.377,306,299,316),
    (620,.455,306,295,320),
    (641,.525,301,290,320),
    (663,.614,294,284,328),
    (678,.637,287,282,329),
    (695,.646,298,289,329),
]
YROW=(-1,-.77,-.59,0,.59,.77,1)
JV=[];JF=[];JI=[];K=len(YROW)
for X,w,bas,lipp,bot in jaw_sections:
    for u in YROW:
        # The inner floor is a real depression. Corner tops expose ivory lip,
        # not a separate paper-thin panel; the front nose edge is rolled up.
        f=abs(u)
        z=(bas+(.35 if X<610 else 0)) if f<=.59 else (bas*.39+lipp*.61 if f<=.77 else lipp)
        if X==594:z=lipp
        JV.append(xyz(X,w*u,z))
    JV.extend(xyz(X,w*u,bot-3*abs(u)) for u in YROW)
for r in range(len(jaw_sections)-1):
    a=r*2*K;b=(r+1)*2*K
    for j in range(K-1):
        JF.extend([(a+j,a+j+1,b+j+1,b+j),(a+K+j,b+K+j,b+K+j+1,a+K+j+1)])
        JI.extend([(1 if j in (1,2,3,4) and 0<r<5 else 0),0])
    JF.extend([(a,b,b+K,a+K),(a+K-1,a+2*K-1,b+2*K-1,b+K-1)]);JI.extend([0,0])
for r in (0,len(jaw_sections)-1):
    a=r*2*K
    for j in range(K-1):JF.append((a+j,a+K+j,a+K+j+1,a+j+1));JI.append(0)
jaw=mesh('10 | Mandibula inteira e piso rosa',JV,JF,[belly,gum],JI)
# Recessed inside/back volume behind the visible oral rim, fully inside the cheek.
n=18;V=[];face=[]
for X,W,c,up,down in [(637,.443,291,12,11),(662,.521,294,12,12),(683,.526,296,11,11)]:
    for j in range(n):
        t=math.tau*j/n;k=math.cos(t);V.append(xyz(X,W*math.sin(t),c-(up if k>=0 else down)*k))
face.extend([tuple(range(n)),tuple(range(n*2,n*3))])
for r in range(2):
    for i in range(n):
        j=(i+1)%n;face.append((r*n+i,r*n+j,(r+1)*n+j,(r+1)*n+i))
back=mesh('11 | Palato recuado',V,face,[deep])
# Anatomical fixed arches; position and dimension of each little tetrahedral
# wedge is sampled from its jaw so there are no floating bases or visible pegs.
bpy.context.view_layer.update();DG=bpy.context.evaluated_depsgraph_get()
trees={q:BVHTree.FromObject(q,DG) for q in (head,jaw)}
tooth_report=[]
def toothPoint(o,x,y,upper):
    T=trees[o];ray=Vector((0,0,1 if upper else -1))
    return T.ray_cast(Vector((x,y,.340 if upper else .680)),ray,.58)[0]
def tooth(i,y,w,h,upper):
    f=abs(y)
    x=(-2.471 if upper else -2.307)+(.128 if upper else .207)*(f/.43)**2
    o=head if upper else jaw
    Q=toothPoint(o,x,y,upper)
    if Q is None and upper:Q=trees[o].ray_cast(Vector((x,y,.22)),Vector((0,0,1)),.49)[0]
    assert Q is not None,(i,y,upper,x)
    A=[];roots=[]
    s=1 if upper else -1
    for k in (-1,1):
        Y=y+k*w/2
        X=x+.025*((abs(Y)/.43)**2-(f/.43)**2)
        P=toothPoint(o,X,Y,upper)
        if P is None:P=Vector((X,Y,Q.z))
        A.append(P+Vector((0,0,.003*s)))
        point=P+Vector((.009,0,.022*s))
        R,N,_,_=trees[o].find_nearest(point)
        if (point-R).dot(N)>-.012:point=R-N*.022
        roots.append(point)
    tip=Q+Vector((.018 if upper else .007,-.016*y,-s*h))
    v=[roots[0],roots[1],A[0],A[1],tip,roots[0]+Vector((.041,0,0)),roots[1]+Vector((.041,0,0))]
    faces=[(0,1,3,2),(2,3,4),(2,4,5,0),(3,1,6,4),(5,4,6),(0,5,6,1)]
    T=mesh(('12 | Dente superior ' if upper else '13 | Dente inferior ')+f'{i:02}',v,faces,[enamel])
    margins=[(P-trees[o].find_nearest(P)[0]).dot(trees[o].find_nearest(P)[1]) for P in roots]
    tooth_report.append(dict(tooth=T.name,root_margins=[round(k,5) for k in margins]))
for i,y in enumerate((-.368,-.275,-.183,-.091,0,.091,.183,.275,.368),1):tooth(i,y,.058 if abs(y)>.3 else .069,.071-.024*abs(y)/.368,True)
for i,y in enumerate((-.333,-.239,-.143,-.048,.048,.143,.239,.333),1):tooth(i,y,.047 if abs(y)>.29 else .054,.066-.015*abs(y)/.333,False)
def apply_mesh_scale(o,r):
    for p in o.data.vertices:
        p.co.x*=r[0];p.co.y*=r[1];p.co.z*=r[2]
def eye_ball(n,pos,scale,m,side,ang=.38):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=10,location=pos)
    o=bpy.context.object;o.name=n
    for c in list(o.users_collection):c.objects.unlink(o)
    ASSET.objects.link(o);apply_mesh_scale(o,scale);o.rotation_euler.z=side*ang;o.data.materials.append(m)
    for f in o.data.polygons:f.use_smooth=True
    return o
for side,name in [(-1,'D'),(1,'E')]:
    x=(624-826)/100;y=.501*side;z=.804
    eye_ball('14 | Anel do olho '+name,(x,y,z),(.153,.055,.146),eyeRim,side)
    eye_ball('15 | Olho '+name,(x-.013,y+.026*side,z+.002),(.144,.078,.139),black,side)
    eye_ball('16 | Brilho '+name,(x-.062,y+.084*side,z+.063),(.036,.021,.036),shine,side)
    pts=[(-2.662,y0,.661+dz) for y0,dz in [(.254*side,-.025),(.294*side,-.025),(.294*side,.025),(.254*side,.025)]]
    C=profile('Narina molde '+name,pts,(.133,0,0),[nost],coll=TOOLS)
    C.hide_set(True);C.hide_render=True;C.display_type='WIRE'
    mod=head.modifiers.new('Narina chanfrada '+name,'BOOLEAN')
    mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=C;mod.material_mode='TRANSFER'
# Gills as true shallow cuts in the large cheek (not raised blue strips).
for side,key in [(-1,'D'),(1,'E')]:
    for j,(u,v) in enumerate([(684,242),(699,242),(714,242)]):
        px=[(u,v),(u+5,v),(u+8,v+10),(u+8,v+27),(u+4,v+39),(u,v+39),(u+3,v+26),(u+3,v+10)]
        cutter=profile('Guelra molde '+key+str(j+1),[xyz(a,.72*side,b) for a,b in px],(0,-.086*side,0),[gill],coll=TOOLS)
        cutter.hide_set(True);cutter.hide_render=True;cutter.display_type='WIRE'
        mod=body.modifiers.new('Guelra recortada '+key+str(j+1),'BOOLEAN')
        mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=cutter;mod.material_mode='TRANSFER'
# Lighting uses a neutral slate background in the sheet, never in the masks.
def light(n,p,e,size,color):
    bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.name=n
    o.data.energy=e;o.data.shape='DISK';o.data.size=size;o.data.color=color
    o.rotation_euler=(Vector((0,0,.74))-o.location).to_track_quat('-Z','Y').to_euler()
light('Key',(-4.3,-2.9,7.0),1180,6,(1,.94,.86))
light('Fill',(-3.9,4.0,3.4),710,7,(.82,.91,1))
light('Rim',(5,1,6),810,7,(.74,.85,1))
def fixed(n,target,r,u,sc):
    r,u=Vector(r),Vector(u);z=r.cross(u)
    bpy.ops.object.camera_add(location=Vector(target)+z*12);o=bpy.context.object;o.name=n
    o.rotation_euler=Matrix((r,u,z)).transposed().to_euler()
    o.data.type='ORTHO';o.data.ortho_scale=sc;return o
def angle_cam(n,target,dir,sc):
    d=Vector(dir).normalized()
    bpy.ops.object.camera_add(location=Vector(target)+10*d);o=bpy.context.object;o.name=n
    o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
    o.data.type='ORTHO';o.data.ortho_scale=sc;return o
cams=[
 ('front',fixed('01 Frente', (0,.23,1.14),(0,-1,0),(0,0,1),5.28),528,432),
 ('side',fixed('02 Perfil',( .14,0,1.14),(1,0,0),(0,0,1),6.24),624,432),
 ('rear',fixed('03 Traseira',(0,-.23,.73),(0,1,0),(0,0,1),5.28),528,432),
 ('top',fixed('04 Superior',(.14,-.13,0),(1,0,0),(0,1,0),6.24),624,432),
 ('three-quarter',angle_cam('05 Tres quartos',(-.04,0,.91),(-.61,-.72,.37),6.65),1152,832),
 ('mouth-front',fixed('06 Close frontal', (0,0,.462),(0,-1,0),(0,0,1),1.57),850,560),
]
S.camera=cams[4][1];S.render.resolution_x=1152;S.render.resolution_y=832
ref=bpy.data.images.load(str(ROOT.parent/'source'/'shark-ortho.png'))
bpy.ops.file.pack_all()
S['metadata']='Rebuild from the exploded parts and four orthographic references. Assembled body, mouth, fins, dorsal and tail are separate editable objects without visible connector pegs.'
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Tubarao_Multiview.blend'))
for label,cam,w,h in [cams[-1],cams[-2],*cams[:4]]:
    S.camera=cam;S.render.resolution_x=w;S.render.resolution_y=h
    S.render.filepath=str(D/(label+'.png'));bpy.ops.render.render(write_still=True)
DG=bpy.context.evaluated_depsgraph_get()
report=[]
for o in ASSET.objects:
    if o.type!='MESH':continue
    ev=o.evaluated_get(DG);ME=ev.to_mesh();ME.calc_loop_triangles()
    bm=bmesh.new();bm.from_mesh(ME)
    report.append(dict(name=o.name,triangles=len(ME.loop_triangles),nonmanifold=sum(not e.is_manifold for e in bm.edges)))
    bm.free();ev.to_mesh_clear()
(D/'model.json').write_text(json.dumps(dict(triangles=sum(o['triangles'] for o in report),pieces=report,teeth=tooth_report),indent=2),encoding='utf-8')

