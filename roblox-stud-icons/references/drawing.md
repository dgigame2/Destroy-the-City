# How to draw a new subject

## Make the object read first

Sketch on 256 square units, y downward. Put the main mass around (128,124). Leave about 24 units along bounding edges for rotation, depth and the outline. A good silhouette remains specific in solid black. A basket has a handle and a taper. A backpack has a domed flap, buckle and low pocket. A soft fruit needs a stem and a dent. Use broad curves for organic masses, unequal hard facets for cut stones. Choose the angle that makes the shape familiar. Keep balanced objects upright. A small lean of 5–7 degrees suits many inventory icons. Keep terminal sprites upright and aligned to their pixel grid.

Look in scripts/collection.py for `fox` (face), `prism` (facets), `pack` (overlap), `holiday_fir` (tiered silhouette), `rocket` (rotation) or `elixir` (glass). Decide what changes for the new object before writing code. A compass might need a ring, one large split needle and two ticks. At HUD scale twelve markings turn into a dirty rim.

## Choose a construction

| Form | Reuse | Draw for the subject |
| --- | --- | --- |
| Inventory icon with raised details | [Raised faces](#raised-faces) and [five examples](raised.py) | Shallow underside, flat color regions and one or two lifted features |
| Flat symbol, paw or organic mass | `oval`, `rounded`, `a.part` and the common rim | Proportions, cutouts, overlapping pads or leaves |
| Block sprite with exposed edges | [Block extrusion](#block-extrusion) | Clockwise profile, leg gaps, eyes and a short edge reflection |
| Rigid object with a curved lid | `barrel_case(a)` in [chest.py](chest.py) | Hardware, contact shadow, material breaks and glint |
| Custom planar or curved volume | [Projected panels](#projected-panels) | Visible boundaries, shared fold lines and how much each row recedes |

Reuse a shell only when the physical form matches. For a new collection set the palette in the drawing functions, then save the grid at module scope, for example `PITCH = 38`. Inherit the standard 55% stud strength unless the user requests a different value. Set the camera angle once and pass it into both the collection entry and grid alignment.

## Code the drawing

Copy starter.py to the working project. Add a function taking an Art object per subject, then a dictionary entry mapping each lowercase hyphenated slug to (category, clockwise degrees, function). The renderer makes the ink silhouette behind all solids, applies the tilt once around center, and preserves registration across styles.

- `a.part(d, "leaf", depth=8, edge=True, lip=4)` adds a flat fill and lower-right shade. Use a closed path starting with absolute M and ending in Z. Depth 0 lets adjoining planes share an edge. Depth 4–9 adds a little thickness under an object. Set lip=0 for a flat plane, 2–4 for trim, 5–7 for a round mass. Do not add a bevel around each part.
- Edge controls the common silhouette. Set edge=False inside a larger object. Use `INK` on eyes. The overlay respects the dark ink and white glints.
- Start with the material and light direction. Omit glare on matte, fabric and pixel surfaces unless an edge needs a lighter local tone. For pixel art, use a short grid-aligned step on the lit rim. Keep every eye cell free of texture.
- On glossy materials, trace the lit contour. Use a curved taper on a dome or a wedge at a folded corner. Use `a.glare(x, y, angle, size)` only at a real junction where both arms can follow the edges of the same material. Check the full tip lengths against the silhouette. Avoid crossing onto screens, markings, faces, dark creases or unrelated parts. If the highlight looks like a floating star at 64 px, remove it or redraw it against the actual edge.
- Helpers from ink are `oval(cx,cy,rx,ry=None)`, `box(left,top,width,height,radius)`, `rounded(points,radius=6)`, `poly(points)` and `star(cx,cy,r,n=5,ratio=.55,angle=0)`. Use fillets of 6–12 on hard manufactured objects. Use curves or larger fillets on fabric and foliage. Use `a.orb(x,y,r,"ice")` for a two-tone bead inside a mass. `a.paint(d,fill,opacity)` paints an unclipped shape without outer ink.

### Flat color key

Use `a.tone(key,0)` for light, index 1 for body and index 2 for shade. Save the fourth tone for an occluded face. Pick two or three per material. Use named materials to preserve palette swaps. Keep the fixed navy for outer ink and facial features.

| Material | Light | Body | Shade |
| --- | --- | --- | --- |
| gold | #FFD41F | #FFC41D | #FFA727 |
| rose | #FF6180 | #F7375C | #D31E49 |
| pine | #39B742 | #009345 | #007231 |
| blue | #4DC9FF | #33A8FF | #3386FF |
| mint | #3EDBC2 | #11AEA8 | #118785 |
| steel | #6BB5D6 | #4AA6C6 | #307D91 |

See RAMPS in scripts/ink.py for honey, gum, grape, ice, leaf, cream, snow, night, wood and cocoa. Blend adjacent materials by carrying a fold or curved boundary across the join, stepping the shade on each side. Keep the contact narrow at the top and wide under the overhang. Inspect the smooth version first. A seam should read as a turn in the object with studs off.

## Repair from the proof

If the object is narrow and busy, broaden the contour and reduce ornament count. If it looks flat, separate the planes by value and increase the lower lip before adding gloss. If the pattern is too strong, reduce the overall relief and check that eyes use INK. If ink fills a gap, widen it beyond two 10-unit borders or use an intentional dark inset. If a tilted piece clips, pull in just the corner responsible or reduce the angle. Do not shrink the whole collection to rescue one tile.

For a project-local collection, run the renderer with its absolute path and --collection pointing to your file. It provides the ink import. Inspect each style in its own output folder. The exported SVG contains no font, linked image, raster texture or network asset. Use separate image elements in web galleries so definition IDs are scoped per file.

## Raised faces

Start with the [smooth row](raised.png). Check which edge reveals thickness and which details actually sit above the surface. Keep the largest color areas open. Work in 256 units.

1. Draw a broad closed silhouette. Give the lower edge 8–14 units of depth in a darker version of the local color. Shift it left by 0–9 units when the angle calls for it. Use one continuous outer ink border about 11 units wide. Leave enough room for the border after rotation.
2. Put a short colored edge under the lens, mushroom spots or map marker. About 3–6 units works well. Use `edge=False` for these pieces so the silhouette keeps the only heavy outline. Keep printed paths, facial features and markings flush. For soft creatures put most depth under the chin and behind the gills.
3. Follow the material with the highlight. A small oval picks up the curve of glass. A short arc catches the top edge of a glossy cap. A paper fold needs a narrow change in value. Check where the light touches and remove any stray white marks.
4. Check the unoutlined smooth version at 32 and 64 px. If the underside reads as a second object, shorten the offset. If the detail disappears, widen its face first. Reserve deep perspective for designs where a side or lid explains the object.

```python
# Solid face, colored underside and an optional inset rim on the front.
a.raised(cap, "#fb3057", "#a60b39", offset=(-9, 14), rim=("#ff849d", 4))
a.raised(oval(132, 77, 21, 16), "#f1fbff", "#b2d6ee", offset=(-2, 5), edge=False)
```

Use a closed filled path with `a.raised`. The offset is the displacement from the front to the back. Set the rim only where a narrow lit edge belongs. For broad soft shading use `a.part` instead. See [raised.py](raised.py) for complete drawings.

Use one 38-unit pitch at 55% strength for this set. Test both finishes on the same background. Use the automatic side row for curved shapes. For broad side panels with a specific vanishing angle, project the shared rows around the turn as in the camera and folded map. Calling `a.project` replaces the default grid, so cover the front as well as the sides. Keep eyes, glints and the route legible at thumbnail size.

### Studs on raised sides

Use `a.raised` for a colored underside and `a.part` for a shaded solid with depth. Both automatically stop the flat grid at the lip and fit a compressed row along the exposed side. This works on small raised details with `edge=False` too. A zero offset or zero depth leaves no wall. A copied shape drawn with `a.paint` alone has no depth information.

Keep the common grid origin, pitch and 55% strength. The renderer follows the front columns on a downward offset and the front rows on a sideways offset. Check the [curved edge examples](edges.png) at full size. Follow one column down to its matching short cap. Watch for flat rows spilling over, a smooth strip, or highlights outside the silhouette. At 32 px the thin row may blend into the side color. Judge the spacing on the 256 or 1024 px file.

Explicit `a.project` panels take over the geometry below them. Draw all manual panels including their sides, then add raised hardware on top. The hardware keeps automatic side wrapping. Use `a.extrude` for the straight walls of pixel shapes.

## Shallow depth

The edge paths of the whole object define a single rim. The renderer lights the upper-left edge and shades the lower right inside the ink in both finishes. Use edge=False for internal marks. Preserve the large areas of flat color. For overlap, put a short, darker shape directly under the projecting part, such as a buckle or lid. Keep the shadow close so it looks attached. Avoid tracing every material boundary.

Pixel sprites use authored steps. Give an exposed upper plane a strip of the lighter local color and use a darker step under the overhang. Keep the step a multiple of the sprite unit. Do not add soft shading to a pixel drawing.

## Block extrusion

For a solid block viewed head on, draw the front as a clockwise polygon with screen Y increasing downward. Use a darker side and a deeper underside. The helper builds both walls, returning the face path for a clipped shadow or thin warm edge. Keep the leftward offset smaller than the narrowest gap. A small radius softens only the tips. The silhouette includes the projecting walls in outlined and unoutlined exports.

```python
points = [(52, 48), (204, 48), (204, 194), (146, 194),
          (146, 150), (110, 150), (110, 194), (52, 194)]
face = a.extrude(points, "#e67c55", "#b34d2b", "#96391f",
                 offset=(-7, 11), radius=2, outline=11)
a.body.append(a.path(face, "none", .75, "#ffba98", 1.2))
a.paint("M53 49H94L56 52L53 80Z", "#fff")
```

The extrude helper carries one row of the same tile across the depth of each visible wall. The column positions on an underside follow the front columns. The vertical rows on a side follow the front rows. The front artwork covers the wall texture at the seam. Horizontal and vertical edges work best. Verify that a visible underside has a slanted, compressed stud and no second front-facing stamp. Use the same global strength and spacing throughout. Front keep-clear boxes do not suppress the wall texture.

Check all four finishes with `--styles all`. Look for a single continuous arc of tone across the front, clear features and separated feet in the unoutlined finish. For an upright block with soft square studs, leave pixel mode off. Use a single global `a.grid_offset = (3, 10)` to align the rows and `a.cap = .8` to shrink all the caps at once. Those settings are in final canvas coordinates. Reserve whole cells under eyes or at a clipped perimeter with `a.keep_clear.append(box(x, y, w, h))`. Never move a single stud.

## Projected panels

For a volume like [the domed chest](chest.py), paint all surfaces and their trim first. Place one projected texture panel over each physical face. Paint the clasp, lettering or glare last so they stay clear. The renderer shares one tile, lighting and pitch across the entire drawing. Each panel has a clip path, two points along the fold, and a vector for one row toward the next fold. Design these in the original drawing coordinates before rotation. Keep the first axis roughly horizontal for a front or lid and vertical for a side.

```python
a.align_grid((80, 103), (230, 80), ANGLE, inset=-3)
a.project(front_path, (80,103), (230,80), (0,29.6), design_pitch=29)
a.project(lower_lid_path, (76,73), (225,53), (4,30), design_pitch=29)
a.project(upper_lid_path, (64,46), (213,28), (15,25), design_pitch=29)
```

Reuse the same boundary at adjoining faces. On a barrel lid shorten the row vector and lean it more as the plane turns away. The design pitch stays fixed when experimenting with overall pitch. The renderer scales the vector with the global spacing. Use one cap size and check the join at both ends of the hinge. Avoid overlapping panels and tiny slivers along the silhouette.

Calling `a.project` replaces the flat layer for the entire drawing. Include every surface that needs studs. Leave hardware clear by painting it over the panels. The front mask and `keep_clear` affect only the default flat and extruded modes. Use `a.extrude` alone when the walls can be inferred from a front profile.

## Stud texture

Match the [stud close-up](stud.png). At 38-unit pitch the rounded base is about 26 units across. A 16-unit square face sits slightly above and right of center. Leave a broad translucent shoulder around it, a soft highlight along the top and right and a short inner shadow on the left and bottom. Use the same shape on every color without baking a material color into the tile. Use the built-in tile once and keep its lighting direction constant across all parts. The gallery strength slider adjusts this relief independently of the outer edge.

For flat or automatically extruded art, one square pattern covers the complete drawing. On a raised drawing it rotates around the canvas center with the face. Upright pixel sprites keep their grid. Panels and extrusions use their own projections. The drawing can lean, fold, turn or break into pieces. The rows keep the same angle, spacing, size, origin and lighting across the front. Real extruded edges project that same pattern into depth. Color changes under a translucent cap are intentional. Keep the silhouette crop at the edges. The shape of the artwork alone determines what fraction of a stud is visible.

Draw the smooth artwork once. Automatic side rows are composited behind their faces, so nearer features hide them. The renderer builds a coverage mask from the finished paint layers, keeps the navy outline, dark eyes and white glints clear, and applies the pattern once through the mask. Use the built-in shapes and hex colors. Leave out all individual stud coordinates, local density, per-face transforms and custom texture passes. Older collections can still call the former layout helpers, but local placement instructions have no effect.

Use `--pitch 38` to leave 9.5 px between centers on a 64 px icon. The default `--relief 55` applies to every stud together. For a pixel drawing, set `a.pixel = True` to use stepped edges and pass `--pitch 32` for 8 px spacing on a 64 px sprite. Both options apply to the complete drawing.

Check 32, 64 and 256 px. Follow a row across two materials, then follow a column across two disconnected parts. Neither should jump or change width. Confirm the textured SVG contains one pattern. Flat and automatically extruded drawings have a single full-canvas front layer. Explicit panels replace that layer with clipped groups. Raised sides and extrusions also carry clipped groups marked `data-studs="edge"` which reuse the same pattern. The smooth SVG contains neither. Check the [rendered examples](examples.png) for the lantern, compass and crate.

For an angled solid, sketch the shared corners of the lid and two walls. Draw the nearest face last. Use the palette to differentiate planes while the texture continues across the fold. See [planes.py](planes.py) or [compass.py](compass.py).

```sh
python3 scripts/draw.py --collection references/planes.py --png 64,256 --out /path/to/freight
```
