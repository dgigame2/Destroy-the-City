# Exporta os 16 blocos num arquivo só (1 upload = 1 asset). Posições relativas preservadas; o script de
# inserção (inserir_no_studio.luau) põe cada MeshPart no Center do manifest de qualquer jeito.
import bpy, os
HERE = os.path.dirname(bpy.data.filepath)
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects:
    if o.name.startswith("ChaoUnico_"):
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
out = os.path.join(HERE, "export")
bpy.ops.export_scene.fbx(filepath=os.path.join(out, "ChaoUnico_tudo.fbx"), use_selection=True, object_types={'MESH'},
    axis_forward='-Z', axis_up='Y', apply_unit_scale=True, bake_space_transform=True, path_mode='COPY',
    embed_textures=True, colors_type='SRGB', mesh_smooth_type='FACE')
bpy.ops.export_scene.gltf(filepath=os.path.join(out, "ChaoUnico_tudo.glb"), use_selection=True, export_format='GLB',
    export_yup=True, export_vertex_color='ACTIVE')
print("tudo OK")
