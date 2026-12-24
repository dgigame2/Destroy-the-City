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
cream=hexmat('Dentes','FFF1D8')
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
# Lower jaw is a closed block, flared behind the dark gum pocket.
jaw=body('09 | Mandíbula',[
    sec(249,593,.115,.018,595,606,.035),sec(285,587,.270,.029,590,623,.043),
    sec(326,578,.58,.043,580,640,.064),sec(382,560,.66,.045,563,620,.079),
    sec(445,561,.746,.060,565,633,.108)],white,white,white)
# Cutout behind the teeth; the jaw volume and upper snout remain separately editable.
def jy(x):
    return -.113-.0056*(x-231) if x<331 else -.673-.00125*(x-331)
mouthpts=[(233,581),(265,574),(298,579),(329,576),(377,565),(380,573),(350,589),(319,605),(265,605),(238,594)]
V=[yplane(uv,jy(uv[0])-.025) for uv in mouthpts]
profile('10 | Recesso da boca D',V,(0,.048,0),gum)
profile('11 | Recesso da boca E',[(x,-y,z) for x,y,z in V if y<-.36],(0,-.048,0),gum)
for i,(x,y,w,h) in enumerate([(251,574,14,20),(278,577,19,20),(309,577,18,21),(340,572,22,18),(368,563,19,14),(304,607,20,13)]):
    pts=[(x-w*.55,y),(x+w*.52,y-3),(x+1,y+.74*h if i<5 else y-.74*h)]
    v=[yplane(uv,jy(uv[0])-.046) for uv in pts]
    profile('Dente D '+str(i+1),v,(0,.073,0),cream)
    if i>2: profile('Dente E '+str(i+1),[(a,-b-.10,c) for a,b,c in v],(0,-.073,0),cream)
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
bpy.ops.file.pack_all()
poses=[('aligned',C,1152,864),
       ('side',camera('CAM | Perfil',(0,-14,.07),(.25,0,-.28),8.44),920,650),
       ('rear',camera('CAM | Traseira',(10,0,3.12),(0,0,-.27),5.65),920,650),
       ('three-quarter',camera('CAM | Três quartos',(-9,-13,6),(0,0,-.27),7.4),920,650)]
S.camera=C;S.render.resolution_x=1152;S.render.resolution_y=864
S['model_notes']='Locally modeled from aligned image. Axis X snout-to-tail; rear and hidden thickness are inferred by symmetry. Thin gills and layered mouth are not exact scans.'
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Tubarão.blend'))
for name,cam,w,h in poses:
    S.camera=cam;S.render.resolution_x=w;S.render.resolution_y=h
    S.render.filepath=str(D/(name+'.png'));bpy.ops.render.render(write_still=True)
mesh=[o for o in S.objects if o.type=='MESH']
report={}
for o in mesh:o.data.calc_loop_triangles()
report['triangle_count']=sum(len(o.data.loop_triangles) for o in mesh)
report['mesh_objects']=len(mesh)
report['projection']={'yaw':40.8,'elevation':18.3,'pixels_per_unit':P}
(D/'model_audit.json').write_text(json.dumps(report,indent=2))

