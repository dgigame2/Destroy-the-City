# Plano: melhorias da review da Alone Studios (28/12/2026)

Situação: as 8 etapas foram publicadas em 28/12 (versão 913). Andamento no fim do arquivo.

## O que o usuário decidiu
- O que o avaliador não achou (chances, prêmios do rebirth, PULL, sons) tem que ficar mais óbvio.
- Rebirth não volta mais ao nível 1: rebirths 1 e 2 voltam no 4, 3 e 4 no 8, 5 e 6 no 12, 7 em diante no 15.
- Diversão dos primeiros 2 minutos: objects e skills.
- OBJECTS, CRATES e INDEX abrem no nível 5, apresentados um por vez. Só Gears fica para o rebirth 1 (hoje é no 2).
- Quests: 1 meta grande por vez até o rebirth 1; depois as 3 de hoje, com alvos concretos.
- Prédio em pedaços, sugado no mesmo sentido em que o tornado gira, até sumir dentro dele.
- Auto evolve grátis 1,5 s depois de a barra encher. Game pass de 99 Robux: na hora, com animação curta.
- PULL não vai para o E; tem que ficar mais claro.
- NPCs variados.
- 3 bots (fraco, igual e forte) quando o servidor está vazio, marcados como BOT.

Confirmado no código: o nível 15 é o Hurricane. O Typhoon é o 16.

## O que o código mostra hoje
- **Quests:** 3 por vez, só depois do rebirth 1, com textos genéricos ("Destroy 30 buildings").
- **Prédio:** separa por cor, e todas as paredes são uma peça só. No Low cai inteiro.
- **Giro:** pelas contas do código, a peça engolida gira ao contrário do corpo do tornado (`Swallow.Direction = 1`). Falta confirmar no Studio, forma por forma.
- **Prêmios:** a janela do rebirth já mostra XP, dano, nível e forma, mas só abre na hora de fazer.
- **NPCs:** o visual genérico só entra com zero amigos.
- **PvP:** servidor e telas trabalham só com jogadores reais. Por isso os bots são a parte mais cara.

## Etapas

### 1. Começo do jogo
1. Encurtar as barras dos níveis 1 a 4 para o jogador comum chegar ao 5 em cerca de 1:30. O avaliador levou uns 20 min até o rebirth e a simulação previa cerca de 6: calibrar com tempo de jogo real, não só com o simulador.
2. No nível 5, um passo por vez, e o próximo só entra quando o anterior termina ou depois de 20 s:
   HYDRANT -> usar o G -> CRATES com a primeira caixa de graça -> INDEX.
3. Servidor: objetos e a caixa Neighborhood abrem no nível 5 e continuam abertos depois do rebirth. Scrap passa a cair desde aí.
4. A primeira caixa de graça substitui os 500 Scrap do rebirth 1. Entregue uma vez por conta.
5. Starter Pack: hoje quem compra com 0 rebirths ganha o rebirth 1 para abrir OBJECTS. Passa a só abrir OBJECTS.

### 2. Quests
1. Até o rebirth 1, uma faixa grande no topo com a meta atual, a barra e o prêmio. Paga sozinha e troca pela próxima.
   Exemplo: SMASH 5 HOUSES -> EAT 10 PEOPLE -> USE PULL 3 TIMES -> SMASH 10 CARS -> USE YOUR SKILL 3 TIMES -> REACH LVL 8.
2. Antes do nível 5 o prêmio é XP em dobro por 30 s; depois, Scrap.
3. Depois do rebirth 1: as 3 quests, com casas, carros, pessoas e árvores no lugar de "buildings" e "small objects".
4. A meta só pode pedir o que o nível do jogador já quebra e o que existe perto dele.

### 3. Destruição
1. Cada prédio se parte em telhado, pedaços de parede e base, com as cores dele, usando peças reaproveitadas. Tetos: Low 4 pedaços, Medium 8, High 12.
2. Sucção: as peças se soltam de cima para baixo, dão a volta no sentido do tornado, aceleram, encolhem e somem dentro dele.
3. Som e tremida por tamanho: objeto pequeno curto e agudo; prédio grande grave e com tremida mais forte.
4. Amostra antes de espalhar: uma casa e um prédio no Studio, com 3 versões de som. Só segue com o OK do usuário.

### 4. Evolve
1. Grátis: evolui sozinho 1,5 s depois de a barra encher. O botão e o R continuam para quem quiser antes. Opção de desligar no Settings.
2. Pass FAST EVOLVE, 99 Robux: na hora, metade da animação e um brilho próprio.
3. O tutorial deixa de mandar apertar EVOLVE. O rebirth continua manual.
4. O usuário cria o pass no site e passa o ID. Até lá aparece SOON.

### 5. Rebirth
1. Nível de volta: 4, 4, 8, 8, 12, 12 e 15 do rebirth 7 em diante. Medir de novo a duração dos ciclos, porque ficam mais curtos.
2. A partir do nível 10, faixa com o próximo prêmio: "4 LEVELS TO REBIRTH: HURRICANE + GEARS".
3. Janela do rebirth: mostrar também "YOU START AT LVL 4", a caixa nova e o slot.
4. Prêmios de cada rebirth (o que está em **negrito** é novo; todos já dão +1 nível, 1,6x XP e +10% de dano):

| Rebirth | Forma | Caixa que abre | Destaque |
|---|---|---|---|
| 1 | Hurricane | | **Gears**, **volta no nível 4** |
| 2 | Typhoon | Public Works | **1 caixa nova grátis** |
| 3 | Ash Twister | Airport | 2º slot, **volta no nível 8** |
| 4 | Firenado | Industrial | **1 caixa nova grátis** |
| 5 | Reefbreaker | Financial | **volta no nível 12** |
| 6 | Maelstrom | Harbor | **1 caixa nova grátis** |
| 7 | Twin Vortex | Ocean | **volta no nível 15** |
| 8 | Void Storm | Metropolitan | **1 caixa nova grátis** |
| 9 | Obsidian Fang | Aerospace | **1 caixa nova grátis** |
| 10 | Magma Titan | Ultimate | nível sem limite |

A caixa grátis por rebirth foi tirada pelo usuário em 13/12. Aqui ela volta só nos rebirths sem outro destaque, e precisa do OK dele.

### 6. O que ninguém percebe
1. PULL: a placa mostra o mouse e a palavra HOLD. Quem passa 45 s sem usar vê o lembrete de novo, até usar 3 vezes.
2. Chances: botão com a palavra CHANCES em cada caixa, antes do preço.
3. NPCs: no máximo metade com o visual de amigos; o resto sorteado entre 6 visuais genéricos.
4. Carro: achar as faces sobrepostas do vidro e afastar.

### 7. Bots
1. Entram para completar 3 tornados além do jogador; cada jogador real que entra tira um.
2. Fraco (2 a 3 níveis abaixo) foge. Igual briga. Forte (2 a 3 acima) persegue mais devagar que o jogador e desiste depois de alguns segundos.
3. Nenhum bot ataca quem está abaixo do nível 5, com escudo ou parado.
4. Etiqueta BOT no nome. Matar bot dá metade do XP e não conta no ranking nem em badges.
5. Uma lista única de tornados (jogadores e bots) troca as buscas por jogador no servidor e nas telas.
6. Servidor manda em tudo: movimento, dano e morte. Medir o peso no celular.

### 8. Fechamento
Testes escritos para a lógica nova, `lune run check fix` quando o usuário pedir, teste no PC, no celular, com 2 jogadores e com conta nova. Depois o usuário publica.

## Riscos
- Encurtar o começo e voltar em nível maior aceleram o jogo. As barras do fim podem precisar subir.
- Bots mexem no PvP inteiro. Se atrasarem, seguram todo o resto, porque sai tudo junto.
- Contas com rebirth não perdem nada: os objetos delas já estão abertos.

## Fora deste plano
Thumbnails, ícone, tela de carregamento e Daily. Prédio tremer antes de cair entrou depois, a pedido do usuário em 28/12.

## Andamento (28/12)
Etapas 1 a 8 no código, publicadas em 28/12 (versão 913). Relatório v2 todo aprovado; os comentários foram aplicados em duas rodadas e o relatório v4 foi todo aprovado. A janela QUESTS da etapa de quests foi trocada pela faixa do topo.
