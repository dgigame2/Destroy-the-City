import bpy,hashlib,json,math,sys,struct
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,radians
root=Path(sys.argv[-1]);d=root/'fase05-vortice'/'ajuste-final-r02';d.mkdir(exist_ok=True)
src=d.parent/'F05_04_Vortice_Completo.blend'
bpy.ops.wm.open_mainfile(filepath=str(src))
s=bpy.context.scene;s.frame_set(30)
source_hash=hashlib.sha256(src.read_bytes()).hexdigest()
rings=[o for o in s.objects if o.type=='MESH' and o.name.startswith('05 Vento ')]
particles=[o for o in s.objects if o.type=='MESH' and o.name.startswith('04 Particula ')]
assert len(rings)==len(particles)==12
targets=set(rings+particles)
foundation=[o for o in s.objects if o.type=='MESH' and o not in targets]
prev=(root/'build_fase02_dutos_r02.py').read_text(encoding='utf-8-sig')
exec(prev[prev.index('def fingerprint():'):prev.index('sig=fingerprint()')])
def signature():
    def settings(o):
        out=[]
        for m in o.data.materials:
            if m and m.use_nodes:
                for n in m.node_tree.nodes:
                    for sock in n.inputs:
                        a=getattr(sock,'default_value',None)
                        out.append((m.name,n.name,sock.name,tuple(a) if hasattr(a,'__len__') and not isinstance(a,str) else str(a)))
        return out
    return fingerprint(),hashlib.sha256(repr([settings(o) for o in foundation]).encode()).hexdigest()
before=signature()
positions=lambda: {o.name:tuple(tuple(v) for v in o.matrix_world) for o in targets}
pos0=positions()
tris=lambda: sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in targets)
t0=tris()
c=bpy.data.collections.new('90f | Cameras de validacao final');s.collection.children.link(c)
def camera(n,l,p,ortho):
    m=bpy.data.cameras.new(n);m.type='ORTHO';m.ortho_scale=ortho
    o=bpy.data.objects.new(n,m);c.objects.link(o);o.location=l;o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
    return o
cam=camera('R02 | Vortice e quatro conjuntos',(.50,-5.2,15.1),(0,0,5.24),5.72)
top=bpy.data.objects['F05 | Topo'];hero=bpy.data.objects['F05 | Tres quartos']
s.cycles.samples=24;s.cycles.use_denoising=True
def render(o,fn,w,h):
    s.camera=o;s.render.resolution_x=w;s.render.resolution_y=h;s.render.filepath=str(d/(fn+'.png'));bpy.ops.render.render(write_still=True)
if not (d/'Detalhe_antes.png').is_file():render(cam,'Detalhe_antes',960,860)
if not (d/'Topo_antes.png').is_file():render(top,'Topo_antes',870,870)
for o in particles:
    for v in o.data.vertices:v.co*=1.29
materials={m for o in particles for m in o.data.materials}
pal=[(.94,.017,.44),(.025,.76,1.0),(.44,.035,1.0),(.025,.91,.97)]
for m in materials:
    i=int(m.name.split('Particula ')[1][0])
    k=.62 if 'sombra' in m.name else .86 if 'face clara' in m.name else 1.0
    col=tuple(min(1,ch*k+(.105 if 'face clara' in m.name else 0)) for ch in pal[i])
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*col,1)
    bs.inputs['Emission Color'].default_value=(*col,1)
    bs.inputs['Emission Strength'].default_value=1.48 if 'sombra' in m.name else 2.55 if 'face clara' in m.name else 2.15
    m.diffuse_color=(*col,1)
cz=next(o for o in foundation if o.name=='02 Faixa superior do vao central')
zMax=max((cz.matrix_world@v.co).z for v in cz.data.vertices)
expected_off=[1.407,1.641,1.895]
z=Vector((0,0,1)); angles=[];errors=[];thickness=[[],[],[]]
for i,n in enumerate(('NE','NO','SO','SE')):
    theta=pi/4+i*pi/2;r=Vector((cos(theta),sin(theta),0))
    a=r*cos(radians(44))+z*sin(radians(44));c0=r*.754+z*(zMax-.476+.155)
    lens=next(o for o in foundation if o.name=='04 Lente ciano facetada '+n)
    lens_p=sum((lens.matrix_world@v.co for v in lens.data.vertices),Vector())/len(lens.data.vertices)
    assert (lens_p-c0).cross(a).length<3e-6
    for j,off in enumerate(expected_off,1):
        ob=next(o for o in rings if o.name==f'05 Vento {n} {j}')
        assert max(abs(x) for x in ob.rotation_euler)<1e-6 and max(abs(k-1) for k in ob.scale)<1e-6
        assert (ob.location-(c0+a*off)).length<3e-6
        radial=lambda p:p-a*p.dot(a)
        radii=[radial(v.co).length for v in ob.data.vertices]
        mean=(min(radii)+max(radii))/2
        for v in ob.data.vertices:
            p=v.co
            q=radial(p)
            v.co=q.normalized()*(mean+1.30*(q.length-mean))+a*p.dot(a)*1.30
        points=[v.co.copy() for v in ob.data.vertices]
        rs=[radial(p).length for p in points]
        thickness[j-1].append(max(rs)-min(rs))
        ctr=sum(points,Vector())/len(points)+ob.location
        errors.append((ctr-lens_p).cross(a).length)
        p0,p1,p2=[sum((points[k+i0*10] for i0 in range(4)),Vector())/4 for k in (0,3,6)]
        normal=(p1-p0).cross(p2-p0).normalized()
        angles.append(math.degrees(math.atan2(normal.cross(a).length,abs(normal.dot(a)))))
assert max(errors)<3e-6 and max(angles)<.03
assert max(max(g)-min(g) for g in thickness)<2e-6
assert positions()==pos0 and tris()==t0 and signature()==before
assert hashlib.sha256(src.read_bytes()).hexdigest()==source_hash
s.camera=hero;s.render.resolution_x=880;s.render.resolution_y=835;s.render.filepath='//Vista_final.png'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(d/'F05_Vortice_Completo_Ajuste_Final.blend'))
(d/'auditoria.json').write_text(json.dumps(dict(locked_meshes=len(foundation),locked_geometry_sha=before[0],locked_material_sha=before[1],source_sha=source_hash,particles=12,particle_scale=1.29,ring_thickness=1.30,wind_rings=12,groups=4,max_center_error=max(errors),max_angle_error_degrees=max(angles),target_triangles_same=t0,animation_unchanged=True),indent=2))
render(cam,'Detalhe_depois',960,860);render(top,'Topo_depois',870,870);render(hero,'Vista_final',880,835)



