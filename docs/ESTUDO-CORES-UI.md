# Cores de monetização no Roblox: estudo visual para Disaster Evolution

## O que foi observado
Amostra qualitativa de três frames de vídeos públicos de gameplay. As cores abaixo referem-se às telas mostradas, não necessariamente à versão mais recente. Não há dados de vendas, testes A/B ou evidência de que determinada cor aumente compras.

| Jogo / evidência | Cores que aparecem | O que levar para Disaster Evolution |
|---|---|---|
| [Dress to Impress, High Fashion Gamer, 08:22](https://www.youtube.com/watch?v=GPQ3pbCj7HY&t=502s) | Loja e navegação rosa-magenta; dourado nas molduras, na coroa VIP e nos botões de compra; fitas 'OWNED' tornam a posse inequívoca. | Dê personalidade aos produtos com moldura, arte e selo; não dependa da cor para mostrar posse. Aqui, vale separar o dourado de prestígio do verde da compra para não dar duas funções à mesma cor. |
| [Pet Simulator 99, NightFoxx, 06:33](https://www.youtube.com/watch?v=u-lwqXo1Klc&t=393s) | Pack laranja, botão Robux verde-lima, blocos 'FREE' cinza nesse frame, faixa de progresso roxa; o botão exibe moeda e preço juntos. | Deixe o botão pagável consistente entre ofertas. Separe progresso de preço. Não copie o 'FREE' atrás de etapa paga nem a pressão de contagem regressiva. [Corroboração da loja oficial](https://www.biggames.io/post/pet-simulator-99-update-105). |
| [Blox Fruits, NexBlox, 00:40, build de 2022](https://www.youtube.com/watch?v=z1isU-D903A&t=40s) | Cabeçalho/rodapé pretos, linhas cinza, botões amarelos, texto vermelho 'Out of Stock' e aviso explícito de substituição da fruta atual. | Mantenha as informações neutras para comparação e identifique bloqueio, posse e consequências por texto/ícone. Vermelho fica reservado para perda/erro real, sem urgência artificial. |

## Paleta-base proposta
A interface continua stud-themed. Use contorno forte e gradientes discretos; o produto pode mudar a cor da arte e da moldura, não o significado do botão.

| Papel | Fundo / texto | Contraste sólido |
|---|---|---:|
| Fundo geral / borda | #0D1A31 / contorno #08111F | — |
| Painéis, cartas, títulos | #17335C / #F5F8FF | 11,87:1 |
| Descrição e metadados | #17335C / #BBD2F1 | 8,17:1 |
| Comprar com Robux | #A8E84B / #132609 | 10,93:1 |
| Seleção, equipar e atalhos | #72D5FF / #07182C | 10,78:1 |
| Scrap, prêmio e prestígio | #FFD36E / #101726 | 12,62:1 |
| Rebirth, raridade e utilidade | #4A287B / #E5D6FF | 8,19:1 |
| Bloqueado/indisponível | #4E607A / #E4ECFA | 5,39:1 |
| Erro, aviso de perda ou falha | #681E31 / #FFC3C7 | 7,63:1 |
| Identidade Candy Swirl | Creme #FFE7C8, rosa #F65AA6, menta #72EAC0 | Acentos sem texto pequeno |
| Identidade Galaxy Dragon | Roxo #9A65F2, lavanda #D1A9FF, azul escuro #241848 | Acentos sem texto pequeno |

### Aplicação
- **Shop/Offers:** verde-lima somente para compra disponível nesse contexto; preço inclui o ícone Robux e o número no mesmo botão. Uma oferta desabilitada não parece clicável. Possuído mostra estado e pode oferecer uma ação separada de equipar; não troque compra por um verde parecido sem rótulo.
- **HUD/Index/Skins/Objects:** ciano para navegação e equipar; ouro para Scrap e recompensa; roxo para Rebirth, mantendo arte real das formas e seus ícones. Ações em legendas explícitas, sem depender só da cor.
- **Celular/controle:** texto pequeno com meta de 4,5:1; componentes essenciais e foco com meta de 3:1. Reavalie no ponto mais desfavorável de cada gradiente e com os studs reais, em lugar de assumir que os valores sólidos certificam o render. [W3C, contraste de texto](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum) e [contraste não textual](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast).
- Rejeitar urgência fictícia, um cinza tão escuro que some com o cadeado, misturar moeda virtual com Robux, ou usar dourado chamativo para esconder requisitos. Cor não é promessa de aumento de receita.

## Plano de adoção em Disaster Evolution

| Superfície | Regra |
|---|---|
| Shop, Admin, Gamepasses, Bundles | Preservar a identidade já aprovada. Usar verde #53E878–#2BC45D com tinta #071A12 para compra disponível em Robux. Dourado e paletas Candy/Galaxy pertencem à arte, não à moeda. Admin usa os mesmos estados. Para Forever XP indisponível, cadeado central, sem preço. Estoque verdadeiro: faixa ciano mais número. |
| Starter Pack e Skip Evolve | Manter a medalha original; destacar só o preço disponível. Precificação, produto e comportamento dos cliques não mudam. |
| Paintball no HUD e no preview | Menta #82DFCC–#4EB99F e texto escuro #071A12. Texto FREE SKIN, tempo antes de liberar, CLAIM depois. Setas ciano; estados cinza/OWNED são distintos; as 14 formas permanecem coloridas. |
| Index, objetos, formas, skins e configurações | Painel #17335C–#101D32, texto #F5F8FF, dados passivos azul-ardósia, aba ativa também marcada por traço. Preservar cor de raridade, arte, etiquetas, configurações e scroll. |
| Quests, Daily Rewards, Scrap e Gears | Dourado #FFD36E no prêmio e menta no concluído, nunca ícone Robux; ciano para orientação/navegação. |
| HUD de gameplay, pausa, tutorial e avisos | Preservar vermelho de vida/dano, roxo de Skill/Rebirth, ciano de XP/ataque e dourado no Evolve. Manter as identidades de risco, segurança, placar e raridade existentes; usar fundo escuro e sinal redundante. |

Validação: build Rojo, StyLua e suíte Luau. A revisão visual deve comparar 360×640, 844×390 com área segura, tablet e PC, em céu claro e cidade escura, com toque, teclado e controle. Não é um teste de conversão. Não alterar mapas, VFX, layout, preços, estoque nem regras.

