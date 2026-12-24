import bpy, math, sys, pathlib, json
from mathutils import Vector
from math import sin,cos,pi
O=pathlib.Path(__file__).parent
rev=sys.argv[-1] if '--' in sys.argv else 'r1'
D=O/rev;D.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
S=bpy.context.scene
S.render.engine='CYCLES';S.cycles.samples=12;S.cycles.use_denoising=True
S.render.image_settings.color_mode='RGBA';S.render.image_settings.file_format='PNG';S.render.film_transparent=True
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast'
S.render.resolution_percentage=100
S.world.use_nodes=True
S.world.node_tree.nodes['Background'].inputs[0].default_value=(.14,.22,.35,1)
S.world.node_tree.nodes['Background'].inputs[1].default_value=.45
P=151
angle=math.radians(40.8); alt=math.radians(18.3)
R=Vector((cos(angle),-sin(angle),0))
U=Vector((sin(angle)*sin(alt),cos(angle)*sin(alt),cos(alt)))
N=R.cross(U)
def screen(p):
    p=Vector(p);return (576+P*R.dot(p),432-P*U.dot(p))
def yplane(uv,y):
    gx=(uv[0]-576)/P;gy=(432-uv[1])/P
    x=(gx-R.y*y)/R.x
    return (x,y,(gy-U.x*x-U.y*y)/U.z)
def sloped(uv,zc,spread=0):
    # Plane z=zc+spread*y; used for fins and the top of the jaw.
    gx=(uv[0]-576)/P;gy=(432-uv[1])/P
    x0=gx/R.x;k=-R.y/R.x
    y=(gy-U.x*x0-U.z*zc)/(U.x*k+U.y+U.z*spread)
    return (x0+k*y,y,zc+spread*y)
def hexmat(name,h,rough=.47):
    vals=[i/255 for i in bytes.fromhex(h)]
    vals=[((v+.055)/1.055)**2.4 if v>.04045 else v/12.92 for v in vals]
    m=bpy.data.materials.new(name);m.diffuse_color=(*vals,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=m.diffuse_color;p.inputs['Roughness'].default_value=rough
    return m
blue=hexmat('Azul profundo','6498B3')
top=hexmat('Azul dorsal','70ACC6')
white=hexmat('Marfim da barriga','E8DDC5')
cream=hexmat('Dentes de marfim','FBEBD2',.42)
sh=cream.node_tree.nodes.get('Principled BSDF');sh.inputs['Emission Color'].default_value=cream.diffuse_color;sh.inputs['Emission Strength'].default_value=.135
gum=hexmat('Interior da boca','84333D')
ink=hexmat('Pupila de vidro','151921',.15)
ringmat=hexmat('Borda do olho','243E56',.33)
glint=hexmat('Reflexo','FFFFFF',.2)
gill=hexmat('Sombra das guelras','325E79')
def make(n,V,F,mat,ids=None):
    import bmesh
    me=bpy.data.meshes.new(n);me.from_pydata(V,[],F);me.update()
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new(n,me);S.collection.objects.link(o)
    for m in (mat if isinstance(mat,list) else [mat]):me.materials.append(m)
    if ids:
        for i,p in enumerate(me.polygons):p.material_index=ids[i]
    return o
def profile(n,pts,offset,mat):
    L=len(pts)
    return make(n,pts+[tuple(Vector(p)+Vector(offset)) for p in pts],
        [tuple(range(L)),tuple(range(L,L*2))]+[(j,(j+1)%L,(j+1)%L+L,j+L) for j in range(L)],mat)
def body(n,sectors,base,light,bottom):
    # Sector: (x,half width,top,top bevel depth,paint break,bottom,belly bevel depth).
    V=[]
    for x,w,z,b,mark,low,d in sectors:
        V.extend([(x,y,h) for y,h in [(-w+b,z),(w-b,z),(w,z-b),(w,mark),(w,low+d),(w-d,low),(-w+d,low),(-w,low+d),(-w,mark),(-w,z-b)]])
    L=10;F=[];I=[]
    F.extend([(0,1,2,9),(9,2,3,8),(8,3,4,7),(7,4,5,6),tuple(range(10*(len(sectors)-1),10*len(sectors)))]);I.extend([1,0,2,2,0])
    for r in range(len(sectors)-1):
        for a in range(L):
            b=(a+1)%L
            F.append((r*L+a,r*L+b,(r+1)*L+b,(r+1)*L+a))
            I.append(1 if a in (0,1,9) else (2 if a in (3,4,5,6,7) else 0))
    return make(n,V,F,[base,light,bottom],I)
def sec(u,v,w,topb,paint,low,lat=.07):
    x,y,z=yplane((u,v),-w)
    return (x,w,z+topb,topb,yplane((u,paint),-w)[2],yplane((u-P*R.y*-lat,low),-w+lat)[2],lat)
# Longitudinal stations are drawn from the near edge; opposite volumes are inferred symmetric.
sections=[
    sec(256,520,.455,.016,552,574,.045),
    sec(287,513,.524,.048,559,578,.064),
    sec(337,495,.624,.079,562,590,.074),
    sec(394,475,.704,.091,558,616,.082),
    sec(454,452,.783,.154,573,641,.135),
    sec(473,446,.784,.155,585,635,.134),
    sec(733,373,.784,.116,516,555,.133),
    sec(757,369,.67,.095,493,535,.121),
    sec(909,353,.255,.014,403,414,.065),
]
main=body('01 | Casco chanfrado',sections,blue,top,white)
# Main and secondary dorsal fins; finite thickness visible from the rear.
def dorsal(n,pts,w):
    return profile(n,[yplane(uv,-w) for uv in pts],(0,2*w,0),blue)
dorsal('02 | Dorsal principal',[(497,375),(551,267),(620,225),(613,260),(610,302),(627,348)],.121)
dorsal('03 | Segunda dorsal',[(764,348),(804,301),(814,305),(818,346)],.09)
# Forked caudal fin, with its face roughly parallel to the side of the shark.
dorsal('04 | Cauda heterocerca',[(877,351),(956,230),(1004,207),(1000,254),(978,264),(984,279),(947,369),(967,431),(978,435),(983,474),(948,480),(900,443),(891,407)],.115)
# Pectoral has a broad upper face and a slab edge rather than a paper-thin traced shape.
pec=yplane((524,570),-.785)
Z=pec[2]-.19*pec[1]
fpts=[(519,560),(613,536),(659,590),(730,634),(723,649),(679,655),(587,625),(525,584)]
F=[sloped(uv,Z,.19) for uv in fpts]
profile('05 | Peitoral direita',F,(0,0,-.13),top)
L=[(x,-y,z+.05) for x,y,z in F]
profile('06 | Peitoral esquerda',L,(0,0,-.13),top)
A=[sloped(uv,-.59,.10) for uv in [(734,514),(756,494),(799,530),(781,541),(754,535),(733,528)]]
profile('07 | Nadadeira pélvica direita',A,(0,0,-.08),white)
profile('08 | Nadadeira pélvica esquerda',[(x,-y,z) for x,y,z in A],(0,0,-.08),white)
# Fused closed exterior plus one continuous elliptical bore. Using a single
# volume instead of paired card-like cuts eliminates layered cheek slivers.
mouthInterior=hexmat('Interior acetinado da boca','51212E',.60)
main.data.materials.append(mouthInterior)
jaw=body('RAW | Forma da mandibula',[
    (-3.025,.331,-.382,.065,-.515,-.607,.061),
    (-2.992,.391,-.361,.070,-.527,-.648,.072),
    (-2.915,.446,-.326,.075,-.528,-.671,.086),
    (-2.789,.486,-.284,.083,-.522,-.705,.097),
    (-2.594,.524,-.221,.074,-.508,-.738,.101),
    (-2.370,.589,-.186,.067,-.537,-.767,.104),
    (-2.144,.661,-.195,.054,-.585,-.775,.125),
    (-1.918,.700,-.289,.052,-.582,-.795,.113),
    (-1.778,.704,-.453,.043,-.596,-.816,.095),
],white,white,white)
# Match materials by Blender slots so the join cannot repaint the chin.
jaw.data.materials.clear()
for m in (blue,top,white,mouthInterior):jaw.data.materials.append(m)
for poly in jaw.data.polygons:poly.material_index=2
joint=main.modifiers.new('Mandibula integrada','BOOLEAN')
joint.operation='UNION';joint.solver='EXACT';joint.object=jaw
joint.material_mode='TRANSFER'
jaw.hide_render=True;jaw.hide_set(True);jaw.display_type='WIRE'
# Bowl strong and upright at the opening, narrower and rounded deep inside.
# Values are (along body X, half aperture width, center height, upper height,
# lower height). Its y/z outline stays convex; closing at the back prevents a
# see-through hole. The lip is actual geometry left around this shape.
bowl=[
    (-3.52,.377,-.373,.174,.143),
    (-3.220,.384,-.377,.174,.149),
    (-3.065,.397,-.382,.175,.156),
    (-2.896,.404,-.387,.171,.164),
    (-2.751,.396,-.386,.159,.162),
    (-2.607,.369,-.383,.137,.148),
    (-2.471,.317,-.379,.109,.128),
    (-2.343,.248,-.375,.079,.095),
    (-2.258,.150,-.374,.052,.066),
    (-2.208,.071,-.375,.027,.032),
    (-2.190,.019,-.375,.011,.012),
]
N_RING=20
v=[]
for x,w,z,up,down in bowl:
    for i in range(N_RING):
        a=math.tau*i/N_RING
        co=math.cos(a)
        v.append((x,w*math.sin(a),z+co*(up if co>=0 else down)))
fs=[tuple(range(N_RING))]
for r in range(len(bowl)-1):
    for i in range(N_RING):
        j=(i+1)%N_RING
        fs.append((r*N_RING+i,r*N_RING+j,(r+1)*N_RING+j,(r+1)*N_RING+i))
fs.append(tuple(range((len(bowl)-1)*N_RING,len(bowl)*N_RING)))
bore=make('RAW | Uma cavidade oval',v,fs,[blue,top,white,mouthInterior],
          [3 if n else 3 for n in range(len(fs))])
cut=main.modifiers.new('Uma unica abertura arredondada','BOOLEAN')
cut.operation='DIFFERENCE';cut.solver='EXACT';cut.object=bore;cut.material_mode='TRANSFER'
bore.hide_render=True;bore.hide_set(True);bore.display_type='WIRE'
# Collocated root + hole surface: raycast inside after both operations.
from mathutils.bvhtree import BVHTree
bpy.context.view_layer.update()
tree=BVHTree.FromObject(main,bpy.context.evaluated_depsgraph_get())
roots=[]
apices=[]
front_report=[]
def aperture_surface(x,y,side):
    q=tree.ray_cast(Vector((x,y,-.386)),Vector((0,0,side)),.34)[0]
    if q is None: raise RuntimeError(('Aperture closed or missed',x,y,side))
    return q
def tooth(row,i,y,w,h):
    lower=row=='Lower'
    burrow=-1 if lower else 1
    x=(-2.992 if lower else -3.077)+.177*(abs(y)/.382)**2
    Q=aperture_surface(x,y,burrow)
    opposite=tree.ray_cast(Vector((x,y,-.386)),Vector((0,0,-burrow)),.34)[0]
    gap=abs(Q.z-opposite.z) if opposite is not None else .22
    h=min(h,gap*.27)
    ends=[]
    anchors=[]
    for side in (-1,1):
        ys=y+side*w*.5
        xs=x+.033*(abs(ys)/.382)**2-.033*(abs(y)/.382)**2
        edge=aperture_surface(xs,ys,burrow)
        # Broad base just inside the cut surface; each root sits firmly in solid.
        ends.append(edge+Vector((0,0,burrow*.007)))
        root=edge+Vector((.006,0,burrow*.031))
        qr,nr,_,_=tree.find_nearest(root)
        if (root-qr).dot(nr)>-.016:root=qr-nr*.026
        anchors.append(root)
    A,B=ends;R0,R1=anchors
    apex=Q+Vector((.020,-y*.022,-burrow*h))
    off=Vector((.032,0,0))
    V=[R0,R1,A,B,R0+off,R1+off,A+off*.65,B+off*.65,apex]
    F=[(0,1,5,4),(0,2,3,1),(0,4,6,2),(1,3,7,5),(4,5,7,6),
       (2,8,3),(2,6,8),(3,8,7),(6,7,8)]
    n=('Arcada superior' if not lower else 'Arcada inferior')+' %02d'%i
    T=make(n,V,F,cream)
    for j,p in enumerate(anchors,1):roots.append((T,j,p+off*.35,main))
    apices.append((T,apex))
    front_report.append(dict(row=row,index=i,cap_xyz=list(Q),tip_xyz=list(apex),width=w,crown_height=h,gap=gap))
for i,y in enumerate((-.337,-.270,-.202,-.134,-.067,0,.067,.134,.202,.270,.337),1):
    tooth('Upper',i,y,.048 if abs(y)>.25 else .055,.055-.015*abs(y)/.337)
for i,y in enumerate((-.312,-.242,-.173,-.104,-.035,.035,.104,.173,.242,.312),1):
    tooth('Lower',i,y,.046 if abs(y)>.25 else .052,.047-.012*abs(y)/.312)
def orb(n,p,r,m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=p)
    o=bpy.context.object;o.name=n;o.scale=r; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
    for f in o.data.polygons:f.use_smooth=True
    return o
for side in [-1,1]:
    for n,uv,dp,r,m in [
        ('Encaixe',(369,518),.699,(.213,.046,.197),ringmat),
        ('Olho',(369,516),.741,(.195,.052,.181),ink),
        ('Brilho',(364,510),.794,(.068,.009,.062),glint)]:
        x,y,z=yplane(uv,-dp)
        orb(n+(' D' if side<0 else ' E'),(x+(0.11 if side>0 else 0),side*(dp-(.046 if side>0 else 0)),z),r,m)
    for i,uv in enumerate([(477,487),(499,483),(521,478)]):
        x,y=uv
        pts=[(x,y),(x+7,y-2),(x+11,y+19),(x+10,y+54),(x+5,y+67),(x,y+68),(x+2,y+53),(x+3,y+19)]
        v=[yplane(p,-.797) for p in pts]
        profile('Guelra '+str(i+1)+(' D' if side<0 else ' E'),[(a,-side*b,c) for a,b,c in v],(0,-side*.023,0),gill)
# Fit the reprojection camera to the traced landmarks. Off-angle views use separate camera poses.
def light(n,loc,e,size,t):
    bpy.ops.object.light_add(type='AREA',location=loc)
    l=bpy.context.object;l.name=n;l.data.energy=e;l.data.shape='DISK';l.data.size=size;l.data.color=t
    l.rotation_euler=(Vector((0,0,-.25))-l.location).to_track_quat('-Z','Y').to_euler()
light('Key',(-5,2,7),1350,7,(1,.94,.89))
light('Fill',(-2,-7,4),600,8,(.80,.90,1))
light('Rim',(6,4,7),870,6,(.74,.88,1))
def camera(n,d,target,scale):
    bpy.ops.object.camera_add(location=Vector(target)+Vector(d))
    o=bpy.context.object;o.name=n;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();o.data.type='ORTHO';o.data.ortho_scale=scale;return o
C=camera('CAM | Comparação original',N*15,(0,0,0),1152/P)
C.data.background_images.new().image=bpy.data.images.load(str(O.parent/'source'/'ref1.png'));C.data.background_images[0].alpha=.45;C.data.show_background_images=True
# A camera extracted from the locked optical setup, not a shifted post-process comparison.
mouth_anchor=R*((303-576)/P)+U*((432-583)/P)
CM=camera('CAM | Close da boca',N*15,tuple(mouth_anchor),2.00)
bpy.ops.file.pack_all()
poses=[('mouth-front',camera('CAM | Boca frontal simetrica',(-14,0,-.08),(-2.86,0,-.335),1.60),980,610),
       ('aligned',C,1152,864),
       ('mouth-close',CM,940,610),
       ('mouth-left',camera('CAM | Comissura esquerda',(-9,12,2),(-2.40,0,-.34),2.7),920,600),
       ('mouth-underside',camera('CAM | Vista frontal baixa dos dentes',(-12,-4,-3.5),(-2.92,0,-.39),2.2),900,600),
       ('side',camera('CAM | Perfil',(0,-14,.07),(.25,0,-.28),8.44),920,650),
       ('rear',camera('CAM | Traseira',(10,0,3.12),(0,0,-.27),5.65),920,650),
       ('three-quarter',camera('CAM | Três quartos',(-9,-13,6),(0,0,-.27),7.4),920,650)]
S.camera=C;S.render.resolution_x=1152;S.render.resolution_y=864
S['model_notes']='Locally modeled from aligned image. Axis X snout-to-tail; rear and hidden thickness are inferred by symmetry. The jaw opening is one real oval cut into an integrated jaw; hidden mouth thickness is inferred.'
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Tubarão.blend'))
for name,cam,w,h in poses:
    S.camera=cam;S.render.resolution_x=w;S.render.resolution_y=h
    S.render.filepath=str(D/(name+'.png'));bpy.ops.render.render(write_still=True)
mesh=[o for o in S.objects if o.type=='MESH']
report={}
for o in mesh:o.data.calc_loop_triangles()
report['triangle_count']=sum(len(o.data.loop_triangles) for o in mesh)
report['mesh_objects']=len([o for o in mesh if not o.hide_render])
report['cutter_count']=1
report['tooth_count']=len(roots)//2
# Check the physically buried root, excluding the hidden cutting helpers.
from mathutils.bvhtree import BVHTree
bpy.context.view_layer.update()
deps=bpy.context.evaluated_depsgraph_get()
def signed_margin(o,p):
    tree=BVHTree.FromObject(o,deps)
    p=Vector(p)
    q,n,_,d=tree.find_nearest(p)
    return None if q is None else (p-q).dot(n)
report['tooth_root_margin']={T.name+' root'+str(j):round(signed_margin(o,p),5) for T,j,p,o in roots}
report['tip_pixels']={T.name:[round(a,2) for a in screen(v)] for T,v in apices}
report['front_row']=front_report
report['projection']={'yaw':40.8,'elevation':18.3,'pixels_per_unit':P}
(D/'model_audit.json').write_text(json.dumps(report,indent=2))









