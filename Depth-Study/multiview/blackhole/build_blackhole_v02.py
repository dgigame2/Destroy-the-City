"""Black Hole: edit-ready reconstruction of the assembled 16-sector reference."""
import bpy,bmesh,sys,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
out=Path(sys.argv[-1]).resolve(); out.mkdir(parents=True,exist_ok=True)
src=out.parents[1]/'source'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.name='Black Hole - assembled'
sc.unit_settings.system='NONE'
asset=bpy.data.collections.new('01 BLACK HOLE · editable geometry');sc.collection.children.link(asset)
views=bpy.data.collections.new('02 REVIEW · cameras and lighting');sc.collection.children.link(views)
root=bpy.data.objects.new('BlackHole · orbital pivot',None);asset.objects.link(root);root.empty_display_size=.30
root['Model']='One contiguous violet annulus with inset magenta material band and one round dark sphere. No floating trim/ring.'
root['Calibration']='Radii from face-on panel: outside ~196px, orb ~116px, aperture ~132px, magenta ends ~151px. Profile ring tilt ≈22°.'
root['Scope']='Preview only. No export, no Roblox edits.'
def linear(c): return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
def mat(n,h,rough=.54,strength=0,metal=.0):
    m=bpy.data.materials.new(n);m.use_nodes=True
    c=[linear(int(h[i:i+2],16)/255) for i in (0,2,4)]+[1]
    m.diffuse_color=c
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=c;p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metal
    if strength:
        p.inputs['Emission Color'].default_value=c;p.inputs['Emission Strength'].default_value=strength
    return m
cd=[mat('Obsidian · carbon','211B30',.55,0,.06),mat('Obsidian · amethyst slate','282039',.56,0,.08),mat('Obsidian · near black','151121',.54)]
vio=[mat('Violet · surface A','6216D6',.52,.28,.09),mat('Violet · surface B','6517DC',.51,.28,.09),mat('Violet · surface C','6B1BE3',.48,.28,.09),
     mat('Violet · chamfer edge','7920EC',.45,.32,.08),mat('Violet · wall','38118B',.55,.20,.09),
     mat('Magenta · integrated top lip','B830FC',.51,.52,.03),mat('Magenta · inside return','7E1CB6',.55,.30,.03),
     mat('Violet · return/underside','3C1595',.57,.17,.06)]
def mesh(name,vs,fs,ms,mark):
    d=bpy.data.meshes.new(name);d.from_pydata(vs,[],fs);d.update()
    for m in ms:d.materials.append(m)
    for p,i in zip(d.polygons,mark):p.material_index=i
    bm=bmesh.new();bm.from_mesh(d);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges),name
    assert all(f.calc_area()>1e-8 for f in bm.faces)
    bm.to_mesh(d);bm.free()
    ob=bpy.data.objects.new(name,d);asset.objects.link(ob);ob.parent=root
    return ob
N=16; n=8
ringR=2.70
phase=math.tau/16*.04
# Closed bevel profile (radius, height), with broad violet face and a single thick inner magenta strip.
section=[(2.690,-.060),(2.690,.066),(2.642,.115),(2.579,.141),(2.068,.141),
         (2.057,.145),(1.855,.145),(1.811,.109),(1.802,.063),(1.802,-.061),
         (1.832,-.105),(1.864,-.118),(2.627,-.118),(2.672,-.101)]
vr=[(r*math.cos(phase+i*math.tau/N),r*math.sin(phase+i*math.tau/N),z) for r,z in section for i in range(N)]
fr=[]; mr=[]
for j in range(len(section)):
    k=(j+1)%len(section)
    for i in range(N):
        h=(i+1)%N
        fr.append((j*N+i,j*N+h,k*N+h,k*N+i))
        mr.append({0:4,1:3,2:3,3:(0,1,1,2,1,1,0,1,1,0,1,2,1,0,1,1)[i],4:3,5:5,6:5,7:6,8:6,9:6,10:6,11:7,12:7,13:4}[j])
ann=mesh('01 Orbital annulus · unified closed mesh',vr,fr,vio,mr)
ann.rotation_euler.y=math.radians(-22.4)
ann['Construction']='Integral lip is a material on the same watertight annulus, not a second part.'
ann['Sectors']=16
# Sphere profile read from the rounded face on and relatively flat pole caps seen in the profile.
# Closely spaced latitudes keep an honest round silhouette without typical UV-sphere microtriangles.
rad=1.570
sph=[(.450,-1.535),(.920,-1.325),(1.331,-.842),(1.563,-.388),(1.573,.365),(1.303,.821),(.921,1.300),(.430,1.520)]
orbVs=[(r*math.cos(math.tau*i/n+math.pi/8),r*math.sin(math.tau*i/n+math.pi/8),z) for r,z in sph for i in range(n)]
ofs=[tuple(range(n-1,-1,-1))]; oms=[2]
for j in range(len(sph)-1):
    for i in range(n):
        h=(i+1)%n
        ofs.append((j*n+i,j*n+h,(j+1)*n+h,(j+1)*n+i))
        oms.append((2 if j<2 else (1 if i in (4,5) and j>=4 else 0)))
ofs.append(tuple(range((len(sph)-1)*n,len(sph)*n)));oms.append(1)
orb=mesh('02 Rounded obsidian core · eight large facets',orbVs,ofs,cd,oms)
orb['Construction']='Closed core assembled into one mesh; exploded drawings are not part of final geometry.'
# ring and sphere do not touch — sphere lives in radius <= max distance among its vertices.
min_gap=min(math.hypot(v[0],v[1]) for v in vr) * math.cos(math.pi/N)-max(Vector(v).length for v in orbVs)
assert min_gap>.15,min_gap
# Neutral slate matches references; no emitting floor, particles or post bloom.
world=bpy.data.worlds.new('Slate studio background');sc.world=world;world.use_nodes=True
bg=world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.158,.198,.280,1);bg.inputs['Strength'].default_value=.24
sc.render.engine='CYCLES';sc.cycles.samples=20;sc.cycles.use_denoising=True;sc.cycles.max_bounces=6
sc.render.resolution_x=576;sc.render.resolution_y=432;sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.film_transparent=True
sc.view_settings.view_transform='Standard';sc.view_settings.look='None';sc.view_settings.exposure=-.34
def light(name,loc,power,col,w):
    d=bpy.data.lights.new(name,'AREA');d.shape='DISK';d.size=w;d.energy=power;d.color=col
    ob=bpy.data.objects.new(name,d);views.objects.link(ob);ob.location=loc;ob.rotation_euler=(-ob.location).to_track_quat('-Z','Y').to_euler()
light('LGT · reference key',(-3.6,-5.3,7),1210,(.82,.86,1),6.2)
light('LGT · soft violet fill',(4,-.3,4.6),280,(.75,.61,1),6.9)
light('LGT · rim',(0,6,5),310,(.75,.72,1),5.8)
for stem in ('blackhole-ortho','blackhole-A','blackhole-B'):
    im=bpy.data.images.load(str(src/(stem+'.png')),check_existing=True);im.pack()
nrm=ann.rotation_euler.to_matrix()@Vector((0,0,1))
def cam(name,direction,scale,pix=(288,216),up=None):
    f=Vector(direction).normalized();q=(-f).to_track_quat('-Z','Y')
    d=bpy.data.cameras.new(name);d.type='ORTHO';d.ortho_scale=scale
    o=bpy.data.objects.new(name,d);views.objects.link(o);o.rotation_euler=q.to_euler()
    if up is not None:
        c=Vector(up); right=c.cross(f).normalized();cup=f.cross(right).normalized()
        q=Matrix((right,cup,f)).transposed().to_quaternion();o.rotation_euler=q.to_euler()
    a=scale/576
    o.location=q@Vector(((288-pix[0])*a,(pix[1]-216)*a,0))+f*20
    return o
# face-on axis uses the annulus local X/Y orientation, rather than world Z-up.
fit=json.loads((out.parent/'v01'/'review'/'fit8.json').read_text())
def fitted(key):
    x=fit[key]
    return cam('CAM · aligned '+key,x['f'],x['scale'],x['pix'],x['up'])
hero=fitted('hero')
side=fitted('profile')
top=fitted('top')
rear=cam('CAM · opposite three quarter',(.045,.866,.495),7.20)
sc.camera=hero
bpy.context.view_layer.objects.active=ann;ann.select_set(True)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.shading.type='MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'BlackHole_Editable.blend'))
for file,o in [('hero',hero),('profile',side),('top',top),('rear-3quarter',rear)]:
    sc.camera=o;sc.render.filepath=str(out/(file+'.png'));bpy.ops.render.render(write_still=True)
verts=[(ob.matrix_world@v.co) for ob in (ann,orb) for v in ob.data.vertices]
audit={'ring_segments':16,'sphere_azimuth_segments':8,'ring_tilt_deg':22.4,'visible_continuous_rings':1,'analytical_min_gap':float(min_gap),
       'mesh_bounds_min':[min(v[i] for v in verts) for i in range(3)],'mesh_bounds_max':[max(v[i] for v in verts) for i in range(3)],
       'meshes':[],'reference_images':{},'scope':'No Roblox upload or Studio changes.'}
for ob in (ann,orb):
    ob.data.calc_loop_triangles()
    audit['meshes'].append({'name':ob.name,'triangles':len(ob.data.loop_triangles),'vertices':len(ob.data.vertices),'watertight':True})
for stem in ('blackhole-ortho','blackhole-A','blackhole-B'):
    p=src/(stem+'.png');audit['reference_images'][p.name]=hashlib.sha256(p.read_bytes()).hexdigest()
(out/'geometry.json').write_text(json.dumps(audit,indent=2),encoding='utf-8')
print(json.dumps(audit),flush=True)

