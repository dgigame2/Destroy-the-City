"""Fase 3: seis jeitos de construir o funil, mesma câmera, luz e paleta.
blender -b -P p1_modelagem.py -- [M1 M2 ...]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tornado_lib import *

OUT = f'{ROOT}/renders/modelagem'
os.makedirs(OUT, exist_ok=True)
os.makedirs(f'{ROOT}/prototipos', exist_ok=True)
os.makedirs(f'{ROOT}/texturas', exist_ok=True)
which = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['M1', 'M2', 'M3', 'M4', 'M5', 'M6']


def tex(seed=1):
    return brush(f'{ROOT}/texturas/rajada_{seed}.png', PAL['light'], PAL['mid'], PAL['teal'], PAL['dark'], seed)


def one(o, s=1, phi=0, k=1):
    place(o, s, phi, k_r=k)
    return o


def M1():
    """Casca única com ruído diagonal nos vértices."""
    n = noise(256, 256, 6, 9, 3)
    f = lambda a, z: 1 + .22 * (n[int((a / tau + 1.1 * z) * 255) % 256, int(z * 200) % 256] - .5)
    one(obj('Casca', shell('Casca', rad=1, seg=64, rings=40, mat=material('A', tex()), fn=f)))


def M2():
    """Anéis empilhados."""
    m = material('A', tex())
    for i in range(11):
        z = .06 + .94 * (i / 10)
        bpy.ops.mesh.primitive_torus_add(major_radius=radius(z * H), minor_radius=.16 + .4 * z, major_segments=40, minor_segments=10, location=(0, 0, z * H))
        o = bpy.context.object
        o.data.materials.append(m)
        o.data.shade_smooth()
        o.rotation_euler = (.06 * sin(i * 2), .06 * cos(i * 3), 0)


def M3():
    """Tubos em hélice via Geometry Nodes (editável: voltas, raio, espessura)."""
    ng = bpy.data.node_groups.new('HeliceTubo', 'GeometryNodeTree')
    ng.interface.new_socket('Geometry', in_out='OUTPUT', socket_type='NodeSocketGeometry')
    for nm, t, d in (('Voltas', 'NodeSocketFloat', 2.4), ('Espessura', 'NodeSocketFloat', .42), ('Faixas', 'NodeSocketInt', 4)):
        ng.interface.new_socket(nm, in_out='INPUT', socket_type=t).default_value = d
    N, L = ng.nodes, ng.links
    gi, go = N.new('NodeGroupInput'), N.new('NodeGroupOutput')
    sp = N.new('GeometryNodeCurveSpiral')
    sp.inputs['Resolution'].default_value = 32
    sp.inputs['Start Radius'].default_value = .1
    sp.inputs['End Radius'].default_value = R
    sp.inputs['Height'].default_value = H
    circ = N.new('GeometryNodeCurvePrimitiveCircle')
    circ.inputs['Resolution'].default_value = 8
    c2m = N.new('GeometryNodeCurveToMesh')
    par, mp = N.new('GeometryNodeSplineParameter'), N.new('ShaderNodeMath')
    mp.operation = 'MULTIPLY'
    inst, pts, rot, cb = N.new('GeometryNodeInstanceOnPoints'), N.new('GeometryNodePoints'), N.new('ShaderNodeMath'), N.new('ShaderNodeCombineXYZ')
    rot.operation = 'DIVIDE'
    idx, mul = N.new('GeometryNodeInputIndex'), N.new('ShaderNodeMath')
    mul.operation = 'MULTIPLY'
    mul.inputs[1].default_value = tau
    sm = N.new('GeometryNodeSetMaterial')
    sm.inputs['Material'].default_value = material('A', color=PAL['mid'])
    L.new(gi.outputs['Voltas'], sp.inputs['Rotations'])
    L.new(gi.outputs['Espessura'], circ.inputs['Radius'])
    L.new(sp.outputs[0], c2m.inputs['Curve'])
    L.new(circ.outputs[0], c2m.inputs['Profile Curve'])
    L.new(par.outputs['Factor'], mp.inputs[0])
    mp.inputs[1].default_value = 1.2
    L.new(mp.outputs[0], c2m.inputs['Scale'])
    L.new(gi.outputs['Faixas'], pts.inputs['Count'])
    L.new(idx.outputs[0], mul.inputs[0])
    L.new(mul.outputs[0], rot.inputs[0])
    L.new(gi.outputs['Faixas'], rot.inputs[1])
    L.new(rot.outputs[0], cb.inputs['Z'])
    L.new(pts.outputs[0], inst.inputs['Points'])
    L.new(c2m.outputs[0], inst.inputs['Instance'])
    L.new(cb.outputs[0], inst.inputs['Rotation'])
    L.new(inst.outputs[0], sm.inputs[0])
    L.new(sm.outputs[0], go.inputs[0])
    o = obj('HeliceTubo', bpy.data.meshes.new('HeliceTubo'))
    o.modifiers.new('GN', 'NODES').node_group = ng


def M4():
    """Cascas translúcidas com textura de riscos (o clássico de shader: recorte por ruído)."""
    w = h = 512
    for i, (rad, cut) in enumerate(((.78, .3), (.95, .47), (1.12, .58))):
        n = .6 * noise(w, h, 5, 12, 20 + i) + .4 * noise(w, h, 9, 30, 30 + i)
        # cisalha a textura para os riscos seguirem a espiral
        sh = np.array([np.roll(n[y], int(-y * 1.15)) for y in range(h)])
        a = smooth(cut, cut + .1, sh)
        c = lin(PAL['mid']) + (lin(PAL['light']) - lin(PAL['mid'])) * smooth(cut, cut + .3, sh)[..., None]
        im = bpy.data.images.new(f'casca{i}', w, h, alpha=True)
        im.pixels.foreach_set(np.dstack([np.sqrt(c), a]).astype(np.float32).ravel())
        im.pack()
        m = material(f'casca{i}', im)
        nt = m.node_tree
        t = next(n for n in nt.nodes if n.type == 'TEX_IMAGE')
        nt.links.new(t.outputs['Alpha'], nt.nodes['Principled BSDF'].inputs['Alpha'])
        one(obj(f'Casca{i}', shell(f'Casca{i}', rad=rad, mat=m)))


def body(objs):
    """objs: (malha, quantidade, s0, s1, raio) repartidas em ln(s)."""
    n = 0
    for me, count, s0, s1, k, ph in objs:
        for i in range(count):
            s = exp(log(s0) + (log(s1) - log(s0)) * (i + .5) / count)
            one(obj(f'{me.name}_{i}', me), s, K * log(s) + i * 2.399 + ph, k)
            n += 1
    return n


def M5():
    """Fitas largas de largura constante coladas no funil (sem afilar)."""
    a = material('A', tex())
    me = gust('Fita', lo=.3, width=.3, bulge=.0, lift=.0, mat=a, seg=48)
    # tira o afilamento: largura constante
    one(obj('Nucleo', shell('Nucleo', rad=.9, mat=material('N', color=PAL['dark']))))
    for i in range(12):
        s = exp(log(.12) + (log(1.0) - log(.12)) * (i + .5) / 12)
        th = np.linspace(0, 1, 40)
        vs = [(exp(P * (log(.4) * (1 - u) + v * .16)) * cos(K * log(.4) * (1 - u)), exp(P * (log(.4) * (1 - u) + v * .16)) * sin(K * log(.4) * (1 - u)),
               exp(log(.4) * (1 - u) + v * .16)) for u in th for v in (-.5, .5)]
        m2 = mesh(f'Fita{i}', vs, grid_faces(40, 2, flip=True), [(u, v) for u in th for v in (0, 1)], a)
        one(obj(f'Fita{i}', m2), s * .93, K * log(s) + i * 2.399)
    bpy.data.meshes.remove(me)


def M6():
    """Rajadas afiladas sobrepostas + núcleo escuro + ganchos soltos (o método candidato)."""
    a, b = material('A', tex(1)), material('B', tex(7))
    one(obj('Nucleo', shell('Nucleo', rad=.86, mat=material('N', color=PAL['dark']))))
    larga = gust('Larga', lo=.5, width=.34, bulge=.07, lift=.09, mat=a, wob=.5, seed=1)
    media = gust('Media', lo=.55, width=.2, bulge=.07, lift=.1, mat=b, wob=.6, seed=2)
    gancho = gust('Gancho', lo=.72, width=.075, bulge=.05, lift=.0, mat=a, wob=.3, seed=3, head=.6)
    body([(larga, 11, .13, 1.06, 1.0, 0), (media, 9, .16, 1.1, 1.07, 1.3), (gancho, 7, .25, 1.08, 1.32, 2.1)])


for name in which:
    reset()
    ground((128, 132, 136))
    globals()[name]()
    n = tris()
    for v in ('front', 'game'):
        still(f'{OUT}/{name}_{v}.png', v, 480)
    bpy.ops.wm.save_as_mainfile(filepath=f'{ROOT}/prototipos/{name}.blend', compress=True)
    print('RESULT', name, 'tris', n, 'objs', len([o for o in bpy.context.scene.objects if o.type == 'MESH']) - 1)
