# Retrabalho visual: entrega (22/12/2026)

Tudo em `assets/art-rework/`. Nada importado no Roblox, publicado ou commitado; `src/` intocado.

## Placar (revisor independente, >=9 em todos os critérios aplicáveis)
| Grupo | Aprovados | Notas em |
|---|---|---|
| Objects (modelos) | 33/33 | qa/objects.json + qa/objects_r3.json (O01, 07, 08, 09, 11) |
| Animações dos Objects (12 ataques + 21 movimentos) | 33/33 | qa/anim_objects.json |
| Tornados | 14/14 | qa/tornados.json |
| Skins | 42/42 | qa/skins.json |
| VFX das skills | 14/14 | qa/vfx.json |
| Idles dos tornados | 14/14 | qa/anim_tornados.json |

Histórico de cada rodada: qa/LOG.md. Versões anteriores: versions/r1..r6 (fora do git).

## Onde ver
- previews/objects/_folha_A.png e _folha_B.png (a A não tem o Cone; na B o Black Hole sai opaco)
- previews/tornados/_comparativo_*.png e _96px_claro_escuro.png
- previews/vfx/, previews/anim/

## Limites da nota
- Só render do Blender. Sem teste no Studio, em celular ou com a câmera do jogo. Desempenho é estimativa.
- Regra do vento das skins Candy/Paintball nos idles foi corrigida depois da revisão.
- Idles não foram rerenderizados nas skins finais.

## Para a integração (quando autorizada)
- Não é só trocar a malha: nomes de peças mudaram (SpinModelConfig, FX_PaintRoot -> Paint). Origin/Center/Profile/Height saem dos .json.
- Não existe player para os JSONs de animação e VFX; WindMotionPlayer usa outro formato, leadSeconds 0,08 (JSON pede 0,45) e corta em 3 s.
- Animações de flash precisam de `strength` e `colors`.
- Vaca, Tubarão e Dragão olham para -Y; OrbitVisualConfig espera +X.
- Peças de .glb sem hierarquia: o player compõe `parents`.
- Neon e transparência por JSON (`material_neon`); O30 tem tabela própria; O29 cauda e O30 halo com DoubleSided=false.
- Cura de qualquer fonte chega como FoodCart e PULL como IceCreamStand; não há WindFx para Xp, Hp, Speed.
- Idles giram 36-72 RPM contra 60-117 do jogo (multiplicador ~1,4 se quiser a energia atual).

**22/12 (depois):** usuário RECUSOU todo o art-rework (ruim, inaproveitável). Não importar nem usar. Notas >=9 do revisor não valem.
