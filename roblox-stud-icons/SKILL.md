---
name: roblox-stud-icons
description: Draws original, editable Roblox cartoon UI icons and packs in SVG, with and without studs. Use for a new icon subject, HUD or inventory symbols, matching a studded set, recolors, or batch PNG exports. Works offline with Python, without an image model.
---

# Draw Roblox stud icons

Treat this as a drawing job. A prompt for a new subject requires new paths, not a palette swap or a badge on a stock square. Render the actual files and look at them. Keep requested subject counts separate from variants.

## Fast review and final export

Use the same drawing, palette, tilt, outline, lighting, pitch and relief from first proof through delivery. Use **55% stud strength (45% transparency)** by default, including projected edges. Keep the pitch in the project collection as `PITCH`. Only set a different `RELIEF` if requested. Explicit command options override these. Keep the drawing code with the final files. For the updated three-quarter treasure chest use [chest.py](references/chest.py) with its saved settings. The bundled 48-icon collection keeps its original chest for compatibility.

1. Start with the closest construction in the [drawing guide](references/drawing.md#choose-a-construction). Reuse the geometry and lighting. Draw the silhouette, identifying details and reflection for this subject. During revisions name only the changed slugs. Keep earlier versions.
2. Use `--preview` while drawing. The default is one studded finish. Add `--styles smooth` for a silhouette check or `--styles stud,smooth` for the usual pair. Preview and full modes render each finish at 1024 px and downsample directly to each size. The 32 and 64 px samples in proof.png use the same pixels as the transparent PNGs. Check the 256 px file for texture and the SVG for seams. Compare to the reference and correct the biggest mismatch before expanding the batch.
3. Review the target finishes and use `--full --check-preview FOLDER` with the latest reviewed folder. Full mode defaults to four finishes at 32, 64, 256, 512 and 1024 px, plus SVGs, a proof, manifest and gallery. Set `--styles` to limit the set. Independent finishes render concurrently. The check compares every preview SVG and PNG in its manifest byte for byte. It covers only reviewed subjects and finishes. A mismatch stops delivery. Inspect the change, regenerate the proof, then retry in a fresh folder. Inspect remaining finishes, details at full size and the final sheet before sharing.

For the default inventory style, compare the [five sample pairs](references/raised.png) and copy [raised.py](references/raised.py) to the project as a starting point. The pair shows 55% studs above smooth.

From the skill directory, use fresh project paths. Replace the example collection with the working drawing.

```sh
python3 scripts/draw.py --collection references/raised.py --preview --styles stud,smooth --out /path/to/review
python3 scripts/draw.py --collection references/raised.py --full --check-preview /path/to/review --out /path/to/final
```

After changing the renderer, run `python3 scripts/check.py` to verify the paired exports, panel projection, thumbnail pixels and rejection of a changed relief setting. Keep `--preview`, `--full` and custom `--png` separate. Custom sizes keep their original master resolution. Use the exported PNG files for pixel comparisons. Browser downloads use a separate rasterizer.

## Finish selection

Draw each subject once. By default show both **Studs** (`stud/`) and **No studs** (`smooth/`) in a single run. Keep identical paths, colors, outline, glare, tilt, framing and filenames. The renderer switches off only the stud layer. Count this pair as one icon. Show both side by side and link each finish or include both folders in the delivered ZIP.

| Requested finish | Outlined (default) | Without outline |
| --- | --- | --- |
| Both or unspecified | `--styles stud,smooth` | `--styles bare,plain` |
| Studs only | `--styles stud` | `--styles bare` |
| No studs or smooth only | `--styles smooth` | `--styles plain` |

## Style lock

Use the illustrated HUD treatment by default. Fit a bold silhouette within a single #040435 contour, about 20 pixels at 512. Separate materials by touching flat color shapes. Use two or three related tones per material and soften the contour where the form turns. Place a reflection only when a lit surface explains its shape. Follow the rim or curve and keep it on one material. Leave matte subjects unpolished. For pixel art keep square corners, an upright grid and a stepped edge light or no glare. Keep creases free of dark outlines. For ordinary inventory icons, start with [raised faces](references/drawing.md#raised-faces). Keep the broad face nearly front-on. Show a thin darker band below it and lift just the details that sit on top. Use three-quarter views when the subject or reference needs distinct planes, such as a domed chest. Light from above left. Check the lower edge with the outline off. The stud has its own shallow bevel. Match the [stud detail](references/stud.png). Avoid extra bevels along internal seams and floating sparkles. Check [the complete original lineup](references/lineup.png) before inventing a new subject.

When the reference shows an upright block silhouette with a visible left side and underside, use [block extrusion](references/drawing.md#block-extrusion). Preserve any squeezed eyes, narrow gaps, and the single corner glint. A block silhouette may have rounded studs. Match the surface in the reference independently of the silhouette.

## Draw the surface before the texture

1. Compare the reference silhouette, angle, proportions, color breaks and the shape of the white reflection. Mark the features that identify the object at 32 px. Draw large masses first. Use two or three connected color shapes to turn a surface. Preserve negative spaces and isolate small features from the texture.
2. Look at the smooth silhouette. On a glossy subject, design the reflection for that particular rim or curvature. Do not stamp a generic sparkle. Compare against the reference again before texturing.
3. Use [one continuous stud grid](references/drawing.md#stud-texture) across the whole icon. The [rounded stud](references/stud.png) has a broad soft rim and a smaller square face with a short shadow on the left and bottom. Let the grid tilt with the drawing. Keep upright pixel sprites aligned to their grid. On tilted rigid forms use [projected panels](references/drawing.md#projected-panels) to follow visible faces. Keep the grid constant across the front and through changes in color and trim. Every visible raised side gets studs, including curved undersides and inset details. Use `a.raised` or `a.part` with depth for automatic wrapping. The renderer compresses one row into the exposed thickness and lines it up with the front. For manual panels, include the sides explicitly. Inspect the [edge close-ups](references/edges.png) and check your render with the outline off at 256 px or larger. The front grid should stop at the seam. The side should show distinct caps with a contact shadow. Never fit individual studs to a feature. See [paired examples](references/examples.png).
4. For a revision, compare against the last export on the same background at equal size. Check the biggest mismatch first. Keep the previous files until the new set passes visual review. Preserve the distinctive subject details, including any requested emblem.

## Start

1. Resolve the skill folder from this file. Run `python3 scripts/draw.py --list` from there to see the 48 bundled drawings. Windows can use `py -3`. Python 3.9+ alone writes SVG. For PNG and proofs add Pillow 10+ and the `rsvg-convert` executable (macOS Homebrew package `librsvg`, Debian/Ubuntu `librsvg2-bin`). Check local availability first. If unavailable, deliver SVG, preview in a local SVG viewer and report missing PNG verification.
2. Identify the silhouette, essential mark, intended display size and required variants. Infer these from the request when clear. For a quick draft use preview mode. Deliver transparent SVGs and full exports unless a different scope is specified. For an existing pack request read the relevant drawing functions in scripts/collection.py. For new work read [Drawing guide](references/drawing.md) and start a project-local Python file from [starter.py](references/starter.py). For angled solids, see [chest.py](references/chest.py) for wrapping and [planes.py](references/planes.py) for simpler planar color. For circular subjects see [compass.py](references/compass.py). Compare the [rendered examples](references/examples.png). Keep the installed skill unchanged.
3. For a batch, draw the most different three first. Compare their scale, stroke, texture and shadows on one sheet. Continue through the roster once they read consistently. Keep editable drawing code alongside the finished assets. Never import a third-party library of art into a shareable collection. Separate game-only licensed assets from independently drawn work.

## Run

From the skill directory, replace the sample paths with fresh absolute destinations in the project. Use a trusted local collection only, because Python executes it.

```sh
python3 scripts/draw.py fox pack tree --out /path/to/pilot --png 64,256
python3 scripts/draw.py --collection /path/to/my_drawings.py --styles all --png 64,256,512 --out /path/to/export
python3 scripts/draw.py parcel --swap rose=blue --swap gold=mint --pitch 36 --out /path/to/cool
```

Omit slugs for every drawing. `--styles stud,bare` gives studded with and without the navy outline. `smooth,plain` are their untextured equivalents. PNG runs include all requested finishes together in proof.png. The gallery’s **Stud strength** slider updates the preview and both downloads. Stud strength defaults to 55%. Use `--relief` for a requested override from 0 to 160. Use `--styles smooth` for clean SVGs without texture definitions. Use `--pitch` for the entire drawing. The default is 38 units and the range is 20–60. For a pixel sprite, set `a.pixel = True` and choose a single pitch such as 32 that aligns with the sprite grid. Specify swaps per invocation. For recolors of just one subject, select that slug and a new output folder. Each export has a CSV manifest, self-contained SVGs and an offline gallery.html. Open the gallery in a browser to compare 24–64 px sizes, swap backgrounds or download a single transparent PNG up to 1024 px, even without Pillow or librsvg. Use --png for supersampled batch exports.

## Inspect before delivery

- Open proof.png at actual pixels when rendering PNGs, otherwise inspect gallery.html. The proof shows 128, 64 and 32 px. At 32 identify the subject without reading the label. If unclear, enlarge its signature shape or simplify occlusion before adding detail. Temporarily hide any glare. If it reads as a separate symbol, crosses a seam or obscures a feature, reshape or remove it. Inspect the requested SVGs at full size for seams, floating marks and holes. For a pair, check that only the raised squares differ.
- Fix defects in paths, depth and spacing, then re-export into a fresh directory. A failed run can leave partial files. Include only complete runs. The renderer checks for blank or cropped PNGs. It cannot judge character, lighting or recognition.
- Show a contact sheet, distinct subject count, available styles, sizes, editable source and one repeatable command. State what was visually inspected, what was automated and any untested target. Keep local exports separate from game uploads.
