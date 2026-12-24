import bpy, bmesh, math, json, sys
from pathlib import Path
from mathutils import Vector
from mathutils.kdtree import KDTree

OUT = Path(sys.argv[-1])
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
main = bpy.data.collections.new("05-10 | Núcleo e colar")
scene.collection.children.link(main)
def group(name):
    c=bpy.data.collections.new(name); main.children.link(c); return c
upper = group("05 | Colar de contenção")
sleeve = group("06 | Bucha estriada")
glass1 = group("07 | Cúpula superior ciano")
power = group("08 | Cristal flutuante")
glass2 = group("09 | Cúpula inferior ciano")
lower = group("10 | Ancoragem e garras")

def srgb(h):
    v=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(q/12.92 if q<=.04045 else ((q+.055)/1.055)**2.4 for q in v)
def mat(name,h,metal=0.25,rough=.42,alpha=1,emit=0):
    c=srgb(h); m=bpy.data.materials.new(name); m.diffuse_color=(*c,alpha)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*c,1)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    p.inputs['Alpha'].default_value=alpha
    p.inputs['Emission Color'].default_value=(*c,1)
    p.inputs['Emission Strength'].default_value=emit
    if alpha<1: m.surface_render_method='DITHERED'
    return m

gray=mat("VM | Cinza médio", "8798A4")
pale=mat("VM | Cinza claro", "BCC8CB")
chamfer=mat("VM | Chanfro cinza", "A2B2B9")
slate=mat("VM | Aço sombreado", "586B7A")
navy=mat("VM | Azul estrutural", "344B69")
dark=mat("VM | Rebaixo azul escuro", "213653")
steelblue=mat("VM | Azul intermediário", "536F8D")
orange=mat("VM | Painel cobre", "CF7F37",.22,.38)
brass=mat("VM | Aresta cobre", "ECAD64",.22,.36)
orangeside=mat("VM | Cobre sombra", "A4572C",.2,.44)
accent=mat("VM | Ciano do colar", "64D9E8",.08,.30,1,.75)
glass=[
    mat("VM | Cúpula ciano A", "5CE2E8",.08,.3,.40,.19),
    mat("VM | Cúpula ciano B", "6CEDF1",.10,.28,.51,.20),
    mat("VM | Cúpula ciano C", "48C8D5",.05,.31,.31,.13),
    mat("VM | Cúpula ciano D", "8FF5F6",.10,.27,.48,.30),
]
rim_glass=mat("VM | Labio ciano da cúpula", "7FF3F2",.12,.26,.58,.23)
crystal=[
    mat("VM | Plasma face viva", "6AF4F8",.02,.24,1,1.30),
    mat("VM | Plasma face fria", "38CFE4",.03,.26,1,1.03),
    mat("VM | Plasma face clara", "C2FCF5",.02,.24,1,1.45),
    mat("VM | Plasma face azul", "50E3EF",.02,.22,1,1.05),
]

def mesh(name,col,v,f,mats,mi=None):
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],f); me.update()
    for m in mats:me.materials.append(m)
    if mi:
        assert len(mi)==len(me.polygons)
        for p,color in zip(me.polygons,mi):p.material_index=color
    bm=bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces)); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me);col.objects.link(o);return o

PH=math.pi/8
def ring(name,col,profile,mats,mi,n=8,phase=PH):
    """Closed annular cross-section: each (radius,z) is one row of the ring."""
    v=[(r*math.cos(phase+2*math.pi*i/n),r*math.sin(phase+2*math.pi*i/n),z)
      for r,z in profile for i in range(n)]
    rows=len(profile)
    f=[(j*n+i,j*n+(i+1)%n,((j+1)%rows)*n+(i+1)%n,((j+1)%rows)*n+i)
      for j in range(rows) for i in range(n)]
    return mesh(name,col,v,f,mats,[k for k in mi for _ in range(n)])

def orient(rad,tan,z,a):
    c,s=math.cos(a),math.sin(a)
    return (rad*c-tan*s,rad*s+tan*c,z)
def seated_block(name,col,a,lo,hi,wide,z0,z1,mats,bev=.022,slant=0):
    """Small plate attached to a polygon face or used as one of its radially repeated clips."""
    assert min(hi-lo,wide,z1-z0)>2*bev,(name,lo,hi,wide,z0,z1,bev)
    tw=wide/2
    outline=[(-tw+bev,z0),(tw-bev,z0),(tw,z0+bev),(tw,z1-bev),
             (tw-bev,z1),(-tw+bev,z1),(-tw,z1-bev),(-tw,z0+bev)]
    layers=[(lo,.88),(hi,1)]
    v=[orient(r+slant*(z-z0)/(z1-z0),t*k,z0+(z-z0)*k+(z1-z0)*(1-k)/2,a)
       for r,k in layers for t,z in outline]
    f=[tuple(range(7,-1,-1)),tuple(range((len(layers)-1)*8,len(layers)*8))]
    mi=[0,0]
    for j in range(len(layers)-1):
        for i in range(8):
            q=(i+1)%8
            f.append((j*8+i,j*8+q,(j+1)*8+q,(j+1)*8+i))
            mi.append(min(1+(1 and j),len(mats)-1))
    return mesh(name,col,v,f,mats,mi)

# 05: an eight-sided casing, chamfered light faces, dark inner cavity.
ring("05.A Casco octogonal usinado",upper,
     [(1.10,3.905),(1.28,3.92),(1.48,4.045),(1.53,4.365),(1.455,4.535),
      (1.31,4.605),(1.025,4.605),(.98,4.555),(.98,4.02),(1.005,3.905)],
     [gray,pale,chamfer,slate,navy,dark],[3,0,0,2,1,1,2,4,5,3])
ring("05.B Faixa de assento azul",upper,
     [(1.235,3.945),(1.395,3.945),(1.465,4.013),(1.475,4.085),(1.385,4.085),(1.235,4.01)],
     [navy,steelblue,dark],[2,1,0,0,2,2])

for i in range(8):
    a=i*math.pi/4
    if i%2==0:
        seated_block(f"05.C{i+1} Placa de cobre",upper,a,1.366,1.494,.69,4.065,4.311,
                     [orange,orangeside,brass],.026,.005)
        seated_block(f"05.D{i+1} Junta central da placa",upper,a,1.48,1.512,.037,4.079,4.288,
                     [orangeside,orange,brass],.006)
        seated_block(f"05.E{i+1} Trava superior do painel",upper,a,1.299,1.40,.65,4.447,4.569,
                     [gray,slate,pale],.02,-.035)
    else:
        seated_block(f"05.F{i+1} Moldura angular cinza",upper,a,1.324,1.48,.536,4.019,4.445,
                     [chamfer,slate,pale],.035,-.061)
        seated_block(f"05.G{i+1} Ventilação azul escura",upper,a,1.436,1.518,.337,4.077,4.404,
                     [dark,navy,steelblue],.018,-.057)
        seated_block(f"05.H{i+1} Duto ciano estreito",upper,a,1.495,1.53,.089,4.127,4.354,
                     [accent,navy,steelblue],.009,-.057)

# 06: mate into top-center nozzle and preserve the visibly hollow metallic interior.
ring("06.A Cilindro estriado oco",sleeve,
     [(.87,4.116),(.94,4.15),(.94,4.538),(.89,4.58),(.69,4.58),(.665,4.55),(.665,4.16),(.70,4.116)],
     [slate,gray,navy,dark,pale],[1,0,1,4,1,2,3,0],n=16)
ring("06.B Arruela superior da bucha",sleeve,
     [(.682,4.47),(.995,4.47),(1.012,4.508),(1.012,4.613),(.973,4.656),(.68,4.656),(.65,4.628),(.65,4.516)],
     [slate,chamfer,pale,navy,dark],[0,0,0,1,2,1,3,4],n=16)
ring("06.C Arruela inferior da bucha",sleeve,
     [(.71,4.12),(.965,4.12),(.994,4.147),(.994,4.212),(.963,4.23),(.71,4.23),(.682,4.215),(.682,4.145)],
     [slate,chamfer,gray,navy,dark],[0,1,2,1,1,2,3,4],n=16)
for i in range(12):
    a=i*math.pi/6
    seated_block(f"06.D{i+1:02} Estria axial",sleeve,a,.915,.969,.083,4.212,4.487,[gray,slate,chamfer],.014)
    if i%3!=1: seated_block(f"06.E{i+1:02} Janela de topo",sleeve,a,.803,.917,.091,4.644,4.663,[navy,dark,steelblue],.004)

# 07/09: individually editable nested shells, not flat panels; their shared lip is hidden under the datum band.
CENTER=2.89
R=1.02
def dome(name,col,sign):
    n=12; lat=[0,math.pi/12,2*math.pi/12,3*math.pi/12,5*math.pi/12]
    v=[]; f=[]; mi=[]
    rowcount=len(lat)
    for ir,rad in enumerate((R,R-.026)):
        for j,p in enumerate(lat):
            for i in range(n):
                a=PH+(i+.50*(j%2))*2*math.pi/n
                v.append((rad*math.cos(p)*math.cos(a),rad*math.cos(p)*math.sin(a),CENTER+sign*rad*math.sin(p)+sign*.003))
        v.append((0,0,CENTER+sign*rad+sign*.003))
    per=rowcount*n+1
    def face(ids,k):
        f.append(ids);mi.append(k)
    for ir in range(2):
        off=ir*per
        for j in range(rowcount-1):
            for i in range(n):
                k=(i+1)%n
                x,y,u,w=off+j*n+i,off+j*n+k,off+(j+1)*n+i,off+(j+1)*n+k
                colr=((i%4)+j+(1 if sign<0 else 0))%4
                if j%2==0:
                    face((x,y,u),colr if ir==0 else 2)
                    face((y,w,u),(colr+1)%4 if ir==0 else 2)
                else:
                    face((x,y,w),colr if ir==0 else 2)
                    face((x,w,u),(colr+1)%4 if ir==0 else 2)
        for i in range(n):
            face((off+(rowcount-1)*n+i,off+(rowcount-1)*n+(i+1)%n,off+per-1),
                 i%4 if ir==0 else 2)
    for i in range(n):
        j=(i+1)%n
        face((i,j,per+j,per+i),4)
    return mesh(name,col,v,f,glass+[rim_glass],mi)

dome("07.A Cristal externo — cúpula superior",glass1,1)
dome("09.A Cristal externo — cúpula inferior",glass2,-1)
ring("09.B União ciano da linha equatorial",glass2,
     [(1.001,CENTER-.020),(1.025,CENTER-.02),(1.031,CENTER-.007),
      (1.031,CENTER+.007),(1.025,CENTER+.020),(1.001,CENTER+.020)],
      [rim_glass,glass[2]],[0,0,0,0,0,1],n=16)

# 08: asymmetric facets but symmetric projection; anchored in visual negative space.
v=[(0,0,3.545)]
rows=[(.398,3.28,math.pi/8),(.604,2.88,math.pi/8+math.pi/8),(.400,2.57,math.pi/8)]
for r,z,phase in rows:
    v.extend((r*math.cos(phase+i*math.pi/4),r*math.sin(phase+i*math.pi/4),z) for i in range(8))
v.append((0,0,2.285))
f=[]; cl=[]
for i in range(8):
    j=(i+1)%8
    f.extend([(0,1+i,1+j),(17+i,17+j,25)])
    cl.extend([2 if i%2 else 0,1 if i%2 else 3])
for k in range(2):
    for i in range(8):
        j=(i+1)%8
        a,b,c,d=1+8*k+i,1+8*k+j,9+8*k+j,9+8*k+i
        f.extend([(a,b,d),(b,c,d)])
        cl.extend([(k+i)%4,((k+i)+1)%4])
mesh("08.A Cristal de plasma — peça suspensa",power,v,f,crystal,cl)

# 10: lower octagonal socket, brushed cheeks and separately editable galvanised clip feet.
ring("10.A Anel de ancoragem octogonal",lower,
     [(1.115,1.425),(1.345,1.425),(1.41,1.48),(1.41,1.713),(1.49,1.774),(1.49,1.849),
      (1.424,1.937),(.97,1.937),(.915,1.884),(.915,1.62),(.97,1.425)],
     [gray,chamfer,pale,slate,navy,dark],[3,0,0,3,0,1,2,1,4,5,4])
ring("10.B Faixa cobre segmentada",lower,
     [(1.308,1.525),(1.418,1.525),(1.458,1.545),(1.458,1.689),(1.427,1.713),(1.308,1.713)],
     [orangeside,orange,brass],[0,0,1,2,1,0])
ring("10.C Acoplador superior de cristal",lower,
     [(.944,1.859),(1.035,1.859),(1.061,1.887),(1.061,1.955),(1.033,1.984),(.944,1.984),(.927,1.962),(.927,1.884)],
     [navy,chamfer,pale],[0,0,1,2,2,1,0,0],n=16)
for i in range(8):
    a=i*math.pi/4
    seated_block(f"10.D{i+1} Separador cinza",lower,a,1.294,1.46,.18,1.493,1.838,[gray,slate,chamfer],.022,-.026)
    if i%2==0:
        seated_block(f"10.E{i+1} Garras da base internas",lower,a,1.311,1.676,.325,1.423,1.605,[navy,dark,steelblue],.036,-.105)
        seated_block(f"10.F{i+1} Travamento de aço",lower,a,1.41,1.546,.214,1.561,1.8,[chamfer,slate,pale],.021,-.074)
    else:
        seated_block(f"10.E{i+1} Sapata inferior",lower,a,1.287,1.591,.348,1.422,1.564,[navy,dark,steelblue],.033)
        seated_block(f"10.F{i+1} Pino da sapata",lower,a,1.549,1.614,.058,1.447,1.522,[steelblue,navy,chamfer],.008)


# Extend both support sockets into the dome poles, removing dark empty cavities.
def shallow_seat(name,col,levels,materials):
    vv=[(r*math.cos(PH+i*math.pi/4),r*math.sin(PH+i*math.pi/4),z)
        for r,z in levels for i in range(8)]
    ff=[tuple(range(7,-1,-1)),tuple(range(8*(len(levels)-1),8*len(levels)))]
    mids=[0,len(materials)-1]
    for j in range(len(levels)-1):
        for i in range(8):
            k=(i+1)%8
            ff.append((j*8+i,j*8+k,(j+1)*8+k,(j+1)*8+i));mids.append(j%len(materials))
    return mesh(name,col,vv,ff,materials,mids)
seat_mag=mat("VM | Pátina do assento ciano", "54BDC9",.15,.37,1,.18)
shallow_seat("10.G Assento raso ciano do polo inferior",lower,
             [(.959,1.744),(.912,1.81),(.829,1.882),(.422,1.904)],
             [navy,steelblue,seat_mag])
shallow_seat("06.F Assento do polo superior",sleeve,
             [(.43,3.884),(.731,3.922),(.922,4.024)],
             [steelblue,navy,slate])


# Neutral studio scene for this module only; merger imports main, not this collection.
preview=bpy.data.collections.new("98 | Prévia isolada")
scene.collection.children.link(preview)
world=bpy.data.worlds.new("Azul neutro")
scene.world=world; world.use_nodes=True
w=world.node_tree.nodes.get("Background")
w.inputs['Color'].default_value=(*srgb("45586C"),1)
w.inputs['Strength'].default_value=.7
def area(name,pos,energy,char,size):
    a=bpy.data.lights.new(name,'AREA')
    a.energy=energy;a.color=srgb(char);a.size=size
    ob=bpy.data.objects.new(name,a);preview.objects.link(ob)
    ob.location=pos; ob.rotation_euler=(Vector((0,0,3.10))-ob.location).to_track_quat('-Z','Y').to_euler()
area("Key",(-3.6,-5.5,7.0),620,"FBFCFF",5)
area("Fill",(3.2,-1.8,6.0),340,"C6EAFB",4)
area("Rim",(0,3.1,6.3),390,"DAF2FF",3.5)
camera=bpy.data.cameras.new("Câmera 3/4 da peça")
co=bpy.data.objects.new("Câmera 3/4 da peça",camera);preview.objects.link(co)
co.location=(4,-9,5.8); co.rotation_euler=(Vector((0,0,3.04))-co.location).to_track_quat('-Z','Y').to_euler()
camera.type='ORTHO'; camera.ortho_scale=3.9;scene.camera=co
scene.render.engine='CYCLES'; scene.cycles.samples=28;scene.cycles.use_denoising=True
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.film_transparent=True
scene.render.resolution_x=740;scene.render.resolution_y=740;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX'
scene.render.filepath='//Core_Preview.png'
for scr in bpy.data.screens:
    for ar in scr.areas:
        if ar.type=='VIEW_3D':
            ar.spaces.active.region_3d.view_distance=5.8
            ar.spaces.active.region_3d.view_location=(0,0,3.04)

pts=[]
tri=0; report={}
for c in main.children:
    report[c.name]={'meshes':len(c.objects),'triangles':0}
    for o in c.objects:
        m=o.data;m.calc_loop_triangles()
        n=len(m.loop_triangles); tri+=n
        report[c.name]['triangles']+=n
        bm=bmesh.new();bm.from_mesh(m)
        assert all(e.is_manifold for e in bm.edges),o.name
        assert all(p.area>1e-8 for p in m.polygons),o.name
        bm.free()
        pts.extend(Vector(v.co) for v in m.vertices)
lo=[min(v[i] for v in pts) for i in range(3)]
hi=[max(v[i] for v in pts) for i in range(3)]
assert lo[2]>=1.42 and hi[2]<=4.667
assert abs(lo[0]+hi[0])<1e-5 and abs(lo[1]+hi[1])<1e-5
assert tri<4300,tri
d={'bounds':{'min':lo,'max':hi},'triangles':tri,'groups':report,'all_meshes_manifold':True,
   'mounting':{'base_deck_z':1.43,'pipe_cardinal_target_z':2.76,'pipe_cardinal_target_radius':1.01,
               'upper_nozzle_seat_z':4.656,'upper_arm_mount_radius':1.10},'core_center_z':CENTER,
   'main_collection':main.name}
(OUT/'Core_QA.json').write_text(json.dumps(d,indent=2,ensure_ascii=False),encoding='utf8')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Core.blend'))
print(json.dumps(d,ensure_ascii=False),flush=True)
if "--preview" in sys.argv: bpy.ops.render.render(write_still=True)

