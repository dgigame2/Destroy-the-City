# Breeze novo — versão aprovada em 23/12/2026

Cópia congelada: não editar aqui. Mudanças novas são feitas em `assets/tornado-study/`.
**Ainda não aplicar no jogo** (pedido do usuário).

- `roblox/TornadoPiloto.rbxl`: abrir no Roblox Studio e dar Play. Mostra o Breeze do jogo à esquerda e o novo à direita. A medição de custo roda por uns 20 s antes; para pular, crie no Workspace o atributo `SemMedida` = true.
- `roblox/src/Piloto.luau`: o tornado (modelo, movimento e VFX). A versão aprovada é `Piloto.new(altura, false, 1, true)` com o estilo `Reta`.
- `roblox/src/Dados.json`, `Cores.json`, `Vento.json`: malhas, três cores e pinceladas.
- `export/*.glb` e `texturas/`: peças do modelo. As cores aprovadas estão em `Cores.json`, não nestas texturas.
- `prototipos/piloto_animado.blend`: modelo animado no Blender, da versão v6 (sem as cores, a boca reta e o VFX finais).
- `src/*.py`: scripts que geram tudo.
- `video/`: comparação com o Breeze antigo e com a versão só modelo.

O `.gitignore` do projeto ignora `*.rbxl`: um commit guarda o resto, não o place. Para refazer o place: `rojo build -o TornadoPiloto.rbxl` dentro de `roblox/`.
