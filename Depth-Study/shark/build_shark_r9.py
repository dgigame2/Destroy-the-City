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
profile('07 | Nadadeira p�lvica direita',A,(0,0,-.08),white)
profile('08 | Nadadeira p�lvica esquerda',[(x,-y,z) for x,y,z in A],(0,0,-.08),white)
# Actual recessed mouth. This cutter is projected through the fixed camera, then
# given finite depth along the viewing ray and mirrored under the hidden cheek.
# It changes only the front few spans of the existing closed snout and mandible.
cavity=hexmat('Mucosa - rosa escuro','8B3C48',.54)
cavityDeep=hexmat('Fundo da cavidade','52202E',.63)
jawIvory=hexmat('Marfim da mandibula','E8DDC5',.50)
shade=jawIvory.node_tree.nodes.get('Principled BSDF')
shade.inputs['Emission Color'].default_value=jawIvory.diffuse_color
shade.inputs['Emission Strength'].default_value=.11
jaw=body('09 | Mandibula facetada',[
    sec(250,591,.115,.017,595,607,.035),sec(284,590,.270,.028,592,626,.045),
    sec(327,577,.58,.042,580,640,.052),sec(385,558,.66,.043,563,622,.068),
    sec(445,561,.746,.060,565,633,.108)],jawIvory,jawIvory,jawIvory)
mouth=[
    (233,579),(247,584),(262,589),(278,594),(294,599),(312,596),
    (334,589),(356,580),(371,574),(376,575),(369,580),(352,590),
    (331,602),(312,608),(293,609),(271,604),(252,598),(238,593),(232,588)
]
def at_lip(uv):
    u,v=uv
    y=-.445-max(0,u-269)*.00199
    return Vector(yplane(uv,y))
lead=[at_lip(p) for p in mouth]
def carve(sign):
    face=[Vector((p.x,sign*p.y,p.z)) for p in lead]
    ray=Vector((N.x,sign*N.y,N.z))
    face=[tuple(p+ray*.210) for p in face]
    B=profile('GUIA de corte D' if sign>0 else 'GUIA de corte E',face,tuple(-ray*.64),cavity)
    B.hide_render=True
    B.hide_set(True)
    B.display_type='WIRE'
    for solid in (main,jaw):
        A=solid.modifiers.new('Boca | cavidade real','BOOLEAN')
        A.operation='DIFFERENCE'; A.solver='EXACT'; A.object=B
    return B
cutterD=carve(1)
cutterE=carve(-1)
# Line only the deep wall of the narrow cavity. The cut walls on the mandible
# retain their original ivory material, leaving a continuous pale lower lip.
for side in (1,-1):
    def mirrored(q): return (q.x,side*q.y,q.z)
    # Constrain lining to the traced interior and behind the jaw lip.
    interior=[(241,587),(263,594),(286,600),(300,603),(320,598),(347,589),(367,580),
              (355,591),(331,604),(313,608),(292,608),(271,603),(251,596)]
    liner=[mirrored(at_lip(q)-N*(.195 if side>0 else .37)) for q in interior if side>0 or q[0]>=273]
    profile('Mucosa interna D' if side>0 else 'Mucosa interna E',liner,tuple(mirrored(-N*.14)),cavity)
# Each ivory tooth is a wedged volume with a buried rounded-off root. At its
# wider end the cap extends up into the upper lip (lower incisor extends down).
# Short wedge teeth arranged along the curve of the traced oral opening.
# Broad roots start inside the evaluated skull/mandible; single-apex faceted
# tips sit behind the rim. The two broad shoulders define each triangle.
# Retain the compact wedge style around both rear corners. The front
# teeth below are independently attached to the real curved upper/lower jaws.
tooth_sizes=[
    (268,591,14,6,False,-1.0,7),
    (291,596,14,7,False,-1.0,7),
    (315,593,14,7,False,-1.0,6),
    (337,586,12,6,False,-1.5,5),
    (322,606,12,7,True,1,2),
    (344,595,10,5,True,.8,2)]
from mathutils.bvhtree import BVHTree
bpy.context.view_layer.update()
trees={o:BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get()) for o in (main,jaw)}
roots=[]
apices=[]
def fang(i,x,y,width,height,lower,lean,lift,mirrored):
    s=-1 if mirrored else 1
    sign=-1 if lower else 1
    support=jaw if lower else main
    tree=trees[support]
    setback=.098 if not mirrored else .181
    def ray_point(uv,inset):
        v=at_lip(uv)-N*inset
        return Vector((v.x,s*v.y,v.z))
    # A tiny tip setback gives a triangular cross-section from below, not a
    # uniformly extruded sheet. The near faces cannot become long flat bars.
    A=ray_point((x-width*.52,y-sign*(1.3+lift)),setback)
    B=ray_point((x+width*.48,y-sign*(2.5+lift)),setback)
    apex=ray_point((x+lean,y+sign*height),setback+.027)
    def root_point(uv):
        center=ray_point(uv,setback+.03)
        q,n,_,d=tree.find_nearest(center)
        return center if (center-q).dot(n)<-.027 else q-n*.035
    RA=root_point((x-width*.42,y-sign*(8.0+lift)))
    RB=root_point((x+width*.38,y-sign*8.0))
    off=Vector((-N.x*.063,-s*N.y*.063,-N.z*.063))
    V=[RA-off*.4,RB-off*.4,A,B,RA+off*.5,RB+off*.5,A+off*.78,B+off*.78,apex]
    F=[(0,1,5,4),(0,2,3,1),(0,4,6,2),(1,3,7,5),(4,5,7,6),
       (2,8,3),(2,6,8),(3,8,7),(6,7,8)]
    T=make('Dente triangular %s %s'%('E' if mirrored else 'D',i),V,F,cream)
    for j,p in enumerate((RA,RB),1):roots.append((T,j,p,support))
    apices.append((T,apex))
for i,(x,y,w,h,low,lean,lift) in enumerate(tooth_sizes,1):
    for mirrored in (False,True):
        fang(i,x,y,w,h,low,lean,lift,mirrored)

front_report=[]
def eval_surface(o,x,y,lower):
    return trees[o].ray_cast(Vector((x,y,.28 if lower else -1.2)),
                             Vector((0,0,-1 if lower else 1)))[0]
def front_x(o,y,lower):
    if not lower:
        # Follow the flat snout rim, rounding the arch back at both corners.
        return -3.145+.100*(abs(y)/.41)**2
    # The existing mandible is much narrower at the very front. Find its
    # perimeter at each Y and step in by a small distance, not by eye.
    for i in range(144):
        x=-2.963+i*.002
        if eval_surface(o,x,y,True) is not None:
            return x+.028
    raise ValueError('Could not place a lower tooth at y='+str(y))
def front_tooth(row,i,y,w,h):
    lower=row=='Lower'
    OJ=jaw if lower else main
    direction=1 if lower else -1
    x=front_x(OJ,y,lower)
    q=eval_surface(OJ,x,y,lower)
    assert q is not None, (row,i,x,y)
    ends=[]
    rails=[]
    for b in (-1,1):
        d=y+b*w*.5
        q2_x=max(x-.019,front_x(OJ,d,lower)) if lower else front_x(OJ,d,lower)
        q2=eval_surface(OJ,q2_x,d,lower)
        assert q2 is not None, (row,i,q2_x,d)
        ends.append(q2.copy())
        rails.append(q2 + Vector((.004,0,-direction*.032)))
    # Small conical wedge: wide across the arc, thin front to back with one
    # tip angled into the mouth rather than out past the outside of the lip.
    apex=q + Vector((.013,0,direction*h))
    off=Vector((.040,0,0))
    A,B=ends; RA,RB=rails
    V=[RA,RB,A,B,RA+off,RB+off,A+off*.70,B+off*.70,apex]
    F=[(0,1,5,4),(0,2,3,1),(0,4,6,2),(1,3,7,5),(4,5,7,6),
       (2,8,3),(2,6,8),(3,8,7),(6,7,8)]
    name=('Dente frontal superior' if not lower else 'Dente frontal inferior')+' %02d'%i
    T=make(name,V,F,cream)
    for j,p in enumerate(rails,1):roots.append((T,j,p+off*.36,OJ))
    apices.append((T,apex))
    front_report.append(dict(row=row,index=i,cap_xyz=list(q),tip_xyz=list(apex),width=w,crown_height=h))
upper_centers=(-.334,-.251,-.168,-.084,0,.084,.168,.251,.334)
lower_centers=(-.364,-.280,-.198,-.119,-.040,.040,.119,.198,.280,.364)
for i,y in enumerate(upper_centers,1):
    front_tooth('Upper',i,y,.065 if abs(y)>.28 else .072,.053-.018*(abs(y)/.36))
for i,y in enumerate(lower_centers,1):
    front_tooth('Lower',i,y,.056 if abs(y)>.29 else .066,.047-.013*(abs(y)/.37))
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
C=camera('CAM | Compara��o original',N*15,(0,0,0),1152/P)
C.data.background_images.new().image=bpy.data.images.load(str(O.parent/'source'/'ref1.png'));C.data.background_images[0].alpha=.45;C.data.show_background_images=True
# A camera extracted from the locked optical setup, not a shifted post-process comparison.
mouth_anchor=R*((303-576)/P)+U*((432-583)/P)
CM=camera('CAM | Close da boca',N*15,tuple(mouth_anchor),2.00)
bpy.ops.file.pack_all()
poses=[('aligned',C,1152,864),
       ('mouth-close',CM,940,610),
       ('mouth-front',camera('CAM | Boca frontal simetrica',(-14,0,-.08),(-2.86,0,-.335),1.55),980,610),
       ('mouth-left',camera('CAM | Comissura esquerda',(-9,12,2),(-2.40,0,-.34),2.7),920,600),
       ('mouth-underside',camera('CAM | Vista frontal baixa dos dentes',(-12,-4,-3.5),tuple(at_lip((289,590))),2.2),900,600),
       ('side',camera('CAM | Perfil',(0,-14,.07),(.25,0,-.28),8.44),920,650),
       ('rear',camera('CAM | Traseira',(10,0,3.12),(0,0,-.27),5.65),920,650),
       ('three-quarter',camera('CAM | Tr�s quartos',(-9,-13,6),(0,0,-.27),7.4),920,650)]
S.camera=C;S.render.resolution_x=1152;S.render.resolution_y=864
S['model_notes']='Locally modeled from aligned image. Axis X snout-to-tail; rear and hidden thickness are inferred by symmetry. The jaw opening is a real recessed cut; hidden mouth thickness is inferred.'
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Tubar�o.blend'))
for name,cam,w,h in poses:
    S.camera=cam;S.render.resolution_x=w;S.render.resolution_y=h
    S.render.filepath=str(D/(name+'.png'));bpy.ops.render.render(write_still=True)
mesh=[o for o in S.objects if o.type=='MESH']
report={}
for o in mesh:o.data.calc_loop_triangles()
report['triangle_count']=sum(len(o.data.loop_triangles) for o in mesh)
report['mesh_objects']=len([o for o in mesh if not o.hide_render])
report['cutter_count']=2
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







