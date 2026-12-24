# Plano de produção

Autorizado em 22/12: produzir tudo no Blender sem aprovação entre lotes. Proibido: substituir modelos no Roblox,
publicar, subir asset, mudar `src/`, economia, progressão, dados.

## Pastas (assets/art-rework)
`lib/da_lib.py` base · `refs/` pranchas por ID · `tornados/` `skins/` `objects/` `vfx/` `anim/` (scripts e exports)
· `previews/<grupo>/` · `docs/`.

## Convenções
- Z para cima, frente = -Y. Um material + atlas de paleta. Peças animáveis separadas, pivô no eixo natural.
- Tornados: pivô no pé (0,0,0); H = Height da forma (TornadoConfig) x R; mesmo envelope horizontal em base e skins.
  Peças Outer/Inner/Base/Wind/Debris (+Crown/Sparks). Até 3500 tris. Sem tubos grossos, sem rosto.
- Skins: mesma geometria-base (escala garantida), outra paleta + ornamento próprio dentro do envelope.
- Objects: maior lado ~4, pivô no centro da extensão, até 1500 tris.
- VFX: raio R = 1 como unidade; pegada igual à zona do contrato (SkillConfig); peças para pooling; versão Low.
- Animação: poses-chave em JSON (para Luau procedural) + prévia de quadros. Sem tocar em dano/tempo.

## Lotes
1. Tornados base (14) e skins (42).
2. Objects O01–O16. 3. Objects O17–O33. (1–3 em paralelo)
4. VFX Q01–Q14. 5. Animações: 12 ataques, 21 movimentos, 14 idles.
6. Revisão: folhas comparativas, escala, triângulos, pendências.

## Fora deste trabalho
Importar no Studio, medir FPS em celular e validar área de dano no jogo: dependem de autorização para integrar.
