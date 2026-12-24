# Reinício da máquina climática

Fase 01 aprovada para revisão: fase-01-r02/Passo_06_Base_Completa.blend. O Passo 01 original segue em passo-01/Passo_01_Fundacao.blend. Cada passo de 02 a 06 tem arquivo Blender cumulativo separado. Use a base concluída como ponto de partida de uma eventual Fase 02, sem puxar peças das versões v01-v09.

A laje permaneceu idêntica. O centro do chassi e do anel superior está aberto. São oito placas e oito cunhas. As duas pranchas na pasta da fase mostram a sequência e o comparativo de profundidade/silhueta. Não foram adicionados núcleo, dutos ou emissores e nada foi exportado para o Studio.

## Revisão detalhada por etapa: versão atual
Use fase01-passos-02a05-r03/Passo_05_Anel_Intermediario.blend como ponto de partida para etapas futuras. É a versão nova, construída sobre passo-01-octogonal/Passo_01_Laje_Octogonal.blend, com laje de oito lados e chanfro a 45°. Os arquivos 02, 03 e 04 separados ficam na mesma pasta. Passo 03 ainda sem cunhas; Passo 04 fecha o perímetro; Passo 05 tem quatro travas e quatro bocas vazadas cardeais. Não tem tubos nem núcleo.

## Fase 02: dutos instalados
Arquivo atual: fase02-dutos/F02_05_Abracadeiras.blend. Passos 01 a 05 separados na mesma pasta. Partida da base fase01-passos-02a05-r03/Passo_05_Anel_Intermediario.blend; 68 malhas da base preservadas e verificadas por hash avaliado. Encaixes cardeais da base mantidos: os eixos dos dutos estão a 1.666 do centro, e as quatro faces terminais estão nos planos x/y = ±1.33, desenhando um vão quadrado de 2.66 na altura Z=3.25910. Não há núcleo. As pranchas da fase mostram a sequência e as vistas de conferência. Tudo no Blender, sem Roblox Studio.

## Fase 02 r02: dutos mais grossos
Arquivo atual: fase02-dutos-r02/F02_05_Abracadeiras.blend. A versão anterior fica preservada. Nova seção de tubo +43%; aros de base e ponta ampliados; cotovelos continuam a 90 graus/3 segmentos. Os planos das bocas agora estão em X/Y = ±1.16 (vão quadrado nominal de 2.32), com os mesmos quatro eixos de montagem. Antes de modelar o núcleo, leia a altura de centro exata em fase02-dutos-r02/auditoria.json. As 68 malhas base permaneceram idênticas. Nada no Roblox Studio.

## Fase 03: núcleo montado
Arquivo atualizado: fase03-core/F03_05_Core_Completo.blend. Passos 01 a 05 da Fase 03 editáveis em arquivos separados. Início: fase02-dutos-r02/F02_05_Abracadeiras.blend; as 88 malhas de base e dutos estão idênticas. Duas cúpulas ciano trianguladas, com emenda alinhada às quatro abraçadeiras; raio 1.16 e centro em (0,0,3.193103). O cristal emissivo fica nesse mesmo centro, com pontas em Z = 2.413103 e 3.973103. Para peças futuras, o polo superior da cúpula fica em Z = 4.353103. Não foram montados colar emissor, chaminé, emissores ou vórtice. Tudo no Blender.

## Fase 04 - Conjunto superior
- Arquivo final: fase04-conjunto-superior/F04_05_Conjunto_Superior_Completo.blend
- Cinco checkpoints editaveis; quatro emissores diagonais de 44 graus de inclinacao, quatro ranhuras por lateral e tres aneis alinhados a cada lente.
- As 100 malhas das Fases 01 a 03 mantiveram o mesmo hash em todos os checkpoints.

## Fase 05 - Vortice completo
- Arquivo para retomar: fase05-vortice/F05_04_Vortice_Completo.blend.
- Quatro checkpoints: bocal, funil interno, faixas espirais, particulas. Funil vertical, tres faixas e doze particulas em dois niveis orbitais.
- Loop Blender: 144 quadros / 6 segundos, com continuidade verificada no quadro 145; preview inicial no quadro 30.
- As 188 malhas das quatro fases anteriores foram preservadas. Nenhum export ou alteracao no Roblox Studio.
- Previews e auditoria: fase05-vortice/Fase_05_Passos.png, Fase_05_Comparacao.png, auditoria.json.
