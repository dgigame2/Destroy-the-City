# Rodado de dentro do rig.py quando JOGO=<pasta>: exporta o dragão no formato dos bonecos de Objetos (igual ao Shark):
# frente = +X, ossos sem giro no repouso (Bone.Transform usa os eixos do Blender) e movimento em tabela Luau.
J=os.environ['JOGO']; os.makedirs(J,exist_ok=True); G=.85/ESC; Rz=Matrix.Rotation(math.pi/2,3,'Z')
solta(); sc.frame_set(0)
P_=[Rz@v.co*G for v in ob.data.vertices]; lo=Vector([min(v[i] for v in P_) for i in range(3)]); hi=Vector([max(v[i] for v in P_) for i in range(3)]); ce=(lo+hi)/2
ob2=ob.copy(); ob2.data=ob.data.copy(); ob2.modifiers.clear(); ob2.parent=None; ob2.matrix_world=Matrix.Identity(4); sc.collection.objects.link(ob2)
nr=[Rz@Vector(n.vector) for n in ob.data.corner_normals]
for v,x in zip(ob2.data.vertices,P_): v.co=x-ce
ob2.data.normals_split_custom_set([tuple(n) for n in nr])
a2=bpy.data.armatures.new('Dragao'); r2=bpy.data.objects.new('Dragao',a2); sc.collection.objects.link(r2)
for o in bpy.data.objects: o.select_set(o==r2)
bpy.context.view_layer.objects.active=r2; bpy.ops.object.mode_set(mode='EDIT'); pos={}
for k,(pv,pa) in O.items():
    b=a2.edit_bones.new(k); pos[k]=Rz@Vector(tr(pv))*G-ce; b.head=pos[k]; b.tail=pos[k]+Vector((0,.6,0)); b.align_roll(Vector((0,0,1)))
    if pa: b.parent=a2.edit_bones[pa]
bpy.ops.object.mode_set(mode='OBJECT')
ob2.parent=r2; m=ob2.modifiers.new('Esqueleto','ARMATURE'); m.object=r2
ob2.name=ob2.data.name='DX_BabyDragon_corpo'
for o in bpy.data.objects: o.select_set(o in(ob2,r2))
bpy.ops.export_scene.gltf(filepath=J+'/Dragao.glb',use_selection=True,export_format='GLB',export_yup=True,export_animations=False,export_apply=False,export_skins=True)
nomes_=list(O); com_pos=['Root','Head','Wing.L','Wing.R']
def quadro(f,t,zero):
    d,L,c_=f(t); d=pernas(d,c_); s=[]; mm=Rz
    for k in nomes_:
        q=(mm@rot(d.get(k,(0,0,0)),k[:5]=='Wing.').to_3x3()@mm.transposed()).to_quaternion(); s+=[q.x,q.y,q.z,q.w]
    for k in com_pos:
        v=Vector(L.get(k,(0,0,0)))
        if k=='Root': v=v-Vector((0,0,zero))
        s+=list(mm@v*G)
    return [round(x*1000) for x in s]
fly=ANIM['Fly'][0]; clips=dict(Fly=(.8,True,[quadro(fly,i/12,2.2) for i in range(12)]),FireBreath=(1.35,False,[quadro(sopro,i/27,4.4*ESC) for i in range(28)]))
bo=Rz@Vector(tr(fogo.BOCA))*G-ce-pos['Head']; tam=hi-lo; n=lambda x:f'{x:.3f}'.rstrip('0').rstrip('.')
o=['--!strict','-- GERADO por assets/blender/DragaoRoxo/src/jogo.py (não editar à mão): movimento do Baby Dragon, por osso.','-- Cada quadro: x,y,z,w de cada osso (na ordem de Bones) e depois x,y,z de cada osso de Moved, tudo em milésimos.',
 'export type Clip = { Seconds: number, Loop: boolean, Frames: { { number } } }','-- stylua: ignore','return table.freeze({',
 '\tBones = { '+', '.join(f'"{k}"' for k in nomes_)+' },','\tMoved = { '+', '.join(f'"{k}"' for k in com_pos)+' },',
 f'\tMouth = {{ {n(bo.x)}, {n(bo.y)}, {n(bo.z)} }}, -- saída do fogo, a partir do osso Head',f'\tBreath = {{ Fire = 0.35, LoopFrom = 0.4, LoopTo = 0.85, End = 1.35 }}, -- segundos do sopro: sai o fogo, meio que se repete, fim','\tClips = {']
for k,(s,l,fr) in clips.items():
    o.append(f'\t\t{k} = {{ Seconds = {s:g}, Loop = {str(l).lower()}, Frames = {{'); o+=['\t\t\t{ '+', '.join(map(str,x))+' },' for x in fr]; o.append('\t\t} },')
o+=['\t} :: { [string]: Clip },','})','']; open(J+'/DragonMotion.luau','w',encoding='utf8',newline='\n').write('\n'.join(o))
import json; json.dump(dict(Unit=round(max(tam),3),Half=round(tam.z/2,3),Size=[round(tam.x,3),round(tam.z,3),round(tam.y,3)]),open(J+'/rig.json','w')); print('JOGO',[round(x,3) for x in tam],'boca',tuple(round(x,3) for x in bo),'tri',sum(len(p.vertices)-2 for p in ob2.data.polygons)); sys.exit(0)
