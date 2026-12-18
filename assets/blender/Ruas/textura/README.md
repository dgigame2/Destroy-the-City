# Texturas das ruas (geradas por Python, sem upload)

| PNG | Tamanho | Cobre | Peso |
|---|---|---|---|
| asfalto_tile.png | 512x512 tileável | 16 studs por tile | ~109 KB |
| calcada_tile.png | 512x512 tileável (lajota = 4 studs) | 16 studs por tile | ~94 KB |
| faixas_atlas.png | 1024x1024 RGBA, grade 4x4 de 256 px | cada célula = 16x16 studs | ~5 KB |
| pista_runway_tile.png | 1024x256 (NÃO tileável em V) | 64x16 studs (U = comprimento da pista) | ~101 KB |

Todos < 1 MB e <= 1024x1024 (limite do Roblox).

## Cores (de MapConfig.luau, bioma GardenVillage)
Road real = bege (196,174,142); Walk = (236,232,222); RoadLine = (250,248,240); Runway = (84,86,96). O asfalto segue o Road real (bege), NÃO cinza. Para cinza, trocar `base` em gen.py.

## Uso no Blender
- UV 1:1 em studs = metros: tile de 16 studs => UV = posição_em_m / 16, wrap REPEAT.
- Faixas: segunda camada/UV (ou material com Mix Alpha) sobre o asfalto. Ver faixas_atlas.json (UV v de baixo para cima, igual ao Blender). Cada célula tem 16x16 studs; linhas correm ao longo de V.
- Runway: mapear 64 studs de comprimento em U 0..1, largura 16 studs em V; repetir por trecho de 64 studs ou esticar.
- Células: continua_branca, tracejada_branca, dupla_amarela, borda_branca (na esquerda; espelhar), zebra_a, zebra_b, seta (V+), cruzamento_limpo (vazia). 8 células livres.
- Script gerador (scratchpad): gen.py; semente fixa 7.
