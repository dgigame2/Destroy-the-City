# Caixas nas UIs (21/12)

Três agentes leram o código. Nada foi visto no jogo e nada foi alterado.
Gravidade: 3 = muito estranho, 2 = incomoda.

## Causa

Todo bloco pintado ganha fundo, textura de quadradinhos, contorno grosso e faixa escura embaixo
(`Style.luau`: `Style.paint` / `Style.block`; usados por `Menu.block` e `Hud.block`).
Quando um bloco fica dentro de outro, vira "caixa dentro de caixa".

## Os casos

| Tela | O que aparece | Onde | Grav. | Correção |
|---|---|---|---|---|
| Starter Pack | Cada item (Scrap, Gears, slot...) na sua caixa | `StarterCard.luau:108` | 3 | Lista sem fundo |
| Starter Pack | Faixa 2x XP, moldura da arte e selo ONE-TIME em caixas | `StarterCard.luau:140, 166, 179` | 2 | Texto e arte soltos |
| Shop, bundles | Cada bônus numa caixinha | `ShopMenu.luau:290` | 3 | Lista sem fundo |
| Shop, Limited Stock | Painel em volta da barra e do texto | `ShopMenu.luau:315` | 3 | Título e barra direto no card |
| Shop, Forever XP e títulos | Cadeado numa caixa; título numa cápsula | `ShopMenu.luau:443, 563` | 2 | Cadeado e texto soltos |
| Daily | STREAK com moldura própria | `RewardsMenu.luau:106` | 3 | Barra fina, texto em cima (já pedido ao agente do Daily) |
| Daily | Faixa só para "DAY N" em cada card | `RewardsMenu.luau:86` | 2 | Texto direto no card |
| Index | Barras HP / DAMAGE / SPEED / SIZE com trilho em caixa | `IndexMenu.luau:173` | 3 | Barra plana, sem moldura |
| Index | Faixa roxa da skill com ícone de dano | `IndexMenu.luau:194` | 3 | Texto e ícone sem fundo |
| Objects, caixas | Card, cabeçalho azul, selo e nome empilhados | `WindClient.luau:1513` | 3 | Nome direto no card |
| Objects | Cabeçalho dentro da janela; preço numa caixa dentro do slot | `WindClient.luau:532, 640` | 2 | Só texto |
| Objects, resultado | Painel extra e borda dupla | `WindClient.luau:1121` | 2 | Um contorno só |
| Settings | Cada opção na sua caixa, com controles em outra caixa | `SettingsMenu.luau:31, 61, 188` | 2 | Linhas com divisor fino |
| Quests (HUD) | Painel azul-escuro com faixa laranja dentro | `QuestHud.luau:99, 200` | 2 | Tirar o painel de trás |
| Tutorial | Pílula escura atrás do texto | `TutorialClient.luau:160` | 2 | Só o texto com contorno |
| PvP | Texto da vida dentro da barra | `PvpClient.luau:341` | 2 | Conferir no jogo |

## Recomendação

Regra única: **caixa só no que é clicável ou no card principal**. Barra, texto, preço e bônus ficam sem fundo.

1. Criar no `Style` a opção "sem caixa" e aplicar primeiro nos casos de gravidade 3.
2. Conferir no Play e só então fazer os de gravidade 2.

Mudar o contorno em `Style` para o jogo inteiro é mais rápido, mas também muda botões; não recomendo.
