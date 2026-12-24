import bpy,bmesh,math,json,sys
from pathlib import Path
from mathutils import Vector,Matrix
out=Path(sys.argv[-1]);out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
S.unit_settings.system='NONE'
parts=bpy.data.collections.new('IceCreamStand');S.collection.children.link(parts)
studio=bpy.data.collections.new('Review cameras and light');S.collection.children.link(studio)
def cv(h):
 q=[int(h[i:i+2],16)/255 for i in (0,2,4)]
 return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in q)
def mat(n,h,r=.46):
 a=bpy.data.materials.new(n);a.diffuse_color=(*cv(h),1);a.use_nodes=True
 q=a.node_tree.nodes.get('Principled BSDF')
 q.inputs['Base Color'].default_value=a.diffuse_color
 q.inputs['Roughness'].default_value=r
 return a
cart=mat('01 Rose cart','DB6D90')
under=mat('02 Deep rose underside','AA4666')
deck=mat('03 Mint tray face','56C4CB')
side=mat('04 Teal tray walls','40ACBA')
deep=mat('05 Shade under tray','2B8095')
custard=mat('06 Pale cream scallops','F6E5C0')
custardEdge=mat('07 Baked cream edging','D7BD90')
tire=mat('08 Graphite rubber','30384A')
should=mat('09 Tire shoulder','414B5E')
steel=mat('10 Steel hub and grip','B7BBC1',.34)
steelshade=mat('11 Dark zinc hub center','89929C')
waffle=mat('12 Apricot wafer','DD9E4A')
rib=mat('13 Golden waffle ribs','EAB561')
rim=mat('14 Waffle rim highlight','F1B85C')
pink=[mat('Scoop '+str(i),x,.42) for i,x in enumerate(['C86086','DC759B','EE87AC','F28FB2','F49BB9','F7A6BF'])]
def link(x,c=parts):
 c.objects.link(x)
 for z in list(x.users_collection):
  if z!=c:z.objects.unlink(x)
def bevel(o,x,segments=1):
 if x:
  m=o.modifiers.new('Soft bevel','BEVEL');m.width=x;m.segments=segments
 return o
def mesh(n,vs,fs,mats,slots=None):
 me=bpy.data.meshes.new(n);me.from_pydata(vs,[],fs);me.update()
 for a in mats:me.materials.append(a)
 if slots:
  for f,i in zip(me.polygons,slots):f.material_index=i
 b=bmesh.new();b.from_mesh(me);bmesh.ops.recalc_face_normals(b,faces=list(b.faces));b.to_mesh(me);b.free()
 o=bpy.data.objects.new(n,me);parts.objects.link(o);return o
def box(n,m,p,size,w):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.name=n;o.data.name=n
 for v in o.data.vertices:
  for j in range(3):v.co[j]*=size[j]
 o.data.materials.append(m);link(o)
 return bevel(o,w)
def loft(n,rings,mats,bands=None,cap=(0,0),edge=0):
 N=len(rings[0]); fs=[tuple(range(N)),tuple(range(N*(len(rings)-1),N*len(rings)))]; slot=list(cap)
 for a in range(len(rings)-1):
  for k in range(N):
   u=(k+1)%N;fs.append((a*N+k,a*N+u,(a+1)*N+u,(a+1)*N+k))
   x=(bands[a] if bands else 0)
   slot.append(x[k] if isinstance(x,list) else x)
 return bevel(mesh(n,sum((list(x) for x in rings),[]),fs,mats,slot),edge)
def prism(n,m,coords,d,edge=0):
 return loft(n,[coords,[tuple(Vector(v)+Vector(d)) for v in coords]],m,edge=edge)
def octrect(x,y,z,k=.13):
 return [(-x+k,-y,z),(x-k,-y,z),(x,-y+k,z),(x,y-k,z),(x-k,y,z),(-x+k,y,z),(-x,y-k,z),(-x,-y+k,z)]
# Measured top x 713–1012 and y 541–751; side tray z 1.45–1.95.
loft('Tray / bevelled turquoise lid',[
 octrect(1.425,.991,1.445,.104),octrect(1.494,1.054,1.521,.113),
 octrect(1.494,1.054,1.827,.113),octrect(1.412,.974,1.949,.108)],[deep,side,deck],[0,1,2],(0,2))
# Closed assembled cart. The cream is mounted directly below the tray, no plugged gaps.
loft('Cart body / robust pink shell',[
 octrect(1.288,.854,.510,.068),octrect(1.368,.923,.581,.068),
 octrect(1.372,.925,1.450,.068),octrect(1.304,.874,1.526,.063)],[cart,under],[1,0,0],(1,0))
box('Center axle cradle',tire,(0,0,.452),(2.56,1.80,.17),.052)
def cut_profile(u0,u1,count,z_top,z_shoulder,z_low):
 s=(u1-u0)/count
 rr=[(u0,z_top),(u1,z_top),(u1,z_shoulder)]
 for i in sorted(range(count),reverse=True):
  a=u0+i*s
  rr+= [(a+.74*s,z_low),(a+.27*s,z_low),(a+.03*s,z_shoulder)]
 return rr
for a in (-1,1):
 q=cut_profile(-1.251,1.264,5,1.462,1.267,1.123)
 prism('Cream fluted apron side '+str(a),[custard],[(x,a*.921,z) for x,z in q],(0,a*.061,0),.015)
q=cut_profile(-.797,.798,3,1.461,1.247,1.106)
prism('Cream fluted apron rear',[custard],[(-1.335,y,z) for y,z in q],(-.060,0,0),.017)
# Four physically joined wheel units and two axle rods. Wheels are octagonal as sourced.
def rotor(n,m,x,y,z,r,depth,N=8,edge=0):
 def ring(k):
  return [(x+r*math.sin(i*math.tau/N),y+k,z+r*math.cos(i*math.tau/N)) for i in range(N)]
 return loft(n,[ring(-depth/2),ring(depth/2)],[m],edge=edge)
for xi in (-.842,.863):
 rotor('Axle through carriage',steelshade,xi,0,.464,.073,2.247,8,.006)
 for sy in (-1,1):
  cenY=sy*1.060
  V=[]
  for w,r0 in [(-.184,.340),(-.139,.443),(-.065,.468),(.103,.468),(.172,.421),(.186,.355),(.191,.310)]:
   V.append([(xi+r0*math.sin(i*math.tau/8),cenY+sy*w,.468+r0*math.cos(i*math.tau/8)) for i in range(8)])
  loft('Rubber wheel '+str(xi)+':'+str(sy),V,[tire,should],[0,0,0,1,1,0],(0,0))
  # Inset rim and center cap. Rear faces overlap tire, so no floating discs.
  rotor('Eight sided steel wheel rim',steel,xi,sy*1.252,.468,.275,.054,8,.023)
  rotor('Inset wheel center caps',steelshade,xi,sy*1.293,.468,.123,.037,8,.015)
# Brushed U handle. A rear crossbar and two welded, bent side grips.
box('Push grip / transverse U',steel,(-1.898,0,2.231),(.186,1.397,.239),.043)
profile=[(-1.966,2.348),(-1.406,2.348),(-.996,1.908),(-1.20,1.876),(-1.514,2.099),(-1.966,2.099)]
for a in (-1,1):
 prism('Push grip / bent mount '+str(a),[steel],[(x,.526*a,z) for x,z in profile],(0,a*.197,0),.035)
# Wafer is a tapered cup from the exploded reference, seated into the lid.
def ring(cx,cy,z,rx,ry,N,phase=0,ratio=None):
 return [(cx+rx*math.cos(phase+i*math.tau/N)*(ratio[i] if ratio else 1.),
          cy+ry*math.sin(phase+i*math.tau/N)*(ratio[i] if ratio else 1.),z) for i in range(N)]
cx=.032;N=12
levels=[(1.879,.345),(2.048,.386),(2.387,.500),(2.486,.521),(2.512,.561),(2.623,.561),(2.674,.518)]
loft('Cream cone / faceted wafer cup',[ring(cx,0,z,r,r,N,math.pi/N) for z,r in levels],
 [waffle,waffle,rim],[0,0,0,2,2,2],(0,2))
# Apply tactile relief from the molded waffle lattice, only 2 levels to read at orbit size.
for z,r0 in [(2.110,.417),(2.354,.496)]:
 loft('Raised wafer horizontal seam',[
  ring(cx,0,z-.037,r0-.024,r0-.024,N,math.pi/N), ring(cx,0,z-.025,r0+.012,r0+.012,N,math.pi/N),
  ring(cx,0,z+.023,r0+.012,r0+.012,N,math.pi/N), ring(cx,0,z+.034,r0-.009,r0-.009,N,math.pi/N)],
  [rib])
for j in range(N):
 t=math.pi/N+j*math.tau/N
 D=Vector((math.cos(t),math.sin(t),0));T=Vector((-math.sin(t),math.cos(t),0))
 def corner(z,r,w,h):
  P=Vector((cx,0,z))+D*r
  return [tuple(P+i*T*w+k*D*h) for i,k in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 loft('Raised cone spoke '+str(j+1),[corner(1.897,.353,.022,.017),corner(2.455,.524,.029,.019)],[rib],edge=.012)
# Single pink scoop with a chunky soft-voxel footprint, tuned against front, side and top.
R=[1.000,.963,1.020,.981,1.019,.991,.970,1.015,.984,1.023,.976,1.006]
K=[
 (2.560,.602,.600),(2.622,.692,.657),(2.789,.791,.732),
 (2.931,.783,.731),(3.094,.721,.672),(3.174,.675,.628),
 (3.424,.537,.509),(3.585,.309,.309),(3.665,.091,.111)]
cps=[
 [0]*12,[0,0,1,1,1,0,0,1,1,1,0,0],[1,2,2,2,1,1,1,2,1,2,1,1],
 [2,3,2,2,2,2,2,3,2,2,2,2],[3,3,3,3,3,3,3,3,3,3,3,3],
 [3,4,4,3,4,3,4,3,4,4,3,4],[4,4,5,4,4,4,4,4,5,4,4,4],[5,5,5,5,5,5,5,4,5,5,5,5]]
loft('Strawberry scoop / chunky faceted crown',[ring(cx,0,z,rx,ry,12,math.pi/12,R) for z,rx,ry in K],pink,cps,(0,5))
# Local axes: Blender +X is the front; Z is up. Review registered at 100px / unit.
def camera(n,c,d,scale,up=None):
 data=bpy.data.cameras.new(n);o=bpy.data.objects.new(n,data);studio.objects.link(o)
 z=Vector(d).normalized();o.location=Vector(c)+z*10
 if up:
  y=Vector(up);x=y.cross(z);o.rotation_euler=Matrix((x,y,z)).transposed().to_quaternion().to_euler()
 else:o.rotation_euler=(-z).to_track_quat('-Z','Y').to_euler()
 data.type='ORTHO';data.ortho_scale=scale;return o
cams={
 'front':camera('01 Front',(0,0,1.92),(1,0,0),5.76),
 'side':camera('02 Side',(.02,0,1.92),(0,-1,0),5.76),
 'rear':camera('03 Rear',(0,0,1.90),(-1,0,0),5.76),
 'top':camera('04 Top',(.02,-.02,0),(0,0,1),5.76,(0,1,0)),
 'three-quarter':camera('05 Assembled cart',(-.25,0,1.69),(-1.28,-1.68,1.12),5.32),
}
S.world=bpy.data.worlds.new('Neutral studio');S.world.use_nodes=True
B=S.world.node_tree.nodes.get('Background');B.inputs[0].default_value=(.35,.435,.60,1);B.inputs[1].default_value=.65
def lamp(n,d,E,size,c=(1,1,1)):
 D=bpy.data.lights.new(n,'AREA');D.energy=E;D.shape='DISK';D.size=size;D.color=c
 o=bpy.data.objects.new(n,D);studio.objects.link(o);o.location=Vector((0,0,1.7))+Vector(d)
 o.rotation_euler=(-Vector(d)).to_track_quat('-Z','Y').to_euler()
lamp('Soft key',(-3,-4,5),600,4.5,(1,.91,.84));lamp('Fill',(4,-1,2.5),280,5,(.85,.91,1))
lamp('Rim',(2,4,5),380,5)
S.render.engine='CYCLES';S.cycles.samples=14;S.cycles.use_denoising=True
S.render.resolution_x=576;S.render.resolution_y=432;S.render.resolution_percentage=100
S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA';S.render.film_transparent=True
S.view_settings.view_transform='Standard';S.view_settings.exposure=-.17
S.camera=cams['three-quarter'];S.render.filepath='//render-'
for o in bpy.context.selected_objects:o.select_set(False)
for ws in bpy.data.workspaces:
 for sc in ws.screens:
  for a in sc.areas:
   if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'IceCreamStand.blend'))
for n,cam in cams.items():
 S.camera=cam;S.render.filepath=str(out/(n+'.png'));bpy.ops.render.render(write_still=True)
tri=0;bad=[]
dg=bpy.context.evaluated_depsgraph_get()
for o in parts.objects:
 v=o.evaluated_get(dg);m=v.to_mesh();m.calc_loop_triangles();tri+=len(m.loop_triangles)
 b=bmesh.new();b.from_mesh(m);er=sum(not e.is_manifold for e in b.edges);b.free();v.to_mesh_clear()
 if er:bad.append((o.name,er))
(out/'mesh-audit.json').write_text(json.dumps({'key':'IceCreamStand','facesForward':'+X','editableParts':len(parts.objects),'triangles':tri,'nonManifoldEdges':bad,'wheelCount':4,'pivotContract':'Ground centered; re-centered when exporting to Roblox.'},indent=2),encoding='utf-8')

