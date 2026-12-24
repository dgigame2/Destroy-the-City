---
name: roblox-animal-batch
description: Build batches of original stylized Roblox animals in Blender from a count and theme, species list or visual references. Use for a consistent collection of studded pets, wildlife or creatures with distinct silhouettes, editable models, idle loops and small icons.
---

# Model a collection of Roblox animals

Start with the user's brief or [try this example](PROMPT.txt). A number and a theme are enough. Honor a supplied list, visual references and requested outputs. Use the list length if no count is given. If the requested number conflicts with a fixed list, clarify which to follow. Only add rarities, habitats or gameplay categories if requested.

## 1. Sketch the lineup in a table

Create a working roster using [these sample rows](references/roster.csv) as a format. Assign stable IDs. Pick a body plan, a silhouette cue and a movement for each animal. Group by anatomy so you can reuse construction work. Compare close relatives before building. If two entries differ only by palette or a hat, change the proportions, appendages or pose until each reads in shadow.

Choose up to three contrasting animals from the actual list. Include the hardest body shape. These first builds count toward the total. For a collection of just birds, try a round chick, a long-legged wader and a broad-winged glider.

## 2. Make the first set look related

Use one shared set of Blender helpers for the eyes, palette roles, edge softness, stud spacing, lighting and camera. Record the values once in the project so later batches can load them. Use the user's references where provided. Otherwise start here.

- **Shape.** Block out chunky, softly faceted volumes with short limbs and a clear profile. On a compact mammal try a head about 1.4 times the torso width. Let anatomy override that ratio. Keep the corgi low and long with tall ears, stand the puffin upright with a wedge beak, and spread the crab wide with open claws.
- **Face.** Use dark glossy eyes with a colored lower rim, a large white glint and a small reflected dot. Keep the light direction fixed. Fit the eyes to the actual head surface and check them in profile. Give the muzzle or beak real depth.
- **Color and surface.** Choose a main coat, a lighter face or belly and one accent. Carry markings around the back. Start with roughly nine raised square studs across a typical head. Match that spacing on the body and broad panels. Leave pupils, mouth, gems and narrow trim smooth. Follow the [stud recipe](references/studs.md).
- **Motion.** Put pivots at the joints. Give each silhouette cue one readable action with a short windup and a softer return. Let the tips settle last. For a six-second loop at 24 fps, repeat frame 1 at 145 and play 1–144. Skip motion work for static requests.

## 3. Build once per body plan

Use a fresh workspace and a separate background Blender process. Copy the scripts into the workspace. [The build guide](references/build.md) explains the helpers, audit and renders. [Mochi](assets/three-quarter.png) is a runnable example of the technique. From the extracted skill folder, test it with a fresh output path if useful.

```bash
blender --background --factory-startup --python-exit-code 1 -P scripts/mochi.py -- --out builds/mochi-01
```

The example builds one moth. For the requested animals, write a builder for each body plan using the shared helpers. Feed it each row's proportions, custom shapes, pivots and movement. Replace the moth-specific checks with species checks. See [worked designs](references/design.md) for wing and tail construction. Reuse a quadruped's leg controls across mammals, for example, but give a hare long folded hind legs and a beaver a broad paddle tail.

Render the first set with the same camera angle, lighting and framing. Compare at 96 px with effects off. Cover the labels. Can you identify each animal from its outline? Do the eyes, colors and stud relief belong together? Fix shared problems in the helpers and individual ones in the species builder. Save the corrected images as references for every later batch.

## 4. Scale up and resume

Process a handful at a time, such as six per batch. Save each attempt in its own folder under the animal's ID. Record the current path and status in the working CSV. After each batch, add the icons to a labeled contact sheet and compare them with the first set and their nearest lookalikes. Recheck earlier animals if the shared style changes.

Check front, side, back, three-quarter and peak poses for gaps, floating eyes, stretched studs and clipping. Inspect the loop across the seam. Read the audit and record triangle counts. Mark a row complete only after its files exist and the visual checks pass. On resume, skip verified rows and retry missing or failed ones in fresh folders.

## 5. Deliver the collection

Match the requested count and unique IDs against the CSV, scenes, icons and contact sheet. Include editable builders and dependencies, textures, previews, checks and any failed IDs. If Blender is unavailable, hand over the builders and say which renders and checks remain unverified.

Keep work local. For requested FBX exports, use separate game copies, prepare the texture UVs and verify a reimport as described in the build guide. The Blender shader and rigid preview controls need separate testing in Studio. Do not upload or publish as part of this workflow.
