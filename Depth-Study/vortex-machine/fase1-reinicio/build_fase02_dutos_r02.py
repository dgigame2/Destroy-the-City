import bpy,bmesh,math,sys,json,hashlib,struct
from pathlib import Path
from mathutils import Vector,Matrix
root=Path(sys.argv[-1]);out=root/'fase02-dutos-r02';out.mkdir(exist_ok=False)
bpy.ops.wm.open_mainfile(filepath=str(root/'fase01-passos-02a05-r03'/'Passo_05_Anel_Intermediario.blend'))
s=bpy.context.scene; bpy.context.view_layer.update()
Z=Vector((0,0,1)); O=Vector()
old=list(s.objects)
foundation=[o for o in old if o.type=='MESH']
def fingerprint():
    d=bpy.context.evaluated_depsgraph_get();h=hashlib.sha256()
    for ob in sorted(foundation,key=lambda a:a.name):
        e=ob.evaluated_get(d);m=e.to_mesh();h.update(ob.name.encode())
        for v in m.vertices:h.update(struct.pack('<3d',*(e.matrix_world@v.co)))
        for p in m.polygons:h.update(repr((tuple(p.vertices),p.material_index)).encode())
        for m0 in m.materials:
            if m0:h.update(repr((m0.name,tuple(m0.diffuse_color))).encode())
        e.to_mesh_clear()
    return h.hexdigest()
sig=fingerprint()
socket=sorted((o for o in foundation if o.name.startswith('05 Encaixe circular')),key=lambda o:o.name)
assert len(socket)==4
names=['Leste','Norte','Oeste','Sul']
axes=[Vector((1,0,0)),Vector((0,1,0)),Vector((-1,0,0)),Vector((0,-1,0))]
loc=[]
for name,r in zip(names,axes):
    o=next(o for o in socket if o.name.endswith(name));vv=[o.matrix_world@v.co for v in o.data.vertices]
    radius=(max(p.dot(r) for p in vv)+min(p.dot(r) for p in vv))/2
    top=max(p.z for p in vv)
    loc.append((r*radius+Z*top,r,Z.cross(r)))
assert max(p.z for p,_,_ in loc)-min(p.z for p,_,_ in loc)<1e-6
sr=loc[0][0].xy.length
assert all(abs(p.xy.length-sr)<1e-6 for p,_,_ in loc)
ring=next(o for o in foundation if o.name.startswith('05 Anel central'))
inner=min((ring.matrix_world@v.co).xy.length for v in ring.data.vertices)
assert abs(inner-1.33)<1e-5
def material(n,c,rough=.76):
    m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=rough
    return m
orange=material('F02 Laranja fosco',(.72,.251,.054)); orangeEdge=material('F02 Laranja | aresta',(.86,.371,.093))
orangeDark=material('F02 Laranja | rebaixo',(.34,.105,.024))
steel=material('F02 Cinza azulado fosco',(.218,.312,.409)); edge=material('F02 Cinza azulado | borda',(.29,.395,.49))
dark=material('F02 Cinza azulado | interior',(.059,.094,.137))
def group(name):
    c=bpy.data.collections.new(name);s.collection.children.link(c);return c
c0=group('90b | Câmeras da Fase 02')
def camera(name,loc,target,sc):
    a=bpy.data.cameras.new(name);a.type='ORTHO';a.ortho_scale=sc
    ob=bpy.data.objects.new(name,a);c0.objects.link(ob);ob.location=loc;ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
    return ob
cam=camera('F02 | Perspectiva',(6.2,-9.4,7.7),(0,0,1.67),8.1)
topcam=camera('F02 | Superior',(0,-.0001,11),(0,0,0),7.65)
frontcam=camera('F02 | Frontal',(0,-12,1.65),(0,0,1.65),7.65)
s.render.resolution_x=720;s.render.resolution_y=560;s.cycles.samples=18
def bmcheck(ob):
    bm=bmesh.new();bm.from_mesh(ob.data)
    assert all(e.is_manifold for e in bm.edges) and bm.calc_volume()>1e-7,ob.name
    bm.free()
def build(name,V,F,mats,idx,c):
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(V,[],F);mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
    for m in mats:mesh.materials.append(m)
    for p,i in zip(mesh.polygons,idx):p.material_index=i
    ob=bpy.data.objects.new(name,mesh);c.objects.link(ob);bmcheck(ob);return ob
def revolution(name,ctr,ax,u,profile,mats,indices,c,n=8):
    v=ax.cross(u);P=[];F=[];mi=[]
    for rad,z in profile:
        for i in range(n):
            a=(i+.5)*math.tau/n
            P.append(tuple(ctr+ax*z+rad*(math.cos(a)*u+math.sin(a)*v)))
    for j in range(len(profile)):
        k=(j+1)%len(profile)
        for i in range(n):
            m=(i+1)%n; F.append((j*n+i,j*n+m,k*n+m,k*n+i));mi.append(indices[j])
    return build(name,P,F,mats,mi,c)
def cut(ob,tool,material_slot):
    if len(tool.data.materials)==0:tool.data.materials.append(ob.data.materials[material_slot])
    bpy.context.view_layer.objects.active=ob
    md=ob.modifiers.new('Rebaixo geométrico','BOOLEAN');md.operation='DIFFERENCE';md.solver='EXACT';md.object=tool
    bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.data.objects.remove(tool,do_unlink=True);bmcheck(ob)
def save(k,name):
    bpy.context.view_layer.update()
    assert sig==fingerprint()
    s.camera=cam;s.render.filepath='//F02_Passo_%02d.png'%k
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')))
    s.render.filepath=str(out/('F02_Passo_%02d.png'%k));bpy.ops.render.render(write_still=True)
sockets=[]
f=group('F02.01 | Flanges de ancoragem')
for name,(p,r,t) in zip(names,loc):
    fc=p-Z*.004
    flange=revolution('01 Flange octogonal '+name,fc,Z,r,[(.132,0),(.296,0),(.346,.025),(.346,.120),(.318,.152),(.193,.152),(.177,.133),(.132,.036)],[orange,orangeEdge,orangeDark],[0,0,0,1,1,1,2,0],f)
    for q in (r,t,-r,-t):
        bpy.ops.mesh.primitive_cylinder_add(vertices=8,radius=.030,depth=.115,location=fc+q*.245+Z*.156)
        cut(flange,bpy.context.object,2)
    sockets.append(fc+Z*.152)
save(1,'F02_01_Flanges')
vcol=group('F02.02 | Tubos verticais')
AR=.153*1.43; IR=.149
vert=.506
for name,(p,r,t) in zip(names,loc):
    i=names.index(name); q=sockets[i]+Z*vert
    revolution('02 Tubo vertical octogonal '+name,q,Z,r,
       [(.093,-vert-.054),(.119,-vert-.054),(.123,-vert-.025),(.168,-vert-.015),(.220,-vert+.008),(.232,-vert+.029),(AR,-vert+.063),(AR,-.076),(.232,-.054),(.232,-.034),(AR,0),(IR,0),(IR,-vert-.004),(.093,-vert-.042)],
       [steel,edge,dark],[2,1,0,1,1,1,0,1,0,1,1,2,2,2],vcol)
save(2,'F02_02_Verticais')
ecol=group('F02.03 | Joelhos de 90 graus')
bend=.272
terminal=inner-.17
ends=[]
for name,(p,r,t) in zip(names,loc):
    q=sockets[names.index(name)]+Z*vert
    P=[];F=[];mi=[]
    for radius in (AR,IR):
        for i in range(4):
            theta=math.pi*i/6
            center=q+r*(bend*(math.cos(theta)-1))+Z*(bend*math.sin(theta))
            tangent=Z*math.cos(theta)-r*math.sin(theta)
            a1=t.cross(tangent)
            for j in range(8):
                a=(j+.5)*math.tau/8
                P.append(tuple(center+radius*(math.cos(a)*a1+math.sin(a)*t)))
    for offset in (0,32):
        for j in range(3):
            for k in range(8):
                n=(k+1)%8;p1=offset+j*8;p2=p1+8
                F.append((p1+k,p1+n,p2+n,p2+k));mi.append(0 if offset==0 else 2)
    for i in (0,24):
        for k in range(8):
            n=(k+1)%8;F.append((i+k,i+n,32+i+n,32+i+k));mi.append(1)
    build('03 Curva de 90° '+name,P,F,[steel,edge,dark],mi,ecol)
    ends.append(q-r*bend+Z*bend)
save(3,'F02_03_Joelhos')
hcol=group('F02.04 | Tubos horizontais')
endpoint=[]
for name,(p,r,t),q in zip(names,loc,ends):
    L=q.dot(r)-terminal
    assert L>.12,(L,sr,bend)
    revolution('04 Tubo horizontal octogonal '+name,q,-r,Z,
        [(IR,0),(AR,0),(AR,L-.020),(AR-.012,L),(IR,L)],[steel,edge,dark],[1,0,1,1,2],hcol)
    endpoint.append(q-r*L)
save(4,'F02_04_Horizontais')
ccol=group('F02.05 | Abraçadeiras de acoplamento')
for name,(p,r,t),q in zip(names,loc,endpoint):
    clamp=revolution('05 Abraçadeira octogonal '+name,q,r,Z,
        [(.179,0),(.248,0),(.293,.028),(.293,.115),(.256,.148),(.217,.148),(.207,.119),(.207,.020)],
        [orange,orangeEdge,orangeDark],[1,1,0,1,1,2,2,2],ccol)
    for d in (t,-t):
        bpy.ops.mesh.primitive_cube_add(size=1,location=q+r*.073+d*.276)
        cube=bpy.context.object;cube.rotation_euler[2]=math.atan2(r.y,r.x);cube.scale=(.058,.076,.072)
        cut(clamp,cube,2)
    assert min((clamp.matrix_world@v.co).dot(r) for v in clamp.data.vertices)>terminal-1e-6
for i,pt in enumerate(endpoint):
    assert abs(pt.dot(axes[i])-terminal)<1e-6 and abs(pt.dot(Z.cross(axes[i])))<1e-6
assert max(q.z for q in endpoint)-min(q.z for q in endpoint)<1e-6
save(5,'F02_05_Abracadeiras')
for c,fn,h in [(topcam,'F02_Topo.png',680),(frontcam,'F02_Frente.png',430)]:
    s.camera=c;s.render.resolution_y=h;s.render.filepath=str(out/fn);bpy.ops.render.render(write_still=True)
(out/'auditoria.json').write_text(json.dumps(dict(base_unchanged_sha256=sig,base_meshes=len(foundation),flanges=4,recesses_per_flange=4,vertical_tubes=4,elbows=4,facets_per_elbow=3,horizontal_tubes=4,couplers=4,endpoint_plane_radius=terminal,old_endpoint_plane_radius=inner,ends_z=endpoint[0].z,central_clear_square_width=2*terminal,outer_tube_diameter=2*AR,diameter_increase_pct=43,anchor_flange_increase_pct=(.346/.266-1)*100,coupler_increase_pct=(.293/.208-1)*100,max_duct_top_delta=(vert+bend+AR*.9238795)-(.64+.204+.153*.9238795)),indent=2),encoding='utf8')

