# Ver, gravar e medir no Roblox

## Abrir

```powershell
& "<skill>\scripts\abrir_studio.ps1" -Place "<caminho completo>\roblox\Tornado.rbxl"
```

Devolve o `PID` do Studio que abriu. Guarde: é o único que você pode fechar. O usuário costuma ter o jogo aberto em outro Studio, muitas vezes em Play; nunca feche nem comande aquele.

Espere uns 12 s e chame `list_roblox_studios`. Use o `id` cujo nome é `Tornado.rbxl`. Se aparecerem dois com esse nome, confira o caminho antes de mexer.

O place abriu uma versão antiga? Ele não recarrega sozinho: depois de `gerar.sh`, reabra com `-Fechar <PID>`.

## Gravar (MCP Roblox_Studio)

1. `execute_luau` em `Edit`: `workspace:SetAttribute("SemMedida", true)` para pular a medição.
2. `start_stop_play` com `is_start = true`.
3. `execute_luau` em `Client`: espere o atributo `Pronto`, mais 2,5 s para os rastros encherem.
4. `video_capture` com `is_start = true`.
5. `execute_luau` em `Client`, trocando câmera e modo:
   ```lua
   for _, m in { { "jogador", "parado", 5 }, { "frente", "parado", 5 }, { "jogador", "andar", 8.5 } } do
   	workspace:SetAttribute("Camera", m[1]) workspace:SetAttribute("Modo", m[2]) task.wait(m[3])
   end
   ```
6. `video_capture` com `is_start = false` (devolve o caminho do mp4) e `start_stop_play` com `is_start = false`.

Atributos do `Workspace`:

| Atributo | Valores |
|---|---|
| `Camera` | `jogador` (a que mais importa), `frente`, `jogo`, `topo`, `solo` e `perto` (só o novo) |
| `Modo` | `parado`, `andar` |
| `SemMedida` | `true` pula a medição |

## Montar o vídeo

```bash
bash <skill>/scripts/video.sh <gravado.mp4> <saida.mp4> "BREEZE APROVADO" "NOVO"
```

Acha os cortes, põe rótulos e grava `<saida>.png` com 6 quadros. **Abra esse PNG** antes de entregar. Os rótulos supõem câmeras com os dois tornados; para `solo` ou `perto`, monte sem rótulo.

## Comparar com a forma que está no jogo

Se o tornado novo substitui uma forma existente, o usuário vai querer ver contra **a do jogo**. O exemplo pronto, do Breeze, está em `assets/tornado-study/roblox/src/Atual.luau` no projeto, com o `default.project.json` ao lado. Ele usa o `TornadoVfx` real do jogo. Sem as fitas e os jatos o antigo parece mais pobre do que é, e a comparação fica injusta: isso já aconteceu uma vez.

O kit de vento já faz isso: `roblox/src/Atual.luau` mostra a forma do jogo (troque a forma lá) e o atributo `Par` escolhe a dupla: `dust` (a do jogo e a nova), `novos` (Breeze novo e a nova) ou `breeze` (Breeze do jogo e novo). Entregue os dois vídeos: contra a do jogo e contra o Breeze novo.

## Conferir antes de entregar

- Quadros parados com `Camera` = `perto`, `frente` e `jogador`: é assim que o usuário olha.
- Procure quadro com defeito: compare quadros vizinhos do vídeo pronto; os únicos saltos devem ser as trocas de câmera. A gravação já saiu com um quadro estragado no começo.
- Nos primeiros 4 s da primeira gravação a qualidade da luz do Studio muda de repente: grave 4 s a mais e corte.
- Grave **uma dupla por arquivo**.
- Se o conector disser que não há Studio, repita: volta sozinho. O `id` muda a cada vez que o place reabre, e ele leva uns 20 s para aparecer.

## Medir

Sem `SemMedida`, o place mede uns 13 s antes de aparecer. Leia `workspace:GetAttribute("Resultado")`.

Breeze aprovado, no PC, Studio, 30 studs de altura:

| Cena | Script | Chamadas de desenho | Triângulos |
|---|---|---|---|
| 1 tornado | 0,84 ms | 73 | 12.093 |
| 1 + 15 leves | 6,57 ms | 298 | 112.348 |

Dust Devil v7 (vento pintado), mesma máquina, medido junto com o Breeze v2:

| Cena | Script | Chamadas de desenho | Triângulos |
|---|---|---|---|
| Dust Devil, 1 | 0,61 ms | 40 | 13.598 |
| Dust Devil, 1 + 15 leves | 3,84 ms | 224 | 198.209 |
| Breeze v2, 1 | 0,95 ms | 95 | 14.591 |
| Breeze v2, 1 + 15 leves | 7,19 ms | 437 | 132.939 |

O leve do Dust Devil usa o mesmo corpo do completo: uma malha de corpo mais simples para os outros jogadores é o primeiro corte a fazer na integração.

Um conceito novo deve ficar perto disso. Os números variam entre rodadas. **Nada foi medido em celular**: diga isso ao entregar. Metas propostas para o jogo: até 7.500 triângulos no tornado do próprio jogador e 4.500 nos outros. O Breeze ainda passa delas; cortar é trabalho da integração, não do conceito.

## Fechar

```powershell
& "<skill>\scripts\abrir_studio.ps1" -Place "<place>" -Fechar <PID> -SoFechar
```

O script recusa fechar um Studio que não esteja com esse place.

## Quando o usuário pedir para pôr no jogo

Só com pedido claro. Aí: publicar malhas e texturas (outro OK), medir em celular dentro da cidade, ligar ao `TornadoVfx` mantendo a versão atual como volta, e reduzir as chamadas de desenho dos tornados dos outros jogadores. Siga o `AGENTS.md` do projeto.
