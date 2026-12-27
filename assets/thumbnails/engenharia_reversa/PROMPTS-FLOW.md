# Prompts do Google Flow — cinco capas em que você é o tornado

> **25/12, revisão:** as capas 1, 2 e 5 foram refeitas na cena 3D já com luz, brilho e contorno. Use as de `final/` direto. O Flow trocou a lava por pedra realista e deixou as duas metades da 2 com estilos diferentes; para corrigir as três no Flow de uma vez, use `PROMPT-CORRIGIR-3.md` com as imagens de `iniciais/`; os prompts 1, 2 e 5 abaixo não devem mais ser usados.

## Como usar
1. No Flow, suba a imagem de `para_flow/` com o mesmo número e peça **edição** dela (16:9). Suba só essa imagem.
2. Cole o prompt inteiro. Gere 2 a 4 versões e fique com a que menos mudou o desenho.
3. Não peça texto à IA. `LVL 1`, `LVL 24` e `YOU` entram depois, em camada separada.
4. Salve a escolhida em `flow/` com o mesmo nome (ex.: `flow/3_engole.png`) e rode `python montar_ref.py` nesta pasta: sai em `final/`, já com o texto.

Se a IA trocar algo de lugar, responda só: `Go back to the original composition. Change only light, sky and materials.`

---

## 1. Torre (`para_flow/1_torre.png`)
**Lógica da referência:** a ação está a um segundo de acabar. Quem olha quer ver o fim.
**No nosso jogo:** você quebrou a torre ao meio e já vai engolir o topo.

```
Edit this image into a polished Roblox game thumbnail that a child understands in half a second: a giant blue tornado snaps a red clock tower in half and pulls the top half into its mouth.

LIGHTING: Bright sunny day, deep blue sky, sun high behind the tower with a warm golden rim light on the tower's edges. The tornado has a bright cyan glow inside and on its rims, so it clearly separates from the sky. Soft shadow of both on the grass.

EDITS: Make the break in the middle of the tower dramatic and easy to see: jagged broken bricks on both halves, dust, and red and white bricks flying toward the tornado. Add a few thin white wind streaks curving from the broken tower into the tornado's mouth. Make the tornado look like fast spinning low-poly wind, with dust and small rocks at its foot. Make the grass and clouds soft and clean, and slightly blur the far houses.

STYLE: Clean 3D Roblox render, smooth plastic materials, chunky low-poly shapes, saturated colors, crisp edges, simple uncluttered background.

KEEP IDENTICAL: camera angle, framing, the full tornado from mouth to foot, the size, position and tilt of both tower halves, the gap between them, the clock face, and the thin black and white outlines. Do not add people, characters, faces, text, logos or new buildings. Change nothing else.
```

## 2. Mesma rua (`para_flow/2_mesma_rua.png`)
**Lógica da referência:** duas metades iguais e uma só diferença. O olho compara sozinho e entende a evolução.
**No nosso jogo:** a mesma rua com você no nível 1 (Breeze) e no 24 (Magma Titan).

```
Edit this split-screen image into a polished Roblox game thumbnail. Both halves show the same street from the same camera. Left half: a tiny weak white-blue breeze tornado, smaller than the house, barely lifting a doghouse. Right half: a colossal lava tornado destroying everything.

LIGHTING, LEFT HALF: Calm, clean morning light, soft shadows, pale blue sky, gentle and harmless mood.
LIGHTING, RIGHT HALF: Dramatic. The lava tornado is the main light source: glowing orange-yellow molten bands light up the road, the rubble and the flying house with strong warm light. Deeper blue sky so the orange pops.

EDITS: On the right, make the bright bands look like glowing lava over dark volcanic rock, add embers, sparks and heat glow, cracks of lava in the asphalt under it, and smoke and dust around the rubble. On the left, add only a few small leaves and light wind streaks.

STYLE: Clean 3D Roblox render, smooth plastic materials, chunky low-poly shapes, saturated colors, crisp edges.

KEEP IDENTICAL: the vertical white divider in the center, the camera and road in both halves, the size and position of both tornadoes, houses and flying buildings, and the thin black and white outlines. Leave the top area of both halves clean, because text will be added later. Do not add text, numbers, people, characters or faces. Change nothing else.
```

## 3. Engole tudo (`para_flow/3_engole.png`)
**Lógica da referência:** uma vítima engraçada que não esperava, ao lado de um perigo enorme.
**No nosso jogo:** você está em pé no meio da rua, sugando casas e até a vaca.

```
Edit this image into a polished, funny Roblox game thumbnail that a child understands in half a second: a giant fire tornado standing in the middle of the street sucks up houses, a doghouse and a cow, all spinning around it.

LIGHTING: Bright sunny day with a deep blue sky. The fire tornado glows from inside: bright yellow-orange in the center, red on the outer rims. It casts warm orange light on the side of the cow and houses that faces the tornado, and on the road below. Clean white sunlight on the front of the flying objects, so they stay bright and easy to read.

EDITS: Make the tornado bands look like chunky low-poly flames, with embers and sparks. Add curved white wind streaks showing the cow and the houses orbiting around the tornado. Give the cow a funny surprised look: wide eyes and open mouth. Add loose dirt and bricks falling from under the flying houses, and cracked asphalt with dust at the tornado's foot. Make the clouds soft and fluffy and slightly blur the far houses.

STYLE: Clean 3D Roblox render, smooth plastic materials, chunky low-poly shapes, saturated colors, strong orange against blue contrast, crisp edges.

KEEP IDENTICAL: camera angle, framing, the full upright tornado in the center, the size, position and tilt of the cow, both flying houses and the doghouse, the road, and the thin black and white outlines. Do not give the tornado eyes or a face. Do not add people, characters or text. Change nothing else.
```

## 4. Arremesso (`para_flow/4_arremesso.png`)
**Lógica da referência:** algo sai da tela na direção de quem olha. A profundidade exagerada para o dedo.
**No nosso jogo:** você jogou uma casa na câmera.

```
Edit this image into a polished, high-impact Roblox game thumbnail. A purple void tornado has just thrown a house straight at the camera. The house is huge and very close to the viewer, and its red roof is tearing off.

LIGHTING: Sunny day with a deep blue sky. Violet and magenta energy glows inside the tornado and puts a purple rim light on the side of the house facing it. Bright clean sunlight on the front of the house, so the door and windows read instantly. Soft shadow of the flying house on the road.

EDITS: Add a rough broken edge with splintered wood and bricks where the roof separates from the walls. Add white speed lines and light motion blur only on the background and small debris, radiating from the tornado toward the camera. Add small purple lightning inside the tornado, and dust and cracked asphalt at its foot. Turn the plain brown blocks into chunks of dirt and brick.

STYLE: Clean 3D Roblox render, smooth plastic materials, chunky low-poly shapes, saturated colors, dynamic wide-angle look, crisp edges on the house.

KEEP IDENTICAL: camera angle and tilt, framing, the size and position of the big house, roof, tornado and small flying house, and the thin black and white outlines. The big house must stay sharp. Do not add people, characters, faces or text. Change nothing else.
```

## 5. Caminho (`para_flow/5_caminho.png`)
**Lógica da referência:** um quadro mostra a jornada inteira. Cada cor é uma etapa, e dá vontade de chegar ao fim.
**No nosso jogo:** você é a Breeze pequena, e atrás estão formas que você ainda vai virar.

```
Edit this image into an epic Roblox game thumbnail about evolution. A tiny white-blue tornado stands in the front, facing a line of bigger and bigger tornadoes: sand, blue storm, purple void, and a colossal lava tornado towering over everything.

LIGHTING: Bright sun behind the lava tornado at the top, with god rays spreading across the sky and a warm rim light on its edges. Each tornado glows softly in its own color and tints the grass around it: gold for sand, cyan for the storm, violet for the void, orange for lava. A clean bright light on the small white tornado in front, so it stands out from the background.

EDITS: Make the lava bands glow over dark volcanic rock with embers. Add small purple lightning to the void tornado, water-like spray to the blue one, and dust to the sand one. Add light atmospheric haze so the farthest tornado looks gigantic. Add bent grass and a few white wind streaks near the small tornado. Make the clouds soft and fluffy.

STYLE: Clean 3D Roblox render, smooth plastic materials, chunky low-poly shapes, saturated colors, crisp edges.

KEEP IDENTICAL: the low camera angle and tilt, framing, the number, order, size, color and position of all five tornadoes, and the thin black and white outline around the small one. Leave the sky above the small tornado empty, because text will be added later. Do not add people, characters, faces, text or extra tornadoes. Change nothing else.
```
