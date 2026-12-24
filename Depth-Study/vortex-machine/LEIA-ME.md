# Máquina de tornado | arte 3D para Disaster Evolution

## Arquivo editável
Abra `v03/Maquina_Vortice_Editavel_Loop.blend` para ver a montagem completa e o loop decorativo de 6 s. A versão estática da mesma montagem está em `v03/Maquina_Vortice_Editavel.blend`.

As coleções originais, separadas, estão em `base/`, `core/v02/`, `emitters/` e `atmosphere/`. O controlador de proporções permanece editável na coleção de câmeras. Os emissores estão em quatro diagonais, a 45° dos quatro dutos cardinais.

## Conferência
- `v03/Maquina_Tornado_Preview.png`: 3/4, topo, lateral e traseira.
- `v03/Maquina_Tornado_Comparacao.png`: referências registradas por escala uniforme da base, overlay e silhuetas. Máscaras baseadas em contraste, sobretudo aproximadas nas peças translúcidas.
- `v03/audit.json` e `v03/loop_qa.json`: geometria e fechamento do movimento.
- `source/`: três PNGs do usuário e recortes das vistas montadas.
- `depth/`: profundidade relativa calculada localmente. Não mede distâncias reais e não resolve faces ocultas.

Nenhum FBX/GLB, nenhum upload, nenhuma alteração do Roblox Studio para esta máquina. Antes de uma eventual importação, planejar fusão de peças estáticas e implementação dos efeitos leves no jogo.

## Rodadas de refinamento
A v04 combina a variante de funil refeito com a posição dos anéis e o enquadramento que mais bateu nas referências. As quatro rodadas e medidas ficaram em `trials/`. Na v04, use `Maquina_Vortice_Editavel_Loop.blend`; a v03 continua preservada. A prancha `Maquina_Tornado_Antes_Depois.png` compara as mudanças em frente e 3/4. Continua somente no Blender.

## V06: cinco ajustes de proporção
Última versão: `v06/Maquina_Vortice_Editavel_Loop.blend`. A base da v04 foi preservada com o mesmo hash de geometria avaliada, nomes e materiais em `v06/core_and_upper_qa.json`. Canhões mais curtos e espessos com encaixe no colar, aro octogonal ampliado, funil de boca mais larga e ponta encaixada, anéis mais legíveis sem mudar as distâncias, núcleo mais preenchido e dutos contínuos com colares maiores.
Comparações: `v06/Maquina_Tornado_Antes_Depois.png` e `v06/Maquina_Tornado_Comparacao.png`. A medida de silhueta mantém as mesmas vistas, máscara e escala por base da versão anterior. Sem exportação ou Roblox Studio.

## V07: ajuste fino de silhueta
Versao recomendada: v07c/Maquina_Vortice_Editavel_Loop.blend. Preserve v06 como referencia anterior. A v07c manteve a base, o nucleo, o bocal, as fitas do funil e as demais pecas travadas, conferidas em fit_and_lock_qa.json. So foram ajustados os joelhos dos dutos, pontas e corpos dos emissores, aneis dos emissores e a malha do funil. Mesmas cameras, escala pela base e metodo de comparacao da v06.
Sobreposicao por vista: 80.2%, 79.9%, 85.0% (antes: 78.1%, 80.0%, 83.8%). Modelos e loop no Blender; nada exportado ou importado no Studio.

## V08: alinhamento fino
A melhor das duas variantes e v08b/Maquina_Vortice_Editavel_Loop.blend. Ajustes restritos aos 12 aneis de vento, funil (0.95 grau e +1.6% no bordo superior), quatro joelhos e quatro aros octogonais. Base, nucleo e 365 malhas travadas conferidos em fit_and_lock_qa.json. Mesmas cameras e mascara: 80.8% / 79.8% / 84.9%; nao foi possivel atingir 90% com essas mudancas. Loop continua fechado. Nenhuma exportacao ou alteracao no Studio.

## V09: topo compacto
Arquivo atual para revisar o design: v09/Maquina_Vortice_Editavel_Loop.blend. A v08b segue preservada. Quatro emissores a 45 graus, encurtados 24.5% no eixo, com corpo +39% de largura e +31% de altura de secao e encaixe direto no colar. Aros laranjas e bocal ampliados; aneis de vento proximos as lentes. Base, nucleo ciano, ancoragem inferior e dutos nao mudaram. Mesmo metodo de comparacao: 79.7% / 80.2% / 84.7%. Sem exportacao nem alteracao no Studio.
