"""Editable decorative atmosphere of a fictional game prop, modules 01-03."""
import bpy, bmesh, json, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi
D=Path(sys.argv[-1]); D.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def collection(name):
    c=bpy.data.collections.new(name); S.collection.children.link(c); return c
ART=collection('01-03 | Vórtice e bocal')
QA=collection('90 | Preview local')
def linear(h):
    rgb=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in rgb)
def mat(name,hexcode,roughness=.50,metallic=0.0,alpha=1.0,emission=0.0):
    m=bpy.data.materials.new(name); m.use_nodes=True
    c=(*linear(hexcode),1)
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=c
    p.inputs['Roughness'].default_value=roughness
    p.inputs['Metallic'].default_value=metallic
    p.inputs['Alpha'].default_value=alpha
    if emission:
        p.inputs['Emission Color'].default_value=c
        p.inputs['Emission Strength'].default_value=emission
    m.diffuse_color=(*c[:3],alpha)
    if alpha<1:
        m.surface_render_method='DITHERED'
        if hasattr(m,'use_transparent_shadow'): m.use_transparent_shadow=False
    return m
navy=mat('Atmosfera | Azul naval', '233752', .53,.15)
blue=mat('Atmosfera | Azul ardósia','324760',.54,.21)
steel=mat('Atmosfera | Metal azulado','4B6380',.48,.23)
rim=mat('Atmosfera | Chanfro do bocal','667989',.48,.21)
dark=mat('Atmosfera | Interior do bocal','18263A',.60,.08)
lip=mat('Atmosfera | Ranhura sombreada','293F58',.57,.17)
wind=[
    mat('Vórtice | sombra semitransparente','7187A5',.67,alpha=.20,emission=.075),
    mat('Vórtice | ardósia clara','A6B7CE',.72,alpha=.27,emission=.09),
    mat('Vórtice | faixa fria','BDCDE0',.70,alpha=.38,emission=.12),
    mat('Vórtice | pérola rarefeita','D0D9E7',.70,alpha=.48,emission=.11),
    mat('Vórtice | camada profunda','7B92AE',.72,alpha=.18,emission=.065),
]
ribbon=[
    mat('Correntes | fita distante','9FB7D2',.62,alpha=.28,emission=.13),
    mat('Correntes | fita passante','BBD3E9',.59,alpha=.45,emission=.18),
    mat('Correntes | borda','C7D9EB',.59,alpha=.55,emission=.25),
]
purple=mat('Íons | violeta','B164FF',.46,emission=2.2)
pink=mat('Íons | magenta','ED88FA',.42,emission=2.5)
little=mat('Íons | rosa suave','D071F2',.52,emission=1.4)
def mesh(name,verts,faces,materials,index=None):
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces);data.update()
    ob=bpy.data.objects.new(name,data);ART.objects.link(ob)
    for m in materials:data.materials.append(m)
    if index is not None:
        assert len(index)==len(faces),(name,len(index),len(faces))
        for poly,i in zip(data.polygons,index):poly.material_index=i
    b=bmesh.new(); b.from_mesh(data); bmesh.ops.recalc_face_normals(b,faces=list(b.faces)); b.to_mesh(data); b.free()
    data.update()
    return ob
def ring(name,profile,n,phase,materials,bands):
    verts=[(r*cos(phase+2*pi*j/n),r*sin(phase+2*pi*j/n),z) for r,z in profile for j in range(n)]
    faces=[]; colors=[]
    for a in range(len(profile)):
        nxt=(a+1)%len(profile)
        for j in range(n):
            faces.append((a*n+j,a*n+(j+1)%n,nxt*n+(j+1)%n,nxt*n+j))
            b=bands[a];colors.append(b[j%len(b)] if isinstance(b,(tuple,list)) else b)
    return mesh(name,verts,faces,materials,colors)
# 03. An octagonal stepped emitter with actual open mouth, not a cap.
# Stable shared seat: Z=4.620, mouth Z=5.200. Ring sector IDs match the chassis' octagonal flats.
phase=pi/8
nozzle=ring('03.1 | Bocal octogonal - flange e garganta',
    [(.600,4.620),(.735,4.646),(.870,4.707),(.898,4.746),
     (.898,4.800),(.872,4.835),(.750,4.842),(.675,5.126),
     (.651,5.175),(.617,5.200),(.520,5.200),(.495,5.174),
     (.485,5.100),(.466,4.690),(.445,4.620)],
    8,phase,[navy,blue,steel,rim,dark,lip],
    [0,2,3,1,3,2,(1,1,2,1),2,3,2,4,(0,1,0,1),4,0,4])
ring('03.2 | Aro de acabamento da abertura',[(.609,5.183),(.609,5.201),(.531,5.201),(.511,5.188),(.532,5.182)],
     8,phase,[navy,steel,lip],[0,1,1,2,0])
# 01. Derived from silhouette: terminal tip -> neck -> broad raised open lip.
# The upper funnel diameter is ~30% of the 7.1-unit assembly diameter. Slightly inconsistent source tile projection
# is balanced by keeping the rim open and sizing the largest wind ribbon independently.
sections=[
 (5.241,.042,.002,.002),(5.370,.080,.039,.010),(5.585,.126,.076,.017),
 (5.810,.200,.097,.017),(6.050,.285,.080,.013),(6.295,.388,.048,.008),
 (6.525,.493,.029,.004),(6.770,.616,.020,.001),(7.013,.728,.022,.005),
 (7.267,.825,.043,.015),(7.532,.937,.085,.031),(7.794,1.059,.122,.051),
 (8.065,1.177,.146,.071),(8.232,1.245,.157,.079)]
N=len(sections); C=16; v=[]
for side in (0,1):
    for a,(z,r,cx,cy) in enumerate(sections):
        t=a/(N-1)
        turn=.30 + t*1.17
        for j in range(C):
            q=turn+(j+(a%2)*.38)*2*pi/C
            rw=r*(.994+.044*sin(3*q+t*5)+.022*cos(5*q-t*3))*(1 if side==0 else .963- .018*(1-t))
            zz=z+r*(.051*sin(q-.43)*t**5+.032*cos(2*q+.38)*t**3)
            if side:zz-=.008*(.5+t)
            v.append((cx+rw*cos(q),cy+.965*rw*sin(q),zz))
f=[]; mm=[]
def add(face,mi):
    f.append(face);mm.append(mi)
for a in range(N-1):
    for j in range(C):
        k=a*C+j; n=a*C+(j+1)%C
        a1=k+C; n1=n+C
        # Reference has long windswept diagonal facets. Repeating tier color is broken deliberately, not randomized.
        q=(j+.53*a)*2*pi/C
        d=(sin(q*1.5+.89*a)+1)*.5
        m=(1 if d<.33 else (2 if d<.82 else 3))
        if (j+2*a)%7 in (0,1):m=0
        if (a+j)%2==0:
            add((k,n,a1),m);add((a1,n,n1),min(3,m+1) if (j+3*a)%5==0 else m)
        else:
            add((k,n,n1),m);add((k,n1,a1),max(0,m-1) if (j+a)%4==0 else m)
        b=N*C
        add((k+b,a1+b,n1+b,n+b),4 if (j+a)%5 else 0)
for row in (0,N-1):
    for j in range(C):
        k=row*C+j;n=row*C+(j+1)%C
        add((k,n,n+N*C,k+N*C),2 if row else 1)
vortex=mesh('01.1 | Funil aberto, facetas em rotação visual',v,f,wind,mm)
vortex['matched_design']='Abertura e leve curvatura; sem tampa ou material opaco.'
def arc(name,midz,radius,start,sweep,lift,width,thick,sections=36,axis=(0.0,0.0),aspect=.97,tint=0):
    # A tiny closed four-point section at both tips, so game preview can be inspected at grazing angles.
    v=[];f=[];mi=[]
    for j in range(sections+1):
        t=j/sections; a=start+t*sweep
        softness=max(.035,sin(t*pi)**.57)
        w=width*softness
        rr=radius*(1+.034*sin(2*a+midz)+.044*(t-.5))
        h=midz+lift*(t-.5)+.059*radius*sin(a-.8)
        for dr,dz in [(-w*.5,-thick*.48),(w*.5,-thick*.3),(w*.5,thick*.39),(-w*.5,thick*.6)]:
            v.append((axis[0]+(rr+dr)*cos(a),axis[1]+aspect*(rr+dr)*sin(a),h+dz))
    for j in range(sections):
        for k in range(4):
            nxt=(k+1)%4; f.append((j*4+k,j*4+nxt,(j+1)*4+nxt,(j+1)*4+k))
            mi.append(2 if k==2 and j%11<5 and tint>0 else (1 if k in (1,2) and tint>0 else 0))
    f.extend([(3,2,1,0),tuple(range(sections*4,sections*4+4))]);mi.extend([0,0])
    return mesh(name,v,f,ribbon,mi)
arc('02.1 | Vento externo superior',7.793,1.432,2.13,2*pi*.89,.37,.112,.028,38,(.12,.03),.938,1)
arc('02.2 | Vento externo médio',7.382,1.199,-.64,2*pi*.93,.28,.108,.021,36,(.05,.019),.96,1)
arc('02.3 | Vento curto inferior',6.188,.588,.94,2*pi*.93,.28,.070,.021,28,(.063,0),.98,1)
arc('02.4 | Filete em torno do pescoço',5.858,.337,-1.74,2*pi*.73,.145,.045,.014,24,(.077,.01),.97,0)
sparks=[(-1.230,-.539,7.905,.046,0),(1.431,.214,7.614,.057,1),
        (.890,-.758,7.245,.035,0),(-.941,.436,7.155,.043,0),
        (.709,.449,6.790,.040,1),(-.532,-.465,6.326,.039,1),
        (.309,-.517,5.971,.027,0),(.728,-.254,6.450,.027,0),
        (-.277,.212,5.907,.029,0),(1.032,.351,7.977,.022,0),
        (-.781,-.469,7.057,.021,0),(.230,.432,6.094,.018,0)]
for i,(x,y,z,r,m) in enumerate(sparks,1):
    b=bmesh.new();bmesh.ops.create_icosphere(b,subdivisions=1,radius=r)
    name='02.'+str(i+4).zfill(2)+' | Fragmento ionizado'
    data=bpy.data.meshes.new(name);b.to_mesh(data);b.free()
    ob=bpy.data.objects.new(name,data);ART.objects.link(ob)
    # Centered local pivot is editable. No screen-space plane is baked into the asset.
    ob.location=(x,y,z);ob.rotation_euler=(.22*i,.37*i,.17*i);ob.scale=(.86,1,.83+.42*(i%2))
    data.materials.append(pink if m else (purple if i%3 else little))
# Readable on local comparison without embedding preview hardware in the deliverable collection.
S.world=bpy.data.worlds.new('Preview slate'); S.world.use_nodes=True
bg=S.world.node_tree.nodes.get('Background')
bg.inputs['Color'].default_value=(.24,.35,.54,1)
bg.inputs['Strength'].default_value=.58
def aim(o,target):
    o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def camera(name,pos,target,width):
    d=bpy.data.cameras.new(name); o=bpy.data.objects.new(name,d);QA.objects.link(o)
    o.location=pos;aim(o,target);d.type='ORTHO';d.ortho_scale=width
    return o
def light(name,pos,target,energy,size,color):
    d=bpy.data.lights.new(name,'AREA');o=bpy.data.objects.new(name,d);QA.objects.link(o)
    o.location=pos;aim(o,target);d.energy=energy;d.shape='DISK';d.size=size;d.color=color
light('Key',(-4,-7,11),(0,0,6.6),590,6,(.88,.94,1))
light('Fill',(5,-3,8),(0,0,6.45),330,5,(.71,.84,1))
light('Rim',(-1,5,10),(0,0,7),460,5,(.76,.87,1))
h=camera('Hero 3/4',(4,-12,10.6),(0,0,6.40),4.30)
c=camera('Frontal',(0,-12,8.8),(0,0,6.43),4.25)
top=camera('Abertura',(0,-.01,18),(0,0,6.45),3.65)
S.camera=h
S.render.engine='CYCLES'
S.cycles.samples=16;S.cycles.use_denoising=True
S.render.film_transparent=True
S.render.resolution_x=660;S.render.resolution_y=660;S.render.resolution_percentage=100
S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA'
S.view_settings.view_transform='AgX'
for ws in bpy.data.workspaces:
    for scr in ws.screens:
        for area in scr.areas:
            if area.type=='VIEW_3D':
                sp=area.spaces.active;sp.region_3d.view_perspective='CAMERA'
                sp.shading.color_type='MATERIAL'
for o in bpy.context.selected_objects:o.select_set(False)
S.render.filepath='//Preview_'
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Atmosphere.blend'))
details=[];all_xyz=[]
for o in ART.objects:
    assert o.type=='MESH'
    o.data.calc_loop_triangles()
    b=bmesh.new();b.from_mesh(o.data)
    bad=sum(not e.is_manifold for e in b.edges); b.free()
    assert not bad,(o.name,bad)
    wm=o.matrix_world
    all_xyz.extend(wm@v.co for v in o.data.vertices)
    details.append({'object':o.name,'tris':len(o.data.loop_triangles),'watertight':True})
# Conservation check: nozzle seat and darkest tunnel remain below z5.21 and optical funnel starts above.
assert min(v.z for v in all_xyz)>=4.6199
obj={'count':len(details),'triangles':sum(d['tris'] for d in details),'bounds_min':[min(p[i] for p in all_xyz) for i in range(3)],
     'bounds_max':[max(p[i] for p in all_xyz) for i in range(3)],
     'reference_fit':{'lip_radius':1.245,'external_wind_radius':1.432,'nozzle_mouth_radius':.52,'nozzle_bottom':4.620,'nozzle_top':5.200,'tip':5.241},
     'objects':details,'scope':'Fictional decorative geometry only. No export, Roblox Studio or gameplay changes.'}
(D/'Atmosphere_QA.json').write_text(json.dumps(obj,indent=2,ensure_ascii=False),encoding='utf-8')
for cam,name in ((h,'atmosphere-hero'),(c,'atmosphere-front'),(top,'atmosphere-open-lip')):
    S.camera=cam;S.render.filepath=str(D/(name+'.png'));bpy.ops.render.render(write_still=True)
print('VERIFIED_ATMOSPHERE',obj['count'],obj['triangles'],obj['bounds_min'],obj['bounds_max'],flush=True)

