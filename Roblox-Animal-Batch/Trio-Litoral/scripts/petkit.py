"""Small offline toolkit for rigid, parented pets. Coordinates are rest-pose world positions."""
import bpy, bmesh, math, json, sys, argparse
from mathutils import Vector, Matrix
from pathlib import Path

def start(name):
    if not bpy.app.background or bpy.data.filepath or bpy.data.is_dirty:
        raise RuntimeError("Use a new background process with --factory-startup and no open file.")
    parser = argparse.ArgumentParser()
    parser.add_argument('--out', required=True)
    parser.add_argument('--budget', type=int, default=20000)
    parser.add_argument('--size', type=int, default=540)
    parser.add_argument('--skip-renders', action='store_true')
    args = parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    args.out = Path(args.out).resolve()
    args.out.mkdir(parents=True, exist_ok=False)
    if args.size<96 or args.budget<1: raise ValueError('Use --size >= 96 and positive --budget')
    scene = bpy.context.scene
    for o in list(scene.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    scene.name = name
    scene.frame_start,scene.frame_end,scene.render.fps = 1,144,24
    return args

def material(name, hexcolor, glow=0, metal=0, rough=.34):
    mat = bpy.data.materials.new('MAT_'+name)
    rgb = [x/255 for x in bytes.fromhex(hexcolor)]
    rgba = [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in rgb]+[1]
    mat.diffuse_color = rgba
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    for field, value in [('Base Color',rgba),('Metallic',metal),('Roughness',rough),
                         ('Emission Color',rgba),('Emission Strength',glow)]:
        shader.inputs[field].default_value = value
    return mat

def rest(o):
    return Vector(o['rest']) if o else Vector((0,0,0))

def control(name, xyz, parent=None):
    o = bpy.data.objects.new('CTRL_'+name,None)
    bpy.context.scene.collection.objects.link(o)
    o.empty_display_size = .07
    o['rest'] = list(xyz)
    o.parent = parent
    o.location = Vector(xyz)-rest(parent)
    return o

def pose(ctrl,frame,rot=(0,0,0),offset=(0,0,0)):
    ctrl.location = rest(ctrl)-rest(ctrl.parent)+Vector(offset)
    ctrl.rotation_euler = rot
    for channel in ('location','rotation_euler'):
        ctrl.keyframe_insert(channel,frame=frame)
    ctrl.animation_data.action.name = 'AN_'+ctrl.name[5:]

def part(o,parent,name,xyz,mat):
    o.name = 'SM_'+name
    o.data.name = o.name
    o.parent = parent
    o.location = Vector(xyz)-rest(parent)
    o.data.materials.append(mat)
    return o

def mass(parent,name,mat,xyz,radii,bevel=0,n=14):
    """Radii are half extents. Bevel switches from ellipsoid to soft box."""
    if bevel:
        bpy.ops.mesh.primitive_cube_add(size=2)
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=n,ring_count=max(5,n//2))
    o = bpy.context.object
    o.data.transform(Matrix.Diagonal((*radii,1)))
    if bevel:
        mod = o.modifiers.new('Edge','BEVEL')
        mod.width,mod.segments = bevel,4
        mod.harden_normals = True
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
    for f in o.data.polygons:
        f.use_smooth = True
    return part(o,parent,name,xyz,mat)

def mesh(parent,name,mat,vertices,faces):
    me=bpy.data.meshes.new(name)
    me.from_pydata([Vector(v)-rest(parent) for v in vertices],[],faces)
    bm=bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(me)
    bm.free()
    me.update()
    o=bpy.data.objects.new(name,me)
    bpy.context.scene.collection.objects.link(o)
    return part(o,parent,name,rest(parent),mat)

def plate(parent,name,mat,outline,y,depth):
    """Closed, beveled enamel panel. Trace a simple X/Z perimeter."""
    n=len(outline)
    verts=[(x,y+dy,z) for dy in (-depth/2,depth/2) for x,z in outline]
    faces=[tuple(range(n)),tuple(range(n,n*2))]
    for i in range(n):
        j=(i+1)%n
        faces.append((i,j,n+j,n+i))
    o=mesh(parent,name,mat,verts,faces)
    mod=o.modifiers.new('Enamel','BEVEL')
    mod.width=min(.022,depth*.22)
    mod.segments=2
    return o

def taper(parent,name,mat,path,n=8):
    """Sweep rings along a non-reversing 3D path of (x,y,z,radius) tuples."""
    centers=[Vector(p[:3]) for p in path]
    verts=[]
    axis=None
    for j,c in enumerate(centers):
        tangent=(centers[min(j+1,len(path)-1)]-centers[max(j-1,0)]).normalized()
        if not tangent.length or path[j][3]<=0:
            raise ValueError('Use distinct centers and a positive tip radius')
        if axis is None or abs(tangent.dot(axis))>.995:
            axis=tangent.orthogonal().normalized()
        axis=(axis-tangent*axis.dot(tangent)).normalized()
        side=tangent.cross(axis)
        for i in range(n):
            a=math.tau*i/n
            verts.append(c+path[j][3]*(axis*math.cos(a)+side*math.sin(a)))
    faces=[tuple(range(n)),tuple(range(len(verts)-n,len(verts)))]
    for j in range(len(path)-1):
        for i in range(n):
            a,b=n*j+i,n*j+(i+1)%n
            faces.append((a,b,b+n,a+n))
    return mesh(parent,name,mat,verts,faces)

def audit(scene,budget):
    scene.frame_set(1)
    objects=[o for o in scene.objects if o.type=='MESH']
    if not objects: raise ValueError('Empty pet')
    deps=bpy.context.evaluated_depsgraph_get()
    rows=[]
    bad=[]
    bounds={}
    for o in objects:
        ev=o.evaluated_get(deps)
        me=ev.to_mesh()
        try:
            me.calc_loop_triangles()
            bm=bmesh.new()
            bm.from_mesh(me)
            errors=sum(not e.is_manifold for e in bm.edges)
            if errors or not me.vertices or not o.parent or not me.materials or any(not v.link_edges for v in bm.verts):
                bad.append(o.name)
            bm.free()
            rows.append(dict(name=o.name,triangles=len(me.loop_triangles),open_or_nonmanifold=errors))
            bounds[o]=[Vector(v) for v in ev.bound_box]
        finally:
            ev.to_mesh_clear()
    samples=[]
    lo=[float('inf')]*3
    hi=[-float('inf')]*3
    for f in range(1,146):
        scene.frame_set(f)
        samples.append([v for o in objects for row in o.matrix_world for v in row])
        for o in objects:
            for corner in bounds[o]:
                pt=o.matrix_world@corner
                for i in range(3):
                    lo[i]=min(lo[i],pt[i])
                    hi[i]=max(hi[i],pt[i])
    delta=lambda a,b:max(abs(x-y) for x,y in zip(a,b))
    seam=delta(samples[0],samples[-1])
    motion=max(delta(samples[0],s) for s in samples)
    worst=max(delta(a,b) for a,b in zip(samples,samples[1:]))
    total=sum(x['triangles'] for x in rows)
    scene.frame_set(1)
    ok=not bad and seam<=.0001 and motion>.001 and total<=budget and all(math.isfinite(v) for row in samples for v in row)
    return dict(passed=ok,triangles=total,budget=budget,meshes=len(rows),materials=len({m.name for o in objects for m in o.data.materials if m}),
                invalid_parts=bad,loop_matrix_error=seam,max_motion=motion,largest_frame_step=worst,
                rigid_bounds=[lo,hi],parts=rows)

def finish(args,peak=85):
    sc=bpy.context.scene
    report=audit(sc,args.budget)
    (args.out/'audit.json').write_text(json.dumps(report,indent=2))
    print('AUDIT', {k:v for k,v in report.items() if k!='parts'},flush=True)
    if not report['passed']:
        raise RuntimeError('Inspect audit.json and repair the build.')
    lo,hi=map(Vector,report['rigid_bounds'])
    center=(lo+hi)*.5
    span=max(hi-lo)
    sc.render.engine='CYCLES'
    sc.render.use_stamp_filename=False
    sc.cycles.samples=5
    sc.cycles.use_denoising=True
    sc.cycles.max_bounces=3
    sc.render.resolution_x=sc.render.resolution_y=args.size
    sc.render.resolution_percentage=100
    sc.render.image_settings.file_format='PNG'
    sc.world.use_nodes=True
    sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(.038,.067,.114,1)
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    def aim(o,d):
        o.location=center+Vector(d)*span
        o.rotation_euler=(center-o.location).to_track_quat('-Z','Y').to_euler()
    for label,xyz,power,tint in [('Key',(-.9,-1.3,1.4),39,(1,.83,.74)),('Fill',(1,-1,.55),27,(.66,.84,1)),('Rim',(.3,.9,1),58,(.84,.78,1))]:
        bpy.ops.object.light_add(type='AREA')
        l=bpy.context.object
        l.name='LGT_'+label
        aim(l,xyz)
        l.data.energy=power*span**2
        l.data.size=span
        l.data.color=tint
    bpy.ops.object.camera_add()
    cam=sc.camera=bpy.context.object
    cam.name='CAM_Pet'
    cam.data.type='ORTHO'
    cam.data.ortho_scale=span*1.14
    aim(cam,(.61,-2,.39))
    sc.render.filepath='//frames/pet-'
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(args.out/'pet.blend'))
    if args.skip_renders: return
    views=[('front',1,(0,-2,.08)),('three-quarter',1,(1,-2,.36)),('side',1,(2,0,.12)),
           ('back',1,(0,2,.16)),('peak',peak,(.61,-2,.39)),('icon',1,(1.35,-2,.60))]
    for label,frame,d in views:
        sc.frame_set(frame)
        aim(cam,d)
        sc.render.film_transparent=(label=='icon')
        if label=='icon':
            q=cam.rotation_euler.to_quaternion().inverted()
            a=[q @ (o.matrix_world @ Vector(co) - center) for o in sc.objects if o.type=='MESH' for co in o.bound_box]
            span2=max(max(v[k] for v in a)-min(v[k] for v in a) for k in (0,1))
            dx,dy=[(max(v[k] for v in a)+min(v[k] for v in a))*.5 for k in (0,1)]
            cam.location+=q.inverted() @ Vector((dx,dy,0))
            cam.data.ortho_scale=span2*1.17
        sc.render.resolution_x=sc.render.resolution_y=96 if label=='icon' else args.size
        sc.render.filepath=str(args.out/(label+'.png'))
        bpy.ops.render.render(write_still=True)
