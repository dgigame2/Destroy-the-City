# Dust Devil novo — versão aprovada em 23/12/2026 (v7)

Cópia congelada: não editar aqui. Mudanças novas são feitas em `assets/tornados/dust-devil/`.
**Ainda não aplicar no jogo**: aprovar o visual não é autorizar a integração.

- `roblox/Tornado.rbxl`: abrir no Roblox Studio e dar Play. O atributo `Par` do Workspace escolhe a dupla: `dust` (o do jogo e o novo) ou `novos` (Breeze novo e Dust Devil novo). `Camera` = `jogador`, `frente` ou `perto`; `Modo` = `parado` ou `andar`. A medição de custo roda uns 20 s antes; `SemMedida` = true pula.
- `conceito.json`: silhueta, cores e balanço.
- `src/corpo.py`: pinta o vento e monta o corpo (`Fundo` escuro e `Vento` claro). `src/vento.py`: poeira do chão. Os outros `.py` geram pedra, graveto, torrão e onda do pé no Blender.
- `roblox/src/Tornado.luau`: movimento, vento saindo e ordem de desenho (`BACK_AWAY`).
- `video/`: comparação com o do jogo e com o Breeze novo.

O `.gitignore` do projeto ignora `*.rbxl`: um commit guarda o resto, não o place. Para refazer o place: `rojo build -o Tornado.rbxl` dentro de `roblox/` (usa `assets/tornados/breeze` para a comparação).

Custo no PC, no Studio: 0,61 ms de script e 40 chamadas de desenho (1 tornado); 3,84 ms e 224 com 16. Não medido em celular nem dentro da cidade.
