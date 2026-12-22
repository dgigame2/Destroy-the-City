# Cores que levam à compra: regras para as UIs do jogo

Feito em 21/12/2026. Complementa `ESTUDO-CORES-UI.md` (papéis de cor da interface toda).
Limite honesto: vídeos mostram o que os jogos fazem, não quanto vendem. Nenhuma fonte prova que uma cor vende mais;
o que se repete é contraste e destaque. Só um teste no próprio jogo confirma ganho.

## O que foi visto

| Fonte | Observação |
|---|---|
| [Pet Simulator 99, Koi3968](https://www.youtube.com/watch?v=sfhJ_cJjPek) (2:16, 5:57) | Cada passe tem fundo de uma cor. Botões de preço dos pacotes são verdes. Item já comprado perde o botão e mostra "Owned" com check. |
| [Pet Simulator 99, ItsMeSenjou](https://www.youtube.com/watch?v=KHKDneLrAic) | Uma oferta grande no topo ("Top Seller"), passes menores embaixo em grade. Mesma cor de produto em todo lugar. |
| [Clash Royale, NyteOwl](https://www.youtube.com/watch?v=SNP_m0zWcZ4) (12:05, 12:21) | Tela azul escura; só a ação principal é amarela. O pacote pago usa roxo escuro e os itens ficam claros em cima. |
| [Vox, How free games are designed to make money](https://www.youtube.com/watch?v=fKK9nVLvhGM) (2:33) | Candy Crush e Clash of Clans: painel neutro e um único botão verde com o preço. Também mostra as práticas a evitar: moeda que esconde o preço real, medo de perder, preço por perfil. |
| [Kole Jain, 7 Color Mistakes](https://www.youtube.com/watch?v=EOcY3hPMQkk) | Regra 60/30/10: 60% neutro, 30% secundária, 10% destaque. Cor demais tira a atenção de tudo. Fundo escuro, cartão um pouco mais claro. |
| [MoseyTube77, monetização Roblox](https://www.youtube.com/watch?v=-PoyiiGhoNo) | Trata de preço e de deixar a loja visível; não fala de cor. |
| [Game Developer, IAP Merchandising parte 2](https://www.gamedeveloper.com/game-platforms/the-iap-merchandising-playbook-part-2-visual-hierarchy) | Três níveis: (1) arte, título e botão; (2) benefícios; (3) letra miúda. Fundo que compete com ícones deve ser apagado. Selos de valor em excesso se anulam. |
| [Omniconvert](https://www.omniconvert.com/blog/color-persuasion/) (lido só no resumo da busca) | Nos testes famosos de vermelho contra verde, venceu o contraste com a página, não a cor em si. |

## Regras

1. **Verde vivo = comprar com Robux, e só isso.** Equipar é ciano, Scrap é laranja, prêmio grátis é menta.
2. **O botão é o ponto mais claro do cartão.** Fundo escuro e saturado; contraste botão/fundo de 3:1 ou mais.
3. **Cada produto tem uma cor própria**, a mesma no HUD e na loja. Nenhum fundo de oferta é verde.
4. **Blocos de benefício são discretos**: tom escuro da cor do cartão, sem outra cor competindo.
5. **Um destaque por seção.** Dourado no próximo passo do Forever XP; não em tudo.
6. **Preço e símbolo de Robux dentro do botão**, texto escuro sobre verde (4,5:1 ou mais).
7. **Três estados que não se confundem**: BUY verde, OWNED menta escuro, COMING SOON/bloqueado cinza.
8. **Brilho só na arte**, nunca no preço; para com movimento reduzido.

## Não fazer
Contagem falsa, desconto ou "BEST VALUE" sem conta que prove, preço ou chance escondidos, botão bloqueado mais chamativo
que o botão real, vermelho para apressar.

## Onde está no código
Cores: `Config/ShopPalette.luau` (`Offer`, `Starter`, `Owned`, `*Tile`) e `Config/OfferPalette.luau` (medalhas do HUD).
Cor de cada passe: `Theme` em `Config/MonetizationConfig.luau`. Contraste: `tests/ShopPalette.spec.luau`.
