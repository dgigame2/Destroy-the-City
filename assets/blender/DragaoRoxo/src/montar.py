"""blender -b --factory-startup --python montar.py -- <saida.blend> <pasta_renders> [vistas]"""
import bpy, sys, os, math, json
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import forma
CORES=dict(roxo=(176,58,207),rosa=(255,170,255),rosa_escuro=(206,128,218),roxo_escuro=(118,26,141),amarelo=(255,202,106),marfim=(252,236,206),
  pele=(255,130,214),olho=(40,9,102),iris=(44,190,195),branco=(255,255,255),brilho2=(150,150,225))
lin=lambda c:tuple(((x/255)/12.92 if x/255<=.04045 else ((x/255+.055)/1.055)**2.4) for x in c)
def materiais():
    M={}
    for n,c in CORES.items():
        m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*lin(c),1)
        b.inputs['Roughness'].default_value=.85; b.inputs['Specular IOR Level'].default_value=.15
        if n in('olho','iris','branco','brilho2'):
            b.inputs['Emission Color'].default_value=(*lin(c),1); b.inputs['Emission Strength'].default_value=.12
        m.diffuse_color=(*lin(c),1); M[n]=m
    return M
BASE=[]
def pecas(M,pose=None):
    import copy
    O=[]
    if not BASE: BASE.extend(forma.dragao())
    for P in copy.deepcopy(BASE):
        if pose: P.v=list(forma.posar(P.v,forma.pesos(P),forma.matrizes(json.load(open(forma.AQ+'/poses.json'))[pose])))
        me=bpy.data.meshes.new(P.nome); me.from_pydata([tuple(v) for v in P.v],[],P.f); cs=sorted(set(P.c))
        for c in cs: me.materials.append(M[c])
        for f,c in zip(me.polygons,P.c): f.material_index=cs.index(c)
        me.validate(); planos(me); o=bpy.data.objects.new(P.nome,me); o['osso']=P.osso; bpy.context.scene.collection.objects.link(o); O.append(o)
    return O
def camera(v,c):
    fw,r,u=forma.eixos(c); d=bpy.data.cameras.new('Cam_'+v); o=bpy.data.objects.new('Cam_'+v,d); bpy.context.scene.collection.objects.link(o)
    R=Matrix((r,u,-fw)).transposed().to_4x4(); o.matrix_world=Matrix.Translation(Vector(np.array([0,0,6.])-fw*c[2]))@R
    d.lens=36*100*c[3]*c[2]/1810; d.shift_x=-c[4]/1810; d.shift_y=c[5]/1810; d.clip_end=500; return o
def gpu(s):
    try:
        pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='OPTIX'; pr.get_devices()
        for d in pr.devices: d.use=d.type=='OPTIX'
        s.cycles.device='GPU'
    except Exception as e: print('sem GPU:',e)
def planos(me):
    """junta pares de triângulos quase coplanares da mesma cor: some a diagonal na sombra"""
    import bmesh,math
    b=bmesh.new(); b.from_mesh(me)
    bmesh.ops.join_triangles(b,faces=[f for f in b.faces if len(f.verts)==3],angle_face_threshold=math.radians(24),angle_shape_threshold=math.radians(75),cmp_materials=True,cmp_uvs=True)
    b.to_mesh(me); b.free()
    me.shade_smooth(); me.normals_split_custom_set([tuple(f.normal) for f in me.polygons for _ in f.loop_indices])   # normal única por face, vale também no GLB/FBX
def cena():
    s=bpy.context.scene; s.render.engine='CYCLES' if os.environ.get('FINAL') else 'BLENDER_EEVEE'; s.cycles.samples=48; gpu(s); s.cycles.use_denoising=True; s.cycles.max_bounces=3; s.eevee.taa_render_samples=8; s.render.resolution_x,s.render.resolution_y=724,543; s.render.film_transparent=True
    s.view_settings.view_transform='Standard'; s.render.use_persistent_data=True
    w=bpy.data.worlds.new('W'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.44
    luz('Sol',(-.25,-.55,1),2.15); luz('Topo',(0,0,1),.75); luz('Frente',(0,-1,.25),.35); bpy.data.objects['Frente'].data.use_shadow=False
def luz(n,de,f):
    l=bpy.data.lights.new(n,'SUN'); l.energy=f; l.angle=1.0; o=bpy.data.objects.new(n,l); o.rotation_euler=Vector(de).to_track_quat('Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o); return o
def render(cam,arq):
    s=bpy.context.scene; r=cam.matrix_world.to_3x3(); z=r.col[2]; h=Vector((z.x,z.y,0)); h=h.normalized() if h.length>.2 else Vector((0,-1,0)); d=h*.8+Vector((0,0,1.0))
    bpy.data.objects['Sol'].rotation_euler=d.to_track_quat('Z','Y').to_euler()
    s.camera=cam; s.render.filepath=arq; bpy.ops.render.render(write_still=True)
def limpar():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
EXTRA=dict(tras=[math.pi,.06,62,1.,0,0],tresq_tras=[math.radians(140),.2,62,1.,0,0],tresq_frente=[math.radians(35),.2,62,1.,0,0],topo=[0,1.35,62,1.,0,0])
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:]; limpar(); cena(); M=materiais()
    NOME=dict(F='frente',S='esq',Q='tresq',D='dir')
    cams={NOME[v]:(c,v) for v,c in forma.CAM.items()}|{k:(c,None) for k,c in EXTRA.items()}
    cams['frente_repouso']=(forma.CAM['F'],None); O=pecas(M); atual=None
    for n in (a[2].split(',') if len(a)>2 else sorted(cams,key=lambda k:str(cams[k][1]))):
        c,ps=cams[n]
        if ps!=atual:
            for o in O: bpy.data.objects.remove(o)
            O=pecas(M,ps); atual=ps
        render(camera(n,c),os.path.join(a[1],n+'.png'))
    if atual:
        for o in O: bpy.data.objects.remove(o)
        pecas(M)
    bpy.ops.wm.save_as_mainfile(filepath=a[0])
