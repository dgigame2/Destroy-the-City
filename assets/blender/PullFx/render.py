"""blender -b --factory-startup --python render.py -- <clean|game> <tap|charge|release> <pasta> [quadros,separados,por,virgula]
Renderiza a 240 quadros por segundo de jogo: 1 a cada 4 = tempo real a 60 FPS; todos = 0,25x."""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pull_core as P, pull_mesh as M, stage
STATES = {"tap": (-0.10, 0.80), "charge": (0.0, 1.60), "release": (-0.30, 0.70)}  # segundos

if __name__ == "__main__":
    where, state, out = sys.argv[sys.argv.index("--") + 1:][:3]
    only = sys.argv[sys.argv.index("--") + 4:]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; hid = bpy.data.collections.new("Curvas"); sc.collection.children.link(hid)
    meshes = M.build(hid); hid.hide_render = True
    tornado = (stage.city if where == "game" else stage.studio)(sc)
    a, b = STATES[state]; objs = {}
    for i in ([int(x) for x in only[0].split(",")] if only else range(round((b - a) * 240))):
        t = a + i / 240
        ps = {"tap": lambda: P.tap(t, stage.R), "charge": lambda: P.charging(t, stage.R), "release": lambda: P.release(t, stage.R)}[state]()
        M.apply(objs, ps, sc.collection, meshes); stage.spin(tornado, t)
        sc.render.filepath = os.path.join(out, f"{where}_{state}_{i:04d}.jpg"); bpy.ops.render.render(write_still=True)
