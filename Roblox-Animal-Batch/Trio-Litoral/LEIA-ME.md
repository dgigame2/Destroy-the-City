# Trio do Litoral

Abra **Folha_de_contato.png** para comparar os três e **roster.csv** para localizar a versão atual por ID. Cada pasta contém um .blend editável, ícone PNG transparente de 96 px, vistas frontal/lateral/traseira/3-4/pose e texturas de altura e normal. Os rascunhos anteriores continuam separados das versões atuais.

- **a001 · Vaca:** pernas curtas, focinho largo, manchas irregulares. Acena com a cabeça, mexe as orelhas e balança a cauda.
- **a002 · Tubarão:** dorsal alta, corpo afunilado e cauda bifurcada. Faz uma curva no ar, ondulando a cauda e inclinando as nadadeiras.
- **a003 · Dragão bebê roxo:** chifres de marfim, asas lilás-rosa e cauda em curva. Se encolhe, bate as asas e levanta por um instante.

## Abrir, editar e retomar

Abra `pet.blend` no Blender 5.2. Space toca a animação. São 144 quadros a 24 fps; o 145 repete a pose inicial e fica fora do playback. As peças são editáveis, com pivôs e ações próprias. Não há rig de deformação.

`Comparacao_96px_sem_rotulos.png` reúne os ícones sem efeitos decorativos e sem rótulos, no tamanho real. `verificacao.json` registra IDs, triângulos e arquivos faltantes. Os mapas de studs estão em cada pasta; o mapa de altura também fica empacotado no .blend.

Para reconstruir, use o Blender local com `scripts/build_trio.py`. Os valores de `--species` são `Cow`, `Shark` e `BabyDragon`. Exemplo (use sempre uma pasta nova):

    blender --background --factory-startup --python-exit-code 1 -P scripts/build_trio.py -- --species Cow --out a001/v04 --size 350 --budget 8000

Os materiais de studs são shaders do Blender. Para uso em Roblox, prepare UVs e mapas apropriados e teste a animação no Studio separadamente. Nada foi exportado, importado ou publicado.

