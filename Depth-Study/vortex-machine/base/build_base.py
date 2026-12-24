
import bpy, bmesh, math, json, sys
from pathlib import Path
from mathutils import Vector
D=Path(sys.argv[-1]); D.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def collection(name, parent=S.collection):
    c=bpy.data.collections.new(name);parent.children.link(c);return c
C=collection('12 | Plataforma modular')
F=collection('12a | Fundacao e chassi',C)
A=collection('12b | Oito paineis blindados',C)
W=collection('12c | Oito cunhas de travamento',C)
P=collection('12d | Apoios e placas de fixacao',C)
def mat(n, h, r=.57, metal=.14):
    s=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    l=[t/12.92 if t<=.04045 else ((t+.055)/1.055)**2.4 for t in s]
    m=bpy.data.materials.new('DE12 '+n);m.diffuse_color=(*l,1);m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*l,1);bs.inputs['Roughness'].default_value=r;bs.inputs['Metallic'].default_value=metal
    return m
steel=mat('Slate steel','92A3AE')
light=mat('Bright beveled steel','BCC8CB',.50,.20)
mid=mat('Gunmetal bevel','667989')
tread=mat('Joint graphite','324760')
deck=mat('Deck steel blue gray','667989')
dark=mat('Inset blue black','233752',.50)
pipeblue=mat('Foundation blue','4B6380')
orange=mat('Amber edge','C3732F',.51,.12)
amber=mat('Gold orange insert','E8A457',.54,.11)
burnt=mat('Copper recess','A84B26')
cyan=mat('Cyan warning','60DAE9',.54,.07)
bolt=mat('Raised hardware silver','92A3AE')
def normal(o):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
def geometry(c,n,vs,fs,mats,mi=None):
    d=bpy.data.meshes.new(n);d.from_pydata(vs,[],fs);d.update()
    ob=bpy.data.objects.new(n,d);c.objects.link(ob);normal(ob)
    for m in mats:d.materials.append(m)
    if mi:
        for p,i in zip(d.polygons,mi):p.material_index=i
    return ob
def octs(cx,cy,r,z,n=8,p=math.pi/8):
    return [(cx+r*math.cos(p+2*math.pi*i/n),cy+r*math.sin(p+2*math.pi*i/n),z) for i in range(n)]
def oct_stack(c,n,rows,mats,sides,caps=(0,0),cx=0,cy=0):
    N=8; vs=sum([octs(cx,cy,r,z) for r,z in rows],[])
    fs=[tuple(range(N))]; ids=[caps[0]]
    for k,m in enumerate(sides):
        s=k*N;t=s+N
        for i in range(N):
            j=(i+1)%N;fs.append((s+i,s+j,t+j,t+i));ids.append(m[i] if isinstance(m,(tuple,list)) else m)
    fs.append(tuple(range((len(rows)-1)*N,len(rows)*N)));ids.append(caps[1])
    return geometry(c,n,vs,fs,mats,ids)
def oct_tube(c,n,rows,mats,sides,cx=0,cy=0):
    N=8;vs=sum([octs(cx,cy,r,z) for r,z in rows],[])
    fs=[];ids=[]
    for k,m in enumerate(sides):
        s=k*N;t=((k+1)%len(rows))*N
        for i in range(N):
            j=(i+1)%N;fs.append((s+i,s+j,t+j,t+i));ids.append(m[i] if isinstance(m,(tuple,list)) else m)
    return geometry(c,n,vs,fs,mats,ids)
def bevel(o,w=.022):
    b=o.modifiers.new('Facet edge','BEVEL');b.width=w;b.segments=1
    return o
def prism(c,n,p,delta,matr,bev=0):
    N=len(p); vs=p+[tuple(Vector(v)+Vector(delta)) for v in p]
    fs=[tuple(range(N)),tuple(range(N,2*N))]
    fs.extend((j,(j+1)%N,(j+1)%N+N,j+N) for j in range(N))
    ob=geometry(c,n,vs,fs,[matr])
    return bevel(ob,bev) if bev else ob
def basis(a):
    return Vector((math.cos(a),math.sin(a),0)), Vector((-math.sin(a),math.cos(a),0))
def local(X,Y,rad,tan,z):
    return tuple(X*rad+Y*tan+Vector((0,0,z)))
# Continuous foundation with beveled rim; recessed upper deck seats the next assembly.
oct_stack(F,'12.01 | Laje octogonal',[(3.43,0),(3.55,.09),(3.55,.28),(3.43,.43)],
          [steel,light,mid,deck],[2,0,1],(2,3))
oct_tube(F,'12.02 | Canal periférico da fundação',[(3.36,.30),(3.39,.36),(3.34,.45),(3.20,.45),(3.17,.39),(3.17,.30)],
         [tread,mid,light],[0,0,1,2,2,0])
oct_stack(F,'12.03 | Casco octogonal raso',[(3.40,.38),(3.40,.52),(2.92,1.22),(2.81,1.41),(2.71,1.455)],
          [mid,tread,deck,light],[1,0,2,3],(1,2))
# A readable continuous interrupted ring, with the spokes and center seat editable separately.
oct_tube(F,'12.04 | Chassi octogonal interno',[(2.89,1.081),(2.93,1.137),(2.79,1.388),(2.695,1.432),(2.36,1.432),(2.33,1.385),(2.42,1.102)],
         [steel,light,tread,pipeblue],[2,0,1,1,0,3,2])
oct_tube(F,'12.05 | Anel intermediário bancada',[(1.98,1.356),(1.99,1.459),(1.94,1.479),(1.54,1.479),(1.50,1.453),(1.50,1.355)],
         [steel,light,tread],[2,0,1,1,0,2])
def clip_range(p,lo,hi):
    def clip(q,x,keep):
        out=[]
        for a,b in zip(q,q[1:]+q[:1]):
            A,B=keep(a[0],x),keep(b[0],x)
            if A:out.append(a)
            if A!=B:
                t=(x-a[0])/(b[0]-a[0]);out.append((x,a[1]+t*(b[1]-a[1])))
        return out
    return clip(clip(p,lo,lambda a,x:a>=x),hi,lambda a,x:a<=x)
for i in range(8):
    a=math.pi*.25*i
    X,Y=basis(a)
    # Exterior panels remain individually editable. Every face has an inset
    # warning field and orange reveal, partially buried under the locking rib.
    def surface(t,z,d=0):
        r=3.243-.547*(z-.42)+d
        return local(X,Y,r,t,z)
    tag=f'[{i+1:02d}]'
    def on_slope(name,poly,dep,material,d=.02,bev=0,col=A):
        return prism(col,name+' '+tag,[surface(t,z,d) for t,z in poly],tuple(-X*dep),material,bev)
    on_slope('Painel inclinado de blindagem',[(-1.095,.44),(1.095,.44),(1.065,.77),(.92,1.226),(-.92,1.226),(-1.065,.77)],.13,steel,.014,.026)
    on_slope('Moldura chanfrada do alerta',[(-.986,.505),(.986,.505),(.923,1.045),(.88,1.091),(-.88,1.091),(-.923,1.045)],.05,mid,.038,.027)
    on_slope('Rebaixo do alerta',[(-.939,.582),(.939,.582),(.866,1.028),(-.866,1.028)],.02,dark,.060,0)
    for k in range(7):
        x=-1.23+.35*k
        stripe=clip_range([(x,.620),(x+.193,.620),(x+.410,.952),(x+.217,.952)],-.875,.875)
        if len(stripe)>=3:
            on_slope('Faixa ciano '+str(k+1),stripe,.009,cyan,.076,0)
    on_slope('Filete laranja inferior',[(-.949,.542),(.949,.542),(.929,.644),(-.929,.644)],.025,orange,.082,0)
    on_slope('Filete laranja superior',[(-.907,.945),(.907,.945),(.875,1.044),(-.875,1.044)],.025,orange,.082,0)
    # Eight external locking blocks; straight sections on pipe axes with a
    # mechanical silver plate, interleaved amber covers between those axes.
    zp=[(-.293,.345),(.293,.345),(.345,.46),(.294,1.15),(.237,1.255),(-.237,1.255),(-.294,1.15),(-.345,.46)]
    on_slope('Cunha de trava',zp,.26,light,.187,.031,W)
    inner=[(-.197,.50),(.197,.50),(.224,.56),(.176,1.033),(.144,1.094),(-.144,1.094),(-.176,1.033),(-.224,.56)]
    on_slope('Encaixe na cunha',inner,.07,mid if i%2==0 else burnt,.207,0,W)
    face=[(-.156,.558),(.156,.558),(.177,.599),(.151,1.013),(-.151,1.013),(-.177,.599)]
    on_slope('Tampa da cunha',face,.035,bolt if i%2==0 else amber,.226,0,W)
    if i%2==0:
        # Cast miniature embossed fastener (four same facets share one point).
        q=[surface(t,z,.239) for t,z in [(-.122,.641),(.122,.641),(.116,.882),(-.116,.882)]]
        inside=[surface(0,.762,.267)]
        geometry(W,'Sapata aparente em X '+tag,q+inside+q[:0],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(3,2,1,0)],
                 [light,mid,bolt],[0,1,2,1,2])
    # The open, reserved cardinal pad is below the mating plane z=1.43.
    if i%2==0:
        v=X*2.62
        oct_stack(P,'Apoio de tubo assentado '+tag,[(.366,1.344),(.375,1.384),(.338,1.419)],
                  [pipeblue,tread,light],[1,0],(1,2),v.x,v.y)
        v=X*2.905
        oct_stack(P,'Sapata de fixação inferior '+tag,[(.29,.194),(.307,.238),(.268,.329)],
                  [tread,mid,bolt],[0,1],(0,2),v.x,v.y)
        for t in (-.27,.27):
            v=X*2.26+Y*t
            oct_stack(P,'Parafuso de ancoragem '+tag,[(.076,1.423),(.076,1.462),(.059,1.480)],
                      [tread,bolt,light],[0,1],(0,2),v.x,v.y)
    else:
        v=X*2.24
        oct_stack(P,'Parafuso de ancoragem '+tag,[(.077,1.417),(.077,1.460),(.059,1.478)],
                  [tread,bolt,light],[0,1],(0,2),v.x,v.y)
C['Module']=12
C['Reference']='Exploded structure + assembled silhouette; 8 armour sectors, four pipe lands; visual fiction only.'
C['Pipe pad XY radius']=2.62
C['Pipe pad fit plane Z']=1.43
# Technical render scene is separate, so the assembly does not inherit cameras.
R=collection('QA | Câmeras e iluminação')
S.world=bpy.data.worlds.new('DE12 presentation world');S.world.use_nodes=True
S.world.node_tree.nodes['Background'].inputs[0].default_value=(.28,.37,.52,1)
S.world.node_tree.nodes['Background'].inputs[1].default_value=.78
def camera(n,v,scale,t=(0,0,.62)):
    d=bpy.data.cameras.new(n);ob=bpy.data.objects.new(n,d);R.objects.link(ob)
    ob.location=v;ob.rotation_euler=(Vector(t)-ob.location).to_track_quat('-Z','Y').to_euler()
    d.type='ORTHO';d.ortho_scale=scale;return ob
def lamp(n,xyz,power,size,c):
    d=bpy.data.lights.new(n,'AREA');ob=bpy.data.objects.new(n,d);R.objects.link(ob);ob.location=xyz
    ob.rotation_euler=(-ob.location).to_track_quat('-Z','Y').to_euler();d.energy=power;d.shape='DISK';d.size=size;d.color=c
lamp('Key',(-4,-7,10),1450,9,(1,.93,.86));lamp('Fill',(6,-3,6),670,10,(.82,.90,1))
lamp('Rim',(3,5,8),1040,8,(.82,.92,1))
views={'Base_34':camera('01 | Três quartos',(7,-12,7.4),8.25),'Base_Front':camera('02 | Frente',(0,-14,3.5),8.25),
       'Base_Top':camera('03 | Topo',(0,0,17),8.25)}
S.camera=views['Base_34'];S.render.engine='CYCLES';S.cycles.samples=18;S.cycles.use_denoising=True
S.render.resolution_x=760;S.render.resolution_y=630;S.render.resolution_percentage=100
S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA';S.render.film_transparent=True
S.view_settings.view_transform='Standard';S.view_settings.exposure=-.22
sa=bpy.context.evaluated_depsgraph_get()
meshes=[o for o in C.all_objects if o.type=='MESH']; assert len(meshes)>50
pts=[]; triangles=0; failures=[]
for o in meshes:
    ev=o.evaluated_get(sa); mesh=ev.to_mesh();mesh.calc_loop_triangles();triangles+=len(mesh.loop_triangles)
    pts.extend(ev.matrix_world@v.co for v in mesh.vertices)
    bm=bmesh.new();bm.from_mesh(mesh)
    bad=sum(not e.is_manifold for e in bm.edges)
    if bad:failures.append([o.name,bad])
    bm.free();ev.to_mesh_clear()
q={'mesh_count':len(meshes),'triangles':triangles,'non_manifold_edges':failures,
   'bounds_min':[min(v[j] for v in pts) for j in range(3)],'bounds_max':[max(v[j] for v in pts) for j in range(3)],
   'radius_xy_max':max(math.hypot(v.x,v.y) for v in pts),'pipe_centers_xy':[[2.62,0],[0,2.62],[-2.62,0],[0,-2.62]], 'pipe_land_z':1.43}
assert not failures
assert abs(q['radius_xy_max']-3.55)<.015
(D/'Base_QA.json').write_text(json.dumps(q,indent=2),encoding='utf-8')
print('BASE_QA',q,flush=True)
S.render.filepath='//Base_34'
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Base.blend'),compress=True)
for n,ob in views.items():
    S.camera=ob;S.render.filepath=str(D/(n+'.png'));bpy.ops.render.render(write_still=True)

