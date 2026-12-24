# Caixas: prompt para o ChatGPT (folhas de modelo + efeitos)

Anexe junto `assets/ui/crates/Neighborhood.png`, `PublicWorks.png` e `Airport.png` como referência de estilo.
Cole tudo que está no bloco abaixo.

```text
You are the concept artist for a Roblox game called Disaster Evolution (the player is a tornado that destroys a city).
I need reference sheets for every loot crate in the game. A 3D artist will model them in Blender from your sheets,
so shapes must be clear, consistent and buildable. The attached images are our current crate icons: keep that style
and improve the quality.

DELIVERABLES: 13 separate images, in this order. Generate image 1, then immediately continue with 2, 3 and so on.
If you can only make one image per reply, make the next one every time I write "next". Never merge two images.

GLOBAL STYLE (all images):
Chunky low-poly-friendly 3D cartoon, premium Roblox simulator look. Big rounded bevels, thick readable shapes,
bright saturated colors, smooth cel shading, small glossy highlights, light from the top left. No photorealism,
no tiny details that disappear when small. No text, no letters, no numbers, no logos, no watermark.

SHARED CRATE SKELETON (images 1 to 11 use exactly the same base proportions, so one rig animates all of them):
- A cube-like chest, slightly wider than tall (width 1.0, depth 1.0, height 0.85).
- Two separate parts: BODY (bottom, 65% of height) and LID (top, 35% of height), with a clearly visible seam.
- The lid is hinged along the BACK edge and opens backwards to about 110 degrees.
- 8 chunky rounded corner pieces, horizontal plank or panel grooves, one big latch on the front crossing the seam.
- Inside: a hollow interior, darker shade of the crate color, with a soft glowing floor.
- A small theme "topper" sculpture fixed on top of the lid.

SHEET LAYOUT for images 1 to 11 (landscape 1536x1024, flat light gray background, no floor shadow,
same crate, same scale in every view):
Top row: (A) closed, three-quarter front view; (B) fully open, three-quarter front view, showing the empty
glowing interior; (C) half open, side view, showing the hinge and the lid angle.
Bottom row: (D) front view, orthographic; (E) right side view, orthographic; (F) back view, orthographic;
(G) top view, orthographic; (H) the lid alone with its topper, three-quarter view.

THE CRATES:

1) NEIGHBORHOOD CRATE. Bright blue (#3C8CFF) painted wood, navy corners, gold latch. Topper: red mailbox with
raised flag. Front: white picket fence. Sides: traffic cone and small car badges. Accent glow: light blue.

2) PUBLIC WORKS CRATE. Orange (#FF8C28) wood, dark gray metal corners, silver latch. Topper: red fire hydrant.
Front: black and yellow hazard stripe plate. Sides: truck and barrel badges. Accent glow: warm orange.

3) AIRPORT CRATE. Teal (#3CC8BE) wood, pale blue lid, dark teal corners, gold latch. Topper: small white airplane
with teal tail on a short runway stand. Sides: ice cream stand and hot dog cart badges. Accent glow: cyan.

4) INDUSTRIAL CRATE. Gunmetal gray (#787882) riveted steel plates, black corners, safety-yellow latch.
Topper: cooling tower with a puffy cartoon steam cloud. Front: oil tank badge and a pipe valve wheel.
Sides: excavator badge. Accent glow: toxic yellow-green.

5) FINANCIAL CRATE. Money green (#50C878) safe-like crate, polished gold corners, round bank vault wheel as
the latch. Topper: stack of gold bars. Sides: ATM and armored truck badges. Accent glow: gold.

6) HARBOR CRATE. Deep sea blue (#2878C8) corrugated shipping-container walls, rusty orange corners, thick rope
wrapped around the body, iron latch. Topper: small yellow port crane holding a mini container.
Sides: cargo ship badge. Accent glow: amber.

7) OCEAN CRATE. Aqua (#1EAADC) wet wood with coral and white shells, brass porthole window on the front,
brass latch. Topper: red and white buoy. Sides: submarine and cruise ship badges. Accent glow: turquoise.

8) METROPOLITAN CRATE. Magenta purple (#C85AC8) with glass-window panels like a skyscraper, chrome corners,
chrome latch. Topper: little skyscraper with lit windows. Sides: bus and train badges. Accent glow: pink neon.

9) AEROSPACE CRATE. White and violet (#7864FF) space capsule panels, glowing seams, round hatch latch.
Topper: small rocket on a launch pad. Sides: helicopter and jet badges. Accent glow: electric violet.

10) ULTIMATE CRATE. Crimson red (#FF465A) armored chest with black and gold trim, glowing cracks, large gem latch.
Topper: fiery meteor with a tiny satellite orbiting it. Sides: black hole emblem. Accent glow: red and gold.
Clearly richer and more imposing than crates 1 to 9, same base proportions.

11) OP CRATE (premium). Its design must tell what is inside: a great white shark, a cow and a mini black hole.
The crate is a chimera of the three. BODY: thick white hide with big black cow spots, four short cow hooves as feet,
a little pink nose plate. LID: a gray shark head whose open jaws are the seam, big white triangle teeth biting down
over the body; the dorsal fin is the topper on top; small cow horns beside the fin. FRONT LATCH: a round swirling
mini black hole (black core, violet and magenta accretion ring) that bends the planks and pulls bits toward it.
Dark violet metal corners with a thin gold edge. When open, the interior is a deep violet galaxy with the shark
teeth around the rim. Accent glow: intense violet. The most spectacular crate of the game, same base proportions.

12) BADGE SHEET (1536x1024, fully transparent background). Every side badge and front emblem from crates 1 to 11,
each one flat, front-facing, centered in its own cell of a regular grid, with generous spacing and no overlap,
matching the colors used on the crates.

13) VFX SHEET (1024x1024, fully transparent background, 3 x 3 grid, one element per cell, nothing crossing into
another cell). All elements PURE WHITE with soft alpha only, so the game can tint them:
(1) sunburst with 16 wide soft rays, perfectly centered and symmetrical; (2) sunburst with 24 thin rays;
(3) soft radial glow; (4) four-point sparkle star; (5) thin circular shockwave ring; (6) vertical light beam,
bright at the bottom and fading at the top; (7) small rounded confetti chip; (8) puffy cartoon smoke cloud;
(9) curved wind swoosh.
```

## Depois de gerar

Salve em `assets/crates_concept/` (`1_neighborhood.png` … `13_vfx.png`).
