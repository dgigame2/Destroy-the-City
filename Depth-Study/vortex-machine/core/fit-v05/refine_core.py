from pathlib import Path
from math import exp
import bpy, bmesh, json

root = Path(bpy.data.filepath).parent.parent
out = root / "fit-v05"
out.mkdir(exist_ok=True)
center = 2.89

def rgb(hexcode):
    vals = [int(hexcode[i:i+2], 16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x <= 0.04045 else ((x+.055)/1.055)**2.4 for x in vals)

def update(mat, color, alpha, emission, roughness):
    mat.name += " [V05]"
    c = (*rgb(color), 1)
    mat.diffuse_color = (*c[:3], alpha)
    p = mat.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = c
    p.inputs["Alpha"].default_value = alpha
    p.inputs["Emission Color"].default_value = c
    p.inputs["Emission Strength"].default_value = emission
    p.inputs["Roughness"].default_value = roughness
    if alpha < 1:
        p.inputs["Metallic"].default_value = .035
        p.inputs["Specular IOR Level"].default_value = .25
        mat.surface_render_method = "DITHERED"

def core_span(dz):
    p = min(abs(dz)/1.02, 1)
    return 1 + (.103 + .042*exp(-((p-.50)/.22)**2))*(1-p**4)

units = {}
changed = set()
for ob in bpy.data.objects:
    if ob.type != "MESH" or not ob.name.startswith(("07.","08.","09.")):
        continue
    geo = ob.data
    for v in geo.vertices:
        dz = v.co.z - center
        if ob.name.startswith("08."):
            v.co.x *= 1.14
            v.co.y *= 1.14
            v.co.z = center + 1.10*dz
        else:
            span = core_span(dz)
            v.co.x *= span
            v.co.y *= span
    if ob.name.startswith("08."):
        presets = [("6FF2F7", 1, 1.42, .29), ("43DFF0", 1, 1.35, .31),
                   ("A7FDFF", 1, 1.53, .29), ("53E9F6", 1, 1.41, .30)]
    else:
        presets = [("6AE6EF", .30, .35, .36), ("79EBEF", .31, .37, .34),
                   ("5DDDE8", .28, .33, .39), ("8CF1F4", .32, .39, .34),
                   ("73E5EC", .39, .38, .37)]
        if ob.name.startswith("09.B"):
            presets = [presets[4],presets[2]]
    for mat, spec in zip(geo.materials, presets):
        if mat.as_pointer() not in changed:
            update(mat, *spec)
            changed.add(mat.as_pointer())
    geo.update()
    geo.calc_loop_triangles()
    bm = bmesh.new()
    bm.from_mesh(geo)
    assert all(e.is_manifold for e in bm.edges)
    assert all(p.area > 1e-8 for p in geo.polygons)
    bm.free()
    coords = [v.co for v in geo.vertices]
    units[ob.name] = {"tris":len(geo.loop_triangles), "bounds": [[min(v[i] for v in coords) for i in range(3)], [max(v[i] for v in coords) for i in range(3)]]}
assert len(units) == 4
scene = bpy.context.scene
scene.render.filepath = "//Core_Preview.png"
scene.cycles.samples=38
scene.render.resolution_percentage=75
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out / "Core.blend"))
(out / "Core_Fit_QA.json").write_text(json.dumps({"changed_meshes": units, "center_z": center, "unchanged_parts": ["05", "06", "10"], "all_changed_meshes_manifold": True}, ensure_ascii=False, indent=2),encoding="utf8")
bpy.ops.render.render(write_still=True)
