"""Malhas e texturas do tornado para o Roblox: export/*.glb (para o importador) e roblox/src/Dados.json (place de teste, sem upload).
Blender (x, y, z) -> Roblox (x, z, -y). Coordenadas normalizadas: pé na origem, topo da peça em 1."""
import sys, os, json, base64
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tornado import *

reset()
build()
band = shell('Nucleo', z0=.5, z1=1.0, rad=.8, seg=14, rings=4, mat=bpy.data.materials['Nucleo'])
out = {'Malhas': {}, 'Texturas': {}}
TEX = dict(Fundo='fundo', Aro='aro', Anel='rajada_a', Corda='rajada_a', Coroa='coroa', Vaso='vaso', Larga='rajada_b', Media='rajada_a', Gancho='rajada_a', Dentro='rajada_a', Saia='saia', Nucleo='nucleo', Assinatura='assinatura', Graveto='graveto', Torrao='torrao')
for nome, a, b in (('graveto', CONCEITO['graveto'], CONCEITO['graveto']), ('torrao', CONCEITO['torrao']['clara'], CONCEITO['torrao']['escura'])):
    im = bpy.data.images.new(nome + '.png', 32, 32)   # metade de cima clara, metade de baixo escura
    px = np.ones((32, 32, 4), np.float32)
    px[16:, :, :3], px[:16, :, :3] = np.array(a) / 255, np.array(b) / 255
    im.pixels.foreach_set(px.ravel())
    im.filepath_raw, im.file_format = f'{ROOT}/texturas/{nome}.png', 'PNG'
    im.save()   # sem salvar, a cópia sai preta
os.makedirs(f'{ROOT}/export', exist_ok=True)
for name, tx in TEX.items():
    me = band if name == 'Nucleo' else bpy.data.meshes[name]
    me.calc_loop_triangles()
    uv, vu = me.uv_layers[0].data if me.uv_layers else None, {}
    for l in me.loops:
        vu[l.vertex_index] = uv[l.index].uv if uv else (0, 0)
    V = [(v.co.x, v.co.z, -v.co.y) for v in me.vertices]
    lo, hi = np.min(V, 0), np.max(V, 0)
    out['Malhas'][name] = dict(Textura=tx, Centro=[round(float(x), 5) for x in (lo + hi) / 2], Tamanho=[round(float(x), 5) for x in hi - lo],
        V=[round(float(c), 5) for v in V for c in v], N=[round(float(c), 4) for v in me.vertices for c in (v.normal.x, v.normal.z, -v.normal.y)],
        U=[round(float(c), 4) for i in range(len(V)) for c in (vu[i][0], 1 - vu[i][1])], T=[i for t in me.loop_triangles for i in t.vertices])
    bpy.ops.object.select_all(action='DESELECT')
    o = obj('Peca_' + name, me)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=f'{ROOT}/export/Peca_{name}.glb', use_selection=True)
    print('RESULT', name, len(me.loop_triangles), 'tris')
for tx in set(TEX.values()) - {None}:
    im = bpy.data.images.get(tx + '.png') or bpy.data.images.load(f'{ROOT}/texturas/{tx}.png')
    im = im.copy()
    w, h = {'nucleo': (4, 32), 'assinatura': (32, 32), 'graveto': (32, 32), 'torrao': (32, 32)}.get(tx, (256, 128))
    im.scale(w, h)
    px = (np.clip(np.array(im.pixels[:]).reshape(h, w, 4)[::-1], 0, 1) * 255).astype(np.uint8)
    out['Texturas'][tx] = dict(L=w, A=h, Dados=base64.b64encode(px.tobytes()).decode())
tip = bpy.data.meshes['Aro'].vertices[-3].co
out['PontaAro'] = [round(float(c), 5) for c in (tip.x, tip.z, -tip.y)]
json.dump(out, open(f'{ROOT}/roblox/src/Dados.json', 'w'))
