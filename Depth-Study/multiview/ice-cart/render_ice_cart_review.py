import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[-1]);S=bpy.context.scene
o=bpy.data.objects['05 Assembled cart']
D=Vector((-1.31,-1.75,1.37)).normalized();o.location=Vector((-.20,0,1.84))+D*10;o.rotation_euler=(-D).to_track_quat('-Z','Y').to_euler()
o.data.ortho_scale=6.16
S.world.node_tree.nodes['Background'].inputs[0].default_value=(.42,.46,.55,1)
S.world.node_tree.nodes['Background'].inputs[1].default_value=.75
bpy.data.lights['Soft key'].energy=420
bpy.data.lights['Fill'].energy=225
bpy.data.lights['Rim'].energy=265
S.view_settings.exposure=-.25
S.camera=o;S.render.filepath='//render-'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(p/'IceCreamStand.blend'))
for n,d in [('front','01 Front'),('side','02 Side'),('rear','03 Rear'),('top','04 Top'),('three-quarter','05 Assembled cart')]:
 S.camera=bpy.data.objects[d];S.render.filepath=str(p/(n+'.png'));bpy.ops.render.render(write_still=True)

