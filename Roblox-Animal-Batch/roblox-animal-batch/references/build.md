# Build and verification

Run the sample from the extracted skill directory. If Blender is missing from PATH, substitute the actual executable for `blender`. On macOS the usual application path is `/Applications/Blender.app/Contents/MacOS/Blender`. On Windows PowerShell, use the call operator before a quoted Blender executable. Keep all three Python files together. The scripts use Blender's bundled Python.

## Write a new pet

Copy the scripts folder to a scratch directory. Duplicate [mochi.py](../scripts/mochi.py) as the species builder. Preserve the import setup and call to `start`. Replace the body construction, materials, part names, animation and stud selection. Avoid leaving the example's six-object assertion in a different design. The scene uses Z up and faces negative Y. A unit is a design unit. Set the final game scale using a known reference.

| Helper in [petkit.py](../scripts/petkit.py) | How to use it |
| --- | --- |
| `start(name)` | Creates a new output directory and clears the default scene in a fresh headless process. Refuses a loaded or dirty scene and existing output folders. |
| `control(name, xyz, parent)` | Place each rigid pivot at the actual hinge in rest-world coordinates. Omit parent for the root. |
| `material(name, hexcolor, glow, metal, rough)` | Use six hex digits without a leading hash. Last three inputs are optional. |
| `mass(parent,name,mat,xyz,radii,bevel,n)` | Half extents in XYZ. Positive bevel makes a soft box. Zero makes an ellipsoid with n segments. |
| `plate(parent,name,mat,outline,y,depth)` | Trace a simple closed XZ shape in perimeter order, omitting a repeated endpoint. Use slightly different depths for inset panels to avoid flickering. |
| `taper(parent,name,mat,path,n)` | Sweep a closed section through XYZ and radius samples. Use positive radii and add points at bends. Use several pivots for a flexible tail. |
| `pose(control,frame,rot,offset)` | Rotation in radians and offset from local rest. Evaluate with phase `((frame-1) % 144) / 144` for frames 1 through 145. |
| `studs.finish(objects,args.out,pitch,strength)` | Apply the [stud finish](studs.md) once to selected surfaces before saving. |
| `finish(args,peak)` | Run the checks, save the editable scene and render six views. Set peak to the most informative action frame. |

The example uses rigid animated parent controls. Scene materials, world and lights are editable. Keep presentation geometry outside this helper's audit or add it after the pet checks. For a custom scene take care to update the saved camera too.

## Render and review

```bash
blender --background --factory-startup --python-exit-code 1 -P scripts/mochi.py -- --out builds/mochi-01 --budget 20000 --size 540
blender --background builds/mochi-01/pet.blend --python-exit-code 1 -o "//frames/pet-####" -F PNG -s 1 -e 144 -a
ffmpeg -n -framerate 24 -start_number 1 -i builds/mochi-01/frames/pet-%04d.png -frames:v 144 -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart builds/mochi-01/loop.mp4
```

Use an even render size for H.264. The second command renders beside the scene. The third needs FFmpeg with H.264 encoding. Without FFmpeg, deliver the frames and play the timeline in Blender. For a quick geometry check add `--skip-renders` to the first command. Run a full review before delivery.

Inspect `audit.json`. It checks evaluated mesh triangles at frame 1, edge manifoldness, loose vertices, missing parents or materials, finite transforms, presence of motion and the rigid mesh transform seam between 1 and 145. Bounds are conservative world boxes sampled over the animation. Inspect large steps near the blink before judging them. These tests do not certify skinning, texture baking, interpenetration, continuous velocity, draw calls or performance in Roblox.

If a check fails, keep the report. Repair the builder and run again with a new output folder. Reduce sphere segments and hidden bevels first for an over-budget design. For a loop pop, inspect frames 143, 144, 1 and 2 as well as 145. For detached pieces, recheck world rest coordinates against the parent pivot. For a visibly crowded silhouette, alter the actual geometry before changing lighting.

## Optional game copy

Preserve the source scene. Decide how parts will move in the target project. Plan a skeleton or a rigid assembly explicitly. Merge only pieces sharing motion and material. Preserve a pivot per motion group. Remove presentation lights and cameras from the export. Bake the intended surface treatment to game-compatible UVs. Verify scale, orientation, color, stud direction, movement and triangle counts on reimport. Report Studio verification separately if the user requested it and it was performed.
