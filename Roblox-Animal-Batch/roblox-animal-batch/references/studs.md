# Studded surface

The original tile is a rounded square with a flat top and a shallow beveled lip. [Height](../assets/StudHeight.png) and [tangent normal](../assets/StudNormal.png) are seamless 128 px tiles. Use either as non-color data. The height tile drives the Blender example. The normal tile is a separate option for a UV workflow.

1. Start with about nine repeats across the head. Set pitch to head width divided by nine. Match that physical spacing on wing insets, large tail panels and the torso. Increase pitch if the pattern shimmers. Reduce strength when it distracts from the expression.
2. Give each target its own mesh data, an applied scale and a single Principled material. Call the function once with only broad surfaces, before the audit. It duplicates the materials, applies object-space box projection, and packs the height tile. The smooth pieces can share the original materials.

```python
import studs
studs.finish([head_shell, torso, left_panel, right_panel], args.out,
             pitch=0.225, strength=0.74)
```

3. Keep the eyes, mouth, jewels, narrow borders and paws smooth. When a head has inset facial markings, separate the smooth pieces or mask the relief. Inspect side transitions, compression around rounded corners and both wing poses. Compare [the back](../assets/back.png) and [the 96 px icon](../assets/icon.png).
4. The shader adds no mesh triangles. Its Blender nodes do not transfer directly to a game mesh. For a game copy, apply scale, unwrap at consistent density and orient the rows. Either tile the normal on compatible UVs or bake the full detail to a unique UV layout. Avoid stacking both methods. Inspect under a moving light and on a moving pet. A reversed green channel or mismatched tangents can turn bumps into dents.

If using a single mesh with multiple slots, select the intended material faces separately or use a mask. The starter helper edits one active slot per mesh. For bending or skinned surfaces use UV-based mapping so the pattern follows the skin.
