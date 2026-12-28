# Plano: melhorias a partir da review (27/12/2026)

Situação: questionário respondido em 27/12. Nada implementado ainda.

## O que o usuário já decidiu
- `TOO STRONG` vira `TOUGH`.
- Contorno amarelo: aceita a sugestão (acende tudo por perto).
- Objects aparecem antes do 1º rebirth, com um momento próprio que ensina o objeto inteiro.
- 2º slot: rebirth 5 -> rebirth 3. Gears ficam no rebirth 2 (já é assim).
- PULL maior, com alcance definido, cone no chão e pessoas arrastadas.
- Mapa: rever a luz e trabalhar as transições entre as áreas.
- Reavaliar os modelos de todos os tornados e deixar as skills mais únicas.
- Alguns objetos ganham skill própria em outra tecla (G) e em um botão no celular.
- UI pouco consistente fica por último.

## O que o jogo faz hoje
- **TOO STRONG:** só um texto na barra de vida (`TargetBars.luau`). A construção acima da forma recebe 20% do dano por classe de diferença, então quebra devagar.
- **Contorno:** durante o tutorial acende tudo que o nível quebra. Depois, fora da região indicada, acende tudo na direção dela e só 1 de cada 4 construções nos outros lados. É isso que parece defeito.
- **Objects:** travados até o rebirth 1 no servidor: não caem, não equipam e não dão bônus. O 1º rebirth pede chegar ao nível 14.
- **2º slot:** de graça no rebirth 5, ou comprado antes por Robux. Quem compra o slot e depois chega ao rebirth do slot grátis não ganha outro: já é assim hoje, mas com rebirth 3 acontece mais cedo.
- **PULL:** cone de cerca de 120°, alcance de 1,5 raio + 6 studs (15 studs no começo). Segurar aumenta até 1,5x. Só quem já está dentro do cone é puxado. O cone não aparece no chão. O mesmo alcance vale no PvP.
- **Skills:** cada uma das 14 formas já tem a sua. Três têm ideia parecida (puxar para um centro): Vortex Slam, Spiral Devastation e Black Hole.
- **Efeitos dos objetos:** dos 33 objetos, 18 têm efeito de ataque ou defesa que dispara sozinho e 15 dão só bônus fixo. Nenhum tem botão.
- **Tecla G:** livre. Usadas hoje: Q, R, F, B, J e o clique.
- **Modelos:** existem versões novas de Breeze, Dust Devil e Tornado em pastas `aprovado` dentro de `assets/`. Para o Breeze novo há registro de que o usuário pediu para não aplicar ainda (23/12).
- **Luz:** sol de fim de tarde, brilho 2,1, saturação +0,34, contraste +0,2 e chão, ruas e calçadas claros. A soma disso explica o "claro demais" e parte do aspecto de massinha.

## Etapas

**28/12: etapas 1 a 4 feitas no código.** Testes não rodados; falta conta nova e 2 jogadores. O cartão NEW OBJECT usa o ícone, não o modelo 3D. O PULL da etapa 2 virou círculo em volta do tornado e puxa enquanto segura (28/12).

### Etapa 1: correções pequenas
1. `TOO STRONG` -> `TOUGH` (texto e tabela de tradução, se o texto estiver nela).
2. Contorno: depois do tutorial, acende tudo que dá para quebrar por perto, sem o "1 de cada 4".
3. 2º slot no rebirth 3: `WindConfig.SecondSlotRebirth`. O texto `OR 5` da janela já lê esse número. Conferir textos da loja e testes.

### Etapa 2: PULL que se entende
1. Cone desenhado no chão enquanto segura, crescendo com a carga até o alcance máximo.
2. Alcance maior só contra cidade, pessoas e orbs. O PvP fica com o alcance de hoje. Se o cone desenhado for o maior, ele passa do alcance no PvP: marcar os dois limites ou explicar.
3. Pessoas, destroços e orbs dentro do cone são arrastados até o tornado. As orbs dão XP: quem decide a coleta é o servidor, e o ritmo de nível precisa ser recalibrado.
4. O desenho do cone usa os mesmos números do servidor: o que está dentro é o que é atingido.
5. Limites por qualidade gráfica, para não pesar no celular.

### Etapa 3: apresentar o objeto antes do 1º rebirth
Momento sugerido: nível 5. O nível 4 já tem evolução e volta dos menus, e o 8 tem outra evolução; o 5 fica livre.
1. Cartão "NEW OBJECT" com o objeto em 3D e uma frase do que ele faz.
2. Seta para OBJECTS e para EQUIP (as setas que já existem).
3. O objeto é o Hydrant. Ele gira em volta do tornado e o jogo aponta uma construção para ver o efeito. Quando a etapa 4 estiver pronta, a apresentação ensina também o G.
4. Frase final: mais objetos no 1º rebirth.
5. Servidor: antes do rebirth 1 vale só esse objeto. Caixas, Scrap e quedas continuam no rebirth 1.
6. Entregue uma única vez por conta, sem mexer na trava de sessão nem na regra de "load que falhou nunca salva".

### Etapa 4: skill de objeto (G)
Regra do usuário: só um objeto com skill equipado por vez, e um objeto com skill por caixa.
1. Os outros slots aceitam só objetos sem skill. Ao equipar um segundo com skill, ele troca com o primeiro e avisa.
2. Proposta de objeto por caixa: Public Works = Hydrant, Airport = Plane, Industrial = Oil Tank, Harbor = Cargo Ship, Ocean = Submarine, Metropolitan = Skyscraper, Aerospace = Rocket, Ultimate = Meteor. Neighborhood e Financial só têm objetos de bônus: um de cada precisa ganhar skill (sugestão: Car e Bank Vault).
3. Começar com Hydrant, Plane e Car; testar; depois os outros.
4. Tecla G no PC (trocável no Settings), botão próprio no celular perto da skill e um botão no controle.
5. O servidor confere objeto equipado, recarga e alvo.
6. Contas que já têm dois desses objetos equipados: manter o primeiro e desequipar o outro, sem perder o objeto.

### Etapa 5: luz do mapa
Três versões fotografadas no mesmo lugar para o usuário escolher. Muda só números; a planta não muda.

### Etapa 6: UI consistente
A review quis dizer que as telas não parecem do mesmo jogo: botões, cores, fontes, bordas e tamanhos mudam de uma janela para outra. Fazer fotos de todas as janelas, listar as diferenças e padronizar.

## Ordem
1 -> 2 -> 3 -> 4 -> 5 -> 6. O usuário publica só com tudo isso pronto.

## Atualização seguinte (fora desta)
- Tornados: reavaliar os modelos das 14 formas. Os modelos novos de Breeze, Dust Devil e Tornado não entram: ficam os atuais.
- Skills: refazer o visual de todas e a mecânica de algumas, começando pelas três parecidas.
- Mapa: transições entre as áreas e menos objetos soltos.

## Respostas do questionário (27/12)
1. Contorno: tudo por perto. 2. Primeiro objeto: Hydrant. 3. PULL maior: só cidade e pessoas. 4. PULL arrasta pessoas, destroços e orbs. 5. G: um objeto com skill equipado por vez, um por caixa. 6. Skills e tornados: próxima atualização. 7. Modelos: ficam os atuais. 8. Publicar só com tudo pronto. 9. Mapa: só a luz por agora.
