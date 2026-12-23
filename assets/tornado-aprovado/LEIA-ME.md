# Tornado novo (nível 8): versão aprovada em 23/12/2026 (v1)

Cópia congelada: não editar aqui. Mudanças novas são feitas em `assets/tornados/tornado/`.
**Ainda não aplicar no jogo**: aprovar o visual não é autorizar a integração.

- `roblox/Tornado.rbxl`: abrir no Roblox Studio e dar Play. O atributo `Par` do Workspace escolhe a comparação: `jogo` (o do jogo e o novo), `novos` (Breeze novo e Tornado novo) ou `trio` (Breeze, Dust Devil e Tornado novos). `Camera` = `jogador`, `frente` ou `perto`; `Modo` = `parado` ou `andar`. A medição de custo roda uns 20 s antes; `SemMedida` = true pula.
- `conceito.json`: silhueta, cores e balanço.
- `src/corpo.py`: pinta o vento e monta o corpo (`Fundo` escuro, `Vento` claro) e os três raios. `src/vento.py`: poeira do chão. Os outros `.py` geram pedra, tábua, torrão e onda do pé no Blender.
- `roblox/src/Tornado.luau`: movimento, nuvem da boca, raios e ordem de desenho.
- `video/`: comparação com o do jogo e com o Breeze novo.

O `.gitignore` do projeto ignora `*.rbxl`: um commit guarda o resto, não o place. Para refazer: `rojo build -o Tornado.rbxl` dentro de `roblox/` (usa `assets/tornados/breeze` e `assets/dust-devil-aprovado` para a comparação).

Custo no PC, no Studio: 0,60 ms de script e 49 chamadas de desenho (1 tornado); 4,16 ms e 251 com 16. Não medido em celular nem dentro da cidade.
