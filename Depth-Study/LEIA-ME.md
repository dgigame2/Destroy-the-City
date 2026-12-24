# Vaca e tubarão: novas referências

- Vaca: `multiview/cow/r05/Cow_Multiview.blend` (3.672 triângulos).
- Tubarão: `multiview/shark/v03/Tubarao_Multiview.blend`.
- Dragão bebê roxo: `dragon/v03/BabyDragon_Depth.blend`, aprovado e sem alterações.
- Black Hole novo: `multiview/blackhole/v02/BlackHole_Editable.blend`, esfera facetada com um único anel inclinado; prévia `multiview/blackhole/v02/BlackHole_Comparacao.png`. Integrado apenas ao visual do objeto Mini Black Hole como `DE_Orbit_MiniBlackHole` (572 triângulos, 11 malhas privadas verificadas no Play). Habilidade, ícone e jogabilidade não alterados; jogo não publicado.

Ajuste mais recente do focinho: `multiview/cow/r05/Vaca_Focinho_Mais_Curto.png`. As pranchas abaixo documentam a reconstrução anterior ao ajuste.

Comparações: `multiview/cow/Cow_Multiview_Comparacao_r04.png` e `multiview/shark/v03/Tubarao_Comparacao_4_Vistas.jpg`.
As seis referências originais estão em `multiview/source`. Os mapas de profundidade das vistas explodidas são auxiliares, sem escala real. As quatro vistas montadas determinam as proporções. Os três arquivos Blender continuam locais e editáveis. Vaca, tubarão e Baby Dragon foram integrados no Studio por prefabs privados `DE_Orbit_*`, sem publicar. Conferência em Edit: 33/33 malhas carregadas; 1.601 testes passaram e a compilação Rojo verificou os três prefabs. Os efeitos, ícones e mecânicas já existentes não foram alterados.

## Histórico das referências anteriores

# Modelos atuais do Disaster Evolution

- Tubarão: `shark/r14/Tubarão.blend`, boca aberta contínua com dentes pequenos nas duas arcadas.
- Vaca: `cow/v16/Cow_Depth.blend`, cabeça reconstruída pela silhueta e profundidade da referência original, corpo preservado.
- Dragão bebê roxo: `dragon/v03/BabyDragon_Depth.blend`, aprovado e sem alterações.
- Mini buraco negro: fora da seleção. Será usado outro modelo do usuário.

Prévias: `shark/r14/Previa_Boca_Aberta.jpg` e `cow/Cow_Cabeca_Ref3_v16_Comparacao.png`. Nada foi aplicado no Studio.

## Histórico

# Estudo de profundidade — Disaster Evolution

## Versões atuais após a revisão
- Tubarão: `shark/r6/Tubarão.blend`.
- Vaca: `cow/v08/Cow_Depth.blend`.
- Dragão bebê roxo: `dragon/v03/BabyDragon_Depth.blend` (o aprovado, sem alterações).
- Mini buraco negro: `blackhole/v03/Mini_Buraco_Negro.blend` (esfera e um anel).
Pranchas de revisão: `previews/06_Tubarao_Revisao.png`, `previews/07_Vaca_Revisao.png` e `previews/08_Mini_Buraco_Negro_Revisao.png`.
As versões da primeira rodada e seus resultados estão mantidos abaixo.

Abra a pasta `previews` para ver as pranchas. Cada subpasta do modelo contém versões editáveis no Blender, vistas renderizadas e os scripts correspondentes.

| Referência | Arquivo final |
| --- | --- |
| Tubarão | `shark/r3/Tubarão.blend` |
| Dragão bebê roxo | `dragon/v03/BabyDragon_Depth.blend` |
| Vaca | `cow/v04/Cow_Depth.blend` |
| Mini buraco negro | `blackhole/v02/Mini_Buraco_Negro.blend` |

As fontes originais estão em `source`. Os diretórios `depth1` a `depth4` têm a imagem alinhada, PNG de 8 e 16 bits, valores brutos em NumPy e revisão do checkpoint. A ordem é tubarão, dragão, vaca e mini buraco negro. O claro indica previsão de superfície mais perto; não há escala métrica e os valores de duas imagens não são comparáveis.

As pranchas usam a mesma câmera e resolução do enquadramento de referência para comparar o render e a máscara traçada; vermelho é referência apenas, azul é modelo apenas e cinza é a interseção. O percentual é interseção / união das máscaras da imagem, não uma nota de fidelidade 3D. Laterais e costas foram inferidas a partir do volume e da simetria provável. O sombreado das referências não foi modelado como geometria. São estudos estáticos, sem substituir os animais anteriores e sem exportar ou aplicar no Roblox Studio.

Método: https://github.com/ralstonraphael/oddblock-skills/tree/main/skills/depth-method


Os carrinhos novos (sorvete e cachorro-quente) foram testados apenas como miniaturas em órbita. Os modelos da cidade não foram substituídos. No Play, ambos giraram ao lado de um terceiro objeto; 33 malhas carregadas. Os ícones de Train e Rocket também foram testados no Play, sem trocar os modelos 3D.
A máquina de tornado tem uma montagem separada em `vortex-machine/`, somente no Blender.
