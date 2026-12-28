# Plano: UI do PC e do celular (27/12)

Status: aprovado em 27/12. Em aplicação pela sessão `ui`; o usuário confere tudo (sem fotos nem conferência nossa, por causa do limite de uso).
Fotos de referência, com os números usados aqui: `docs/exemplos/ui-pc-celular/`.

## Decisões do usuário (27/12)
- O botão de clique se chama **PULL** no PC e no celular.
- Proporção das janelas: PC e celular se encontram **no meio**.
- Textos do tutorial no celular: **centro, no topo**, logo abaixo da barra de XP.
- Ícone de LIKE: **dar a permissão** da imagem ao jogo (permanente).

## O que não muda
- Posições do HUD do celular desenhadas pelo usuário em 26/12.
- Cores, ícones, animações, preços, ganhos e saves.
- Analógico e pulo livres. Texto >= 12 px e toque >= 44 px (48 no HUD), medidos depois da escala.
- Sem publicar e sem commit até ele pedir.

## Etapa 1: tutorial no celular (primeiro, porque trava o jogador novo)
| Foto | Erro | Causa | Conserto |
|---|---|---|---|
| 50, 51, 54 | Texto fora do centro | `Tutorial.place` trata os 40% da esquerda como analógico e joga o texto para a direita | No toque, só o centro; encolhe até caber acima do tornado |
| 51 | Nome da região embaixo da dica, com texto cortado | `RegionBanner` aparece junto com a dica | No tutorial do celular a região espera a dica sair; frase cabe inteira |
| 53 | Destaque do EVOLVE cobre "BREEZE 1/14"; seta em cima do nome do tornado | Anel maior que o vão | Anel menor; o nome some enquanto a dica está na tela (53 vale para o PC também) |
| 55 | Anel do PULL passa da borda da tela | Anel sem limite de tela | Limitar o anel à área segura |
| 56 | "GOOD JOB!" em cima do tornado; faixa da orb em cima do título | O banner desce para fugir dos botões; a faixa não se esconde na tela de evolução | "GOOD JOB!" no topo, como no PC; faixa some nessa tela |

## Etapa 2: avisos e textos cortados no celular
- 35, 36, 39 e 40: aviso grande em cima da faixa da orb ou do EVOLVE. O aviso nasce abaixo da faixa, e a faixa some enquanto ele está na tela.
- 38: o aviso de bloqueio fica menor e fora do nome do tornado.
- 3: a faixa da orb não toca o nome do tornado.
- 5, 15, 19, 32, 33 e 34: texto cortado. O texto mínimo é contado antes da escala da janela e estoura a caixa. Ajustar a caixa ou quebrar a linha, sem descer de 12 px.
- 7: "FOREVER" dentro do cartão.
- 23: a descrição não entra no botão AUTO.
- 19: o AUTO OPEN some porque não cabe no cartão. Abrir espaço para ele.

## Etapa 3: erros do PC
- ATTACK vira PULL.
- SKIP LVL some com o XP cheio, como já é no celular.
- 40: o aviso "2x XP!" sai de cima do EVOLVE e da faixa da orb.
- 44: dar a permissão do ícone de LIKE.
- 5, 9 e 34: letra miúda. Resolve com a etapa 4 e confere o mínimo de 12 px.
- 12 e 23: última aba quase na borda da janela. Centralizar a fileira de abas.
- 22: "..." nos 3 primeiros do TOP. O Roblox não devolveu o nome. Conferir se são contas de teste do Studio; só mudar código se acontecer com conta real.

## Etapa 4: proporção no meio
Largura da janela em relação à tela (medida nas fotos, aproximada):

| Janela | PC hoje | Celular hoje | Alvo nos dois |
|---|---|---|---|
| SHOP | 58% | 77% | 68% |
| TOP 10 | 54% | 75% | 65% |
| FREE SKIN | 57% | 76% | 66% |
| Ofertas (SPRINT, orb, presente) | 36% | 49% | 42% |
| Tela de morte | 21% | 43% | 32% |
| REWARDS | 71% | 76% | 73% |
| INDEX e SETTINGS | 69% | 60% | 65% |
| STARTER PACK | 59% | 63% | 61% |
| OBJECTS e grupo | igual | igual | não muda |

O celular só encolhe até o texto chegar a 12 px e o toque a 44 px. Se bater nesse limite antes do alvo, para ali.
A escala segue a tela de cada aparelho; nada de tamanho fixo por modelo.

## Etapa 5: conferir (o usuário faz)
Telas que valem olhar: celular pequeno, celular comprido e PC. Usar os números das fotos.

## Andamento
- 44 (ícone de LIKE): permissão dada ao jogo em 27/12. O Studio aberto ainda guardava a falha antiga; ver depois de reabrir.
- 22 (TOP 10): os "..." eram jogadores de teste do Studio (ids -1, -2, -3) gravados no ranking do jogo no ar. `server/Leaderboards.luau` agora ignora e não grava mais esses ids. Vale quando publicar.
- Etapa 1 (tutorial no celular): feita.
- Etapa 2 (avisos e textos cortados no celular): feita. AUTO OPEN entra na linha do BUY. "Mini Black Hole" agora em 2 linhas (nao visto em tela); faixa das orbs x nome do tornado so visto no tamanho atual.
- Etapa 3 (PC): feita (PULL, SKIP LVL some com XP cheio). 44 e 22 com o coordenador.
- Etapa 4 (largura das janelas): feita (`UiConfig.WindowSpan`). No celular so cresce, para manter texto >= 12 px e toque >= 44 px.
- Pedido do usuario (27/12): tela de morte mostra so `You lost X XP`.
- Etapa 5 (fotos): dispensada pelo usuario, que confere.
