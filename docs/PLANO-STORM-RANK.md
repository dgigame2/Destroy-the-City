# Plano: Storm Rank, a meta sem fim depois do rebirth 10

Data: 21/12/2026. É só plano: nada foi mudado no jogo. Base: `ESTUDO-ENDGAME-E-PAGINA.md`, seção 2, opção A.

**Como ler:**
- **[Código]** = está no projeto, com arquivo e linha. As linhas podem andar, porque outras sessões estão editando.
- **[Conta]** = saiu do simulador com os números do jogo. Não é medição de jogador.
- **[Estimativa]** = julgamento meu.
- "Barra" = a barra do nível 24, que hoje vale 231.000.000 de XP.
- Esforço: P (pequeno), M (médio), G (grande).

**Já decidido por você:** o rebirth 10 deve sair em 3 a 5 horas de jogo. O Scrap offline entra, com teto de 8 horas (outra sessão está fazendo).

## 1. Resumo

1. No rebirth 10 e nível 24, a barra passa a dar **1 Storm Rank** cada vez que enche. Nível, forma e rebirth não zeram.
2. **O XP atual não bate com 3 a 5 horas.** O jogador médio chega ao rebirth 10 em cerca de 39 min com os presentes atuais e 1h18 sem eles **[Conta]**.
3. **A maior causa é a orb.** Ela paga uma parte da barra, então aumentar a barra quase não a segura. Baixar a orb é o ajuste mais eficaz (seção 4.2).
4. **A curva do rank é definida em tempo.** Rank 1 em 3 min, rank 10 em cerca de 1 hora, rank 50 em 14 h e rank 100 em 52 h de jogo real **[Estimativa]**.
5. Prêmios: título, cor da aura, Gears em todo rank, Scrap a cada 10 e caixa a cada 25. **Nenhum dano, vida ou velocidade.**
6. No HUD não entra peça nova: "MAX FORM" vira "STORM RANK 7" e o círculo da direita, hoje escondido no fim, mostra o próximo prêmio.
7. Não precisa de remote novo. O XP já é todo do servidor.
8. Quatro pontos quebram algo se forem esquecidos: placa MOST XP, versão do save, REVIVE & EVOLVE e a quest "Evolve 1 time" (seção 8.4).

**Conflito a resolver:** o `AGENTS.md` diz que features novas estão congeladas até lançar. Este plano só anda se você abrir essa exceção (decisão 1).

## 2. Como é hoje

| O que | Onde [Código] |
|---|---|
| Rebirths 0 a 10, nível máximo 14 a 24 | `TornadoConfig.luau:11` |
| Barra do nível 24 = 231.000.000 | `TornadoConfig.luau:43` |
| O XP continua somando no máximo, sem uso | `Logic/Tornado.luau:76` |
| O XP ganho jogando entra por uma função só | `TornadoService.luau:91` (`give`) |
| O HUD mostra "MAX FORM" e o XP total | `TornadoClient.luau:1485` e `:1498` |
| Na última forma, o círculo da próxima forma some | `TornadoClient.luau:775` (`ring.Visible`) |
| Placas MOST XP e MOST KILLS | `LeaderboardConfig.luau:18` |

**O que o jogador perde ao chegar ao fim:** o rebirth era uma fonte grande de Gears, e ela acaba. Levar os 30 objetos a 5 estrelas só com Gears custa 4.315 (estudo de endgame, seção 2). Por isso Gears são o melhor prêmio repetido do Storm Rank.

## 3. Regras

1. **Quando abre:** rebirth 10 e nível 24. O primeiro enchimento da barra dá o rank 1.
2. **Subir é automático.** Não há botão. O EVOLVE existe porque muda a forma; aqui o corpo não muda, então pedir clique só atrapalha.
3. **O que sobra continua.** O XP além do custo entra na barra do rank seguinte. Um ganho grande pode dar vários ranks.
4. **O rank nunca desce**, nem com morte.
5. **Não dá força.** Sem dano, vida, velocidade, alcance, recarga ou XP extra. O PvP fica igual.
6. **Todo XP de jogo conta:** destruição, orbs, buffs, amigos, evento e multiplicadores já à venda.
7. **Compra direta não conta.** Nenhum produto dá rank nem enche essa barra.
8. **Tempo offline não conta.** O Scrap offline dá Scrap, nunca XP de rank.
9. **Morte em PvP:** continua a regra atual, perde 25% do XP da barra (`PvpConfig.luau:76`). No rank 100, o pior caso é perder 9 min de jogo **[Conta]**.
10. **Morte sem jogador (reset):** hoje ela zera a barra e, se a barra já estava em zero, tira um nível (`PvpService.luau:136`, `Logic/Pvp.luau:73`). No rank 100 seriam até 36 min perdidos **[Conta]**. Proposta: no Storm Rank, perder os mesmos 25% e nunca sair do nível 24.
11. **Se entrar um rebirth 11 ou forma nova depois:** o rank fica guardado e parado. O Storm Rank retoma no novo máximo.

## 4. Ritmo e curva de custo

### 4.1 O XP atual bate com 3 a 5 horas? Não

Momento em que o jogador médio faz o rebirth 10. Mediana de 3 partidas **[Conta]**:

| Versão | Rebirth 1 | Rebirth 10 com presentes atuais | Rebirth 10 sem presentes |
|---|---|---|---|
| **Jogo de hoje** | 3 min | **39 min** | **1h18** |
| Barras 3x maiores | 9 a 12 min | 1h43 | 2h24 |
| Barras 6x maiores | 14 a 24 min | 2h49 | 3h27 |
| Orb valendo 1/4 | **3 a 4 min** | 59 min | 2h08 |
| Orb 1/4 e barras 2x | 6 a 7 min | 2h34 | 3h34 |
| Orb 1/4 e barras 3x | 10 a 14 min | 4h35 | mais de 5h |

O relatório de retenção fala em 44 min porque conta até a última barra encher, já no nível 24.

**Quanto falta:** o simulador não abre menu, não morre e não para. Uso 60% do ritmo dele como jogador real **[Estimativa]**. Então 3 a 5 horas reais equivalem a **1h48 a 3 h no simulador**. O jogo de hoje precisa ficar 3 a 5 vezes mais lento com os presentes atuais.

### 4.2 O que ajustar para chegar lá

1. **Baixar a orb primeiro.** Com 1/4 do valor e sem presentes, o rebirth 10 vai para 2h08 no simulador, cerca de 3h30 reais. O primeiro rebirth quase não muda.
2. **Não resolver só com barra maior.** A orb paga uma parte da barra, então cresce junto. Com barras 6x maiores, o primeiro rebirth sai de 3 para 14 a 24 min, o que é ruim para quem acabou de entrar.
3. **Depois medir os presentes novos.** Você pediu 1,5x no começo e 2x no fim. O resultado deve cair entre as duas colunas da tabela.
4. **Se ainda faltar, subir só as barras do nível 15 em diante.** Isso não mexe no primeiro rebirth.

Isto é calibração do jogo principal, não do Storm Rank. **Deve vir antes**, porque muda o número base da curva. Nas versões mais lentas, algumas partidas do simulador travaram ou passaram de 5 h; trate esses valores como direção.

### 4.3 XP por hora no nível 24

Uma hora de jogo já no rebirth 10, 3 partidas por perfil, mediana **[Conta]**:

| Perfil | Hoje, sem presentes | Hoje, com presentes (1ª hora) | Com orb valendo 1/4, sem presentes |
|---|---|---|---|
| Lento | 35 barras/h | 59 barras/h | não rodei |
| Médio | 33 barras/h | 60 barras/h | 11 barras/h |
| Rápido | 32 barras/h | 54 barras/h | não rodei |

- **Hoje perto de 90% do XP do fim vem das orbs.** Elas dão 27 a 34 barras por hora; destruir dá 2 a 5.
- **O motivo:** a orb comum paga 0,4% da barra, a rara 1,2% e a épica 3,5% (`OrbConfig.luau:59`, `:73`, `:87`). São 4.000 a 5.000 orbs por hora no simulador.
- **O bônus de rebirth já está na conta.** É 1,6 elevado a 10, ou 110x, só na destruição (`Logic/Tornado.luau:62`).
- **Parado não rende.** Um teste sem andar ficou em 0,00 barra por hora.
- **A orb não encarece junto com o rank.** Ela usa a barra do nível (`OrbService.luau:298`). Mantenha assim: se usasse o custo do rank, todos os ranks levariam o mesmo tempo.

### 4.4 Fórmula

```
custo do rank n = Base x mínimo(1 + 0,2 x (n - 1), 21)
total até o rank N (N até 101) = Base x (N + 0,1 x N x (N - 1))
do rank 102 em diante, cada um soma 21 x Base
```

**A Base é o único número que muda quando o ritmo do jogo muda:**

| Situação | Base | Em XP |
|---|---|---|
| Jogo de hoje (33 a 35 barras/h) | 1 barra | 231 milhões |
| Orb valendo 1/4 (11 barras/h) | 1/3 de barra | 77 milhões |
| Outra calibração | barras por hora do simulador ÷ 34 | medir de novo |

Assim os tempos abaixo continuam valendo. No HUD, a barra cheia sempre é 1 rank.

### 4.5 Tempo até cada rank

| Rank | Custo deste rank | Total | Simulador, sem buff **[Conta]** | Simulador, 2x dos presentes **[Conta]** | Jogador real, sem buff **[Estimativa]** |
|---|---|---|---|---|---|
| 1 | 1,0 Base | 1 | 2 min | 1 min | 3 min |
| 10 | 2,8 | 19 | 33 min | 20 min | 54 min |
| 25 | 5,8 | 85 | 2,4 h | 1,5 h | 4 h |
| 50 | 10,8 | 295 | 8,4 h | 5,1 h | 14 h |
| 75 | 15,8 | 630 | 18 h | 10,9 h | 30 h |
| 100 | 20,8 | 1.090 | 31 h | 18,8 h | 52 h |
| 200 | 21,0 | 3.190 | 91 h | 55 h | 152 h |

São horas **depois** do rebirth 10. A coluna de 2x supõe buff no ritmo da primeira hora o tempo todo, e os presentes acabam.

**Por que combina com 3 a 5 horas:** o rank 10 custa cerca de 1 hora, um quarto do caminho até o rebirth 10. Dá para alcançar na mesma sessão ou na seguinte. O rank 50 pede mais umas três vezes o jogo inteiro, e o 100 é para quem ficou.

### 4.6 Por que essa curva

| Opção | Rank 10 | Rank 50 | Rank 100 | Avaliação |
|---|---|---|---|---|
| Custo fixo | 29 min | 2,4 h | 4,8 h | Rápido demais; o rank 100 perde o valor |
| +0,1 por rank, teto 11 | 41 min | 8 h | 28 h | Boa se você quiser algo mais leve |
| **+0,2 por rank, teto 21** | **54 min** | **14 h** | **52 h** | **Recomendada** |
| +0,3 por rank, teto 31 | 1h07 | 20 h | 75 h | Pesada para um jogo novo |

Tempos de jogador real **[Estimativa]**. O teto existe para o rank 300 não custar horas cada: do 101 em diante, cada rank custa cerca de 1 hora real.

### 4.7 Efeito dos multiplicadores

| Multiplicador | Vale em orb? | Efeito no Storm Rank |
|---|---|---|
| Orbs de buff, Storm Orb, presentes, login (`BuffXp`) | Sim (`OrbService.luau:305`) | Até 2x em tudo |
| Rebirth 10 (110x) | Não | Já está na conta |
| Objetos equipados, até +100% (`WindConfig`, `XpCap`) | Não | Só na parte de destruir |
| Amigos, até +50% (`TornadoConfig`, `Friend`) | Não | Só na parte de destruir |
| Derrubar tornado, +15% por 30 s | Não | Pequeno |
| Forever pago, de 2x a 20x (`MonetizationConfig.luau:216`) | Não | Ver abaixo |

**Baixar a orb aumenta a vantagem de quem pagou [Conta]:**

| Compra | Hoje | Com orb valendo 1/4 |
|---|---|---|
| Nenhuma | 1x | 1x |
| Forever 20x | cerca de 2,6x mais rápido | cerca de 5,5x |
| Forever 20x e Boost 2x | cerca de 4,5x | cerca de 10x |

O rank não dá força, então isso afeta só a placa e o prestígio. Mas é uma escolha sua (decisão 7).

## 5. Recompensas

### 5.1 Tabela

| Quando | Prêmio | Já existe? |
|---|---|---|
| Todo rank | +5 Gears | Sim, moeda atual |
| Ranks 10, 20, 30... | +3.000 Scrap | Sim |
| Ranks 10, 20... até 100 | Nova cor da aura | A aura existe, as cores são novas |
| Ranks 25, 50, 75, 100, 125... | 1 ULTIMATE CRATE grátis | Sim (`WindConfig.luau:161`) |
| Ranks 1, 10, 25, 50, 75, 100, 200 | Título novo | Novo |
| Rank 100 | Skin exclusiva (fase 3, opcional) | Nova |

Títulos sugeridos, na ordem: STORMBORN, THUNDERHEAD, SUPERCELL, TEMPEST, CATACLYSM, STORM KING, ETERNAL STORM.

Quando dois marcos caem no mesmo rank (50 e 100), os dois são pagos.

### 5.2 Conta da economia

Renda atual no nível 24: cerca de 22.000 Scrap por hora só de destruição **[Conta]**. A caixa Ultimate custa 16.000.

| Até o rank | Gears | Scrap | Caixas | Valor em Scrap | Extra sobre a renda do período |
|---|---|---|---|---|---|
| 10 | 50 | 3.000 | 0 | 3.000 | 25% |
| 25 | 125 | 6.000 | 1 | 22.000 | 41% |
| 50 | 250 | 15.000 | 2 | 47.000 | 25% |
| 100 | 500 | 30.000 | 4 | 94.000 | 14% |
| 200 | 1.000 | 60.000 | 8 | 188.000 | 9% |

- O prêmio pesa mais no começo e encolhe com o tempo.
- Quests e Scrap offline também dão renda e não estão na conta. Com eles, a porcentagem fica menor.
- **Gears:** 500 até o rank 100 são 12% dos 4.315 necessários. A cidade dá cerca de 12 por hora no fim (chance de 0,002 em 6.000 prédios) e o Storm Rank dá 16 por hora até o rank 100.
- **Caixa grátis não cria ciclo de Scrap.** Cópia de objeto já em 5 estrelas só devolve Scrap em caixa comprada (`Logic/Wind.luau:487`, `:507`).
- **Sem dobrar com passe.** O 2x GEARS promete "rebirths and drops" (`MonetizationConfig.luau:161`). Prêmio de rank é igual para todos.

### 5.3 Coleção à vista

O melhor uso dos Gears é subir estrelas. A tela do Storm Rank mostra "COLLECTION 12/30 AT 5 STARS", uma segunda meta que já existe e hoje não aparece.

### 5.4 Brilho no tornado

- O tornado com rebirth já tem fitas de aura coloridas (`TornadoConfig`, `RebirthFx`; `TornadoClient.luau:390`).
- `Tornado.rebirthColor` escolhe a cor por faixa (`Logic/Tornado.luau:173`). A mesma função serve para uma lista por rank.
- **Só a cor muda.** Sem partículas a mais nem tamanho maior. Não pesa no celular e não atrapalha a leitura do PvP.

### 5.5 Skin do rank 100 (opcional)

Quem está no Storm Rank é sempre Magma Titan, então a skin precisa de **um modelo só**, não de 14. O equipar de hoje só aceita bundle ou Paintball (`Logic/TornadoSkins.luau:12`) e teria de ser ampliado. Precisa de arte sua.

## 6. Telas

Os textos do jogo ficam em inglês, como hoje.

### 6.1 HUD do topo

| Peça atual | Hoje no fim | Com Storm Rank |
|---|---|---|
| Texto de baixo, à direita | MAX FORM | STORM RANK 7 |
| Texto da barra | XP 512,334,120 | XP 640M / 1.24B |
| Preenchimento | Cheio | Progresso até o próximo rank |
| Círculo da direita | Escondido | Ícone do próximo marco e "R25" |
| Botão EVOLVE / REBIRTH | Escondido | Continua escondido |

O círculo volta ao lugar que já era dele, e o analógico e o pulo não são tocados.

**Conta do texto na tela mínima (667x375):**
- O painel encolhe até 0,36 (`UiConfig.luau:113`). Texto de tamanho 34 vira 12 px, o mínimo do guia.
- "STORM RANK 100" tem 14 letras. No espaço atual, de 252 px, encolheria para cerca de 11 px.
- Solução: centro em 638 e largura 300. Com a folga, ocupa de 482 a 794. O divisor termina em 478 e o círculo começa em 806.
- No PC o círculo é maior e o painel tem 200 px a mais; refazer a conta lá.
- A largura por letra é estimada. Conferir no Device Emulator.

**Número curto:** a função do HUD só vai até milhões (`TornadoClient.luau:1262`). Usar `LeaderboardMath.short`, que faz bilhões e trilhões.

### 6.2 Subiu de rank

- **Rank comum:** o texto "STORM RANK 8" dá um salto e toca um som curto. Nada no centro da tela.
- **Marco:** aviso no lugar de sempre: "STORM RANK 25! SUPERCELL + ULTIMATE CRATE", com o clarão que já existe no rebirth.
- Vários ranks de uma vez viram **um** aviso só, com a soma.
- Com movimento reduzido ligado, só o texto muda.

### 6.3 Chegada ao fim

Na primeira vez no nível 24 com rebirth 10, um aviso: "STORM RANKS UNLOCKED: FILL THE BAR TO RANK UP". É o momento em que hoje o jogo parece acabar.

### 6.4 INDEX

A aba de rebirths já tem uma linha por rebirth (`IndexMenu.luau:283`). Abaixo do rebirth 10 entram:

1. Um cartão com rank, título, barra e próximo prêmio.
2. A lista de marcos, com os já ganhos marcados.
3. A linha da coleção em 5 estrelas.

Antes do rebirth 10, o cartão aparece travado: "REACH REBIRTH 10". Não há janela nem botão novo.

### 6.5 Título sobre o tornado

- Texto: "SUPERCELL 27".
- Já existem a etiqueta de nível e vida (`PvpClient.luau:610`) e a comprada, como VIP (`NameTags.luau:38`).
- Quem não tem etiqueta comprada: o título usa o lugar dela.
- Quem tem: a comprada ocupa de 29 a 51 px acima do ponto e o título vai de 55 a 77 px, com 4 px de folga.
- A opção que esconde etiquetas no SETTINGS também esconde o título.

### 6.6 Tela de morte

A tela usa a barra do nível e pode dizer "You had enough to EVOLVE" (`DeathScreen.luau:242`). No Storm Rank ela usa o custo do rank e diz "Lost X XP. Your Storm Rank is safe."

## 7. Ranking

- **A placa MOST XP já ordena por Storm Rank**, porque mais rank significa mais XP total. Não precisa de terceira placa.
- **Correção obrigatória:** o total soma as barras e o XP atual (`LeaderboardMath.luau:32`). Ao subir de rank, o XP sai da barra e o total cairia. Como a placa nunca aceita valor menor (`Leaderboards.luau:90`), o jogador ficaria parado nela. É preciso somar o XP já gasto em ranks.
- **Se as barras forem recalibradas**, os totais mudam de escala. Zerar a placa antes de lançar resolve.
- **Lista do Roblox (Tab):** tem Level, Rebirths e Kills (`Leaderboards.luau:55`). Dá para somar "Storm". Conferir em celular se a quarta coluna aparece.
- **Coroa do maior tornado:** desempata por nível e rebirth (`Logic/Tornado.luau:186`). Entre jogadores no máximo ninguém leva. O rank pode ser o terceiro desempate.

## 8. Servidor, save e segurança

### 8.1 Fluxo

```
ganho de XP -> TornadoService.give
  soma o XP
  se está no rebirth 10 e nível 24:
    calcula ranks ganhos, XP que sobra e prêmios (Logic pura)
    credita Scrap, Gears e caixa no perfil
    grava o rank e o XP no mesmo perfil, sem espera no meio
    publica os atributos; o cliente só desenha
```

O rebirth já faz assim: saldo e progresso mudam juntos, antes de qualquer save (`TornadoService.luau:206`). O prêmio sai ao cruzar o rank, e o rank só sobe, então nada é pago duas vezes. Não é preciso guardar lista de prêmios pegos.

### 8.2 Save

- Um campo novo: `StormRank`, número inteiro, começa em 0.
- Entra em `Data`, `fresh`, `merge` e `publish` (`PlayerData.luau:52`, `:138`, `:155`, `:264`). O save copia o perfil inteiro, então o campo já vai junto (`:343`).
- Ao carregar, valor inválido ou negativo vira 0, e há um limite alto.
- **As duas proteções ficam como estão:** trava de sessão e "load que falhou nunca salva". O Storm Rank só altera o perfil por `PlayerData.get`, que não devolve nada se o save não carregou ou está fechando (`:465`).
- **Salvar logo nos marcos** de 10 e 25, como o rebirth faz. O resto fica no salvamento automático de 30 segundos.

**Versão do save de 2 para 3 (importante).** Um servidor antigo ainda aberto não conhece o campo e o apagaria ao salvar. O jogo já recusa save de versão maior (`PlayerData.luau:300`), então subir a versão protege o rank. O preço: se você voltar o jogo para a versão anterior, quem já jogou na nova não entra. Publique e encerre os servidores antigos juntos.

O Scrap offline também mexe no save. **As duas sessões precisam combinar a versão**, para subir uma vez só ou em ordem.

### 8.3 XP já acumulado no nível 24

O XP parado continua no perfil. No primeiro ganho de XP depois da atualização, a regra converte tudo pela curva normal, sem código de migração.

| XP acumulado (com Base de 1 barra) | Vira |
|---|---|
| 1 barra | Rank 1 |
| 10 barras | Rank 6 |
| 50 barras | Rank 18 |
| 100 barras | Rank 27 |
| 1.000 barras | Rank 95 |

O custo crescente já segura o exagero, e é o rank que a pessoa teria se o sistema existisse desde o começo. Contas de teste que usaram `/xp` com números enormes devem ser zeradas antes de lançar.

### 8.4 Pontos que quebram se forem esquecidos

| Ponto | Problema | Correção |
|---|---|---|
| Placa MOST XP | O total cai ao subir de rank | Somar o XP gasto em ranks |
| REVIVE & EVOLVE | No máximo, ele **enche a barra do nível** (`TornadoService.luau:161`, `:422`). Seria comprar até 1 barra | No Storm Rank, pagar em Scrap, como já faz quando não há o que pular |
| Bônus por derrubar tornado | É negado com a barra do nível cheia, porque o XP "não servia" (`PvpReward.luau:68`) | Liberar: agora serve |
| Quest "Evolve 1 time" | No nível 24 com rebirth 10 não dá para cumprir, e ela ocupa uma das 3 vagas (`RetentionConfig.luau:103`). **Já acontece hoje** | Subir de rank conta; texto "Evolve or rank up 1 time" |
| Aura | Só atualiza se mudar nível, rebirth ou skin (`TornadoClient.luau:566`) | Incluir o rank |
| Morte por reset | Zera a barra e pode tirar o nível | Regra 10 da seção 3 |
| Quests de encher barra | Usam a barra do nível | Manter; não ligar ao custo do rank |

### 8.5 Antiexploit

- **Nenhum remote novo.** O cliente não pede rank, não informa XP e não escolhe prêmio. Atributo mudado no cliente não chega ao servidor.
- **Orbs:** posição, coleta e valor já são do servidor (`OrbService.luau:356`).
- **Programa que anda em círculos** renderia, porque a orb nasce em volta do jogador. Como o rank não dá força, o dano fica na placa. Baixar a orb também reduz isso.
- **Contas combinadas em PvP:** a morte não dá XP direto, só +15% na destruição por 30 s, com 120 s de intervalo por dupla.
- **Acompanhar:** hoje o normal é 35 barras/h, e 152 é o que calculei com Forever 20x e Boost, antes de buffs. Acima de 400 por muito tempo é suspeito **[Estimativa]**. Comece só registrando.
- **Valor inválido:** a conta recusa XP infinito ou não numérico e limita quantos ranks saem por vez. O resto sai no próximo ganho.

## 9. Métricas

Só com o Config, porque os passos já leem qualquer atributo do jogador (`AnalyticsConfig.luau:31`):

- **Funil novo "Storm":** Rebirth10, Storm1, Storm10, Storm25, Storm50, Storm100. Separado, para não mudar os números do funil `Progress`.
- **Scrap e Gears** dos prêmios já entram na conta de economia.

| Pergunta | Sinal bom | Se for mal |
|---|---|---|
| Quem chega ao rebirth 10 continua? | 80% chegam ao rank 1 | O aviso de chegada não foi entendido |
| O ritmo está certo? | Metade chega ao rank 10 | Baixar a Base ou o passo |
| Volta no dia seguinte? | Quem tem rank volta mais que quem parou no rebirth 9 | Avaliar Maestrias |

As metas são **[Estimativa]**. Ajuste com os primeiros dados.

## 10. Monetização: só opções

Nada disto entra sem você decidir.

| Opção | Avaliação |
|---|---|
| Vender rank ou encher a barra | **Não.** Tira o valor do título e da placa |
| Multiplicadores de XP já à venda contam | **Sim.** Quem compra espera isso |
| Pacote visual com cores de aura | Possível depois, sem copiar as cores dos ranks |
| Trilha paga com prêmios extras por rank | Só com público no rank toda semana. Exige conteúdo novo |

## 11. O que muda em cada arquivo

**Config: `src/shared/Config/StormRankConfig.luau` (novo):** Base, passo (0,2), teto (21), limite de ranks por vez, prêmios, títulos e cores da aura.

**Logic pura: `src/shared/Logic/StormRank.luau` (nova)**

| Função | Faz |
|---|---|
| `open(level, rebirths)` | Está no máximo do jogo? |
| `cost(rank)` | XP para chegar a este rank |
| `spent(rank)` | XP total já gasto até este rank, para a placa |
| `settle(rank, xp)` | Novo rank e XP que sobra |
| `rewards(from, to)` | Soma de Gears, Scrap e caixas entre dois ranks |
| `title(rank)` / `nextReward(rank)` | Textos e próximo marco para a tela |
| `sanitize(valor)` | Limpa o que veio do save |

**Testes: `tests/StormRank.spec.luau` (novo)**
- Rank 1 custa 1 Base; ranks 101 e 300 custam 21; o custo nunca desce.
- `spent(100)` = 1.090 Bases.
- 1 XP a menos não sobe; XP exato sobe e sobra 0; ganho grande sobe vários.
- Subir em um passo ou em muitos dá o mesmo rank, XP e prêmio.
- Fora do nível 24 ou do rebirth 10 nada acontece.
- O rank 50 paga Gears, Scrap e caixa uma vez.
- NaN, infinito, negativo e texto viram valor seguro.
- O XP total da placa é igual antes e depois de subir.

Atualizar também os testes de `LeaderboardMath`, `PvpReward`, `Pvp`, `Analytics`, `Retention` e `Feedback`.

**Arquivos existentes**

| Arquivo | Mudança |
|---|---|
| `server/PlayerData.luau` | Campo, limpeza, atributo, versão 3 |
| `server/Match/TornadoService.luau` | Regra em `give`; REVIVE & EVOLVE; bônus de derrubar |
| `server/Match/PvpService.luau` | Morte por reset no Storm Rank |
| `server/Leaderboards.luau`, `Logic/LeaderboardMath.luau` | XP gasto em ranks; coluna Storm |
| `server/RetentionService.luau`, `RetentionConfig.luau` | Quest Evolve |
| `server/Match/DevCommands.luau` | Comando `/storm` |
| `AnalyticsConfig.luau`, `FeedbackConfig.luau` | Funil e som |
| `client/City/TornadoClient.luau` | HUD e cor da aura |
| `client/City/NameTags.luau` | Título |
| `client/City/DeathScreen.luau` | Porcentagem e textos |
| `client/Ui/IndexMenu.luau` | Cartão e marcos |
| `docs/localization/ui-source.csv` | Textos novos |

"Storm" já aparece na Storm Orb, no `StormGuide` e na forma Void Storm. No código, usar sempre `StormRank` por inteiro.

## 12. Fases

| Fase | Entrega | Esforço | Pode lançar sozinha? |
|---|---|---|---|
| 0. Ritmo | Calibrar orb, presentes e barras para 3 a 5 h; medir barras/h no nível 24; fixar a Base. Guardar o simulador em `.lune` | P a M | Sim, melhora o jogo sozinha |
| 1. Base | Config, Logic, testes, save, regra no servidor, Gears, Scrap e caixa, itens da seção 8.4, HUD, aviso de chegada, `/storm`, funil | M | **Sim, é o mínimo** |
| 2. Mostrar aos outros | Título, cor da aura, cartão no INDEX, coluna Storm, coroa | M | Sim |
| 3. Opcional | Skin do rank 100 | M, mais a sua arte | Sim |

A fase 1 já resolve o "acabou". A fase 2 dá o motivo social. A parte de tela vai para a sessão de UI, seguindo o `UI-GUIA.md`.

## 13. Como testar

Comandos que já existem em `DevCommands.luau`: `/rebirths 10`, `/lvl N`, `/max`, `/xp N`, `/kill`, `/scrap`, `/gears`. O `/xp` já passa por `give`, então dispara a regra real.

Comando novo: `/storm N`, que define o rank com barra zerada, **sem** pagar prêmios.

Valores para a Base de 1 barra; com outra Base, multiplique. Faça parado na SAFE ZONE, para não ganhar XP no meio.

| Passo | Esperado |
|---|---|
| 1. `/rebirths 9`, `/lvl 23`, `/xp 300000000` | Nenhum rank |
| 2. `/rebirths 10`, `/lvl 24`, `/xp 230999999` | Rank 0, barra quase cheia |
| 3. `/xp 1` | Rank 1, +5 Gears, STORMBORN |
| 4. `/storm 9`, `/xp 646800000` | Rank 10, +5 Gears, +3.000 Scrap, uma vez |
| 5. `/storm 49`, `/xp 2494800000` | Rank 50 com Scrap e caixa, um aviso só |
| 6. `/storm 0`, `/xp 23100000000` | 100 barras: rank 27 e soma certa dos prêmios |
| 7. Sair e entrar no meio da barra | Rank e XP iguais |
| 8. Morrer para outro jogador e com `/kill` | Rank igual, XP cai 25%, nível 24 |
| 9. REVIVE & EVOLVE no teste | Volta o XP e paga Scrap; não enche a barra |
| 10. Placa MOST XP antes e depois de subir | Nunca cai |
| 11. Dois jogadores, rank 0 e rank 100 | Mesmo dano e mesma vida |
| 12. Telas 667x375, 844x390 e 1920x1080 | Nada encosta; "STORM RANK 100" legível |

O save só é testado com o acesso à API ligado no Studio, que usa um save separado (`PlayerData.luau:36`). A perda por servidor antigo só aparece no jogo publicado: teste em um lugar privado.

## 14. Riscos

| Risco | Chance | O que fazer |
|---|---|---|
| Fixar a curva antes de calibrar o jogo | Alta | Fase 0 primeiro; só a Base muda |
| Vira só pegar orb, que hoje dá 90% do XP | Alta | Baixar a orb na fase 0 |
| Pagantes dominam a placa | Média, maior com a orb baixa | Decisão 7; o rank não dá força |
| Repetir a mesma ação cansa | Média | Marcos visíveis, coleção à vista, Landmarks no primeiro update |
| Ritmo real diferente da conta | Alta | Números no Config; revisar com o funil na primeira semana |
| Rank perdido por servidor antigo | Baixa, mas grave | Versão 3 do save e encerrar servidores |
| HUD ilegível em celular pequeno | Média | Conta da seção 6.1 e teste no emulador |
| Atrasar o lançamento | Média | Lançar só com a fase 1, ou deixar para o primeiro update |

## 15. Decisões suas

| # | Pergunta | Recomendação |
|---|---|---|
| 1 | Entra antes de lançar ou no primeiro update? | **Fase 0 antes de lançar.** Fase 1 também, se não atrasar. Com o rebirth 10 em 3 a 5 horas, poucos chegam ao fim no primeiro dia, então dá para lançar a fase 1 na primeira semana |
| 2 | Ritmo até o rank 100: leve (28 h), médio (52 h) ou pesado (75 h)? | **Médio** |
| 3 | A orb pode valer cerca de 1/4 nos níveis altos? | **Sim.** É o que mais aproxima o jogo das 3 a 5 horas sem mexer no primeiro rebirth |
| 4 | O rank sobe sozinho ou com botão? | **Sozinho** |
| 5 | O XP já acumulado conta todo? | **Sim**, pela curva normal |
| 6 | Gears em todo rank, Scrap a cada 10, caixa a cada 25? | **Sim** |
| 7 | Multiplicadores pagos contam no rank, mesmo deixando o pagante até 10x mais rápido? | **Sim.** Se incomodar, limitar o efeito deles no rank antes de vender, nunca depois |
| 8 | Morte por reset perde só 25% e não tira o nível? | **Sim** |
| 9 | Terceira placa só para Storm Rank? | **Não.** A MOST XP já ordena igual |
| 10 | Os nomes dos títulos estão bons? | Usar os da seção 5.1 |
| 11 | Skin do rank 100? | **Depois**, quando alguém chegar perto. Precisa da sua arte |

## 16. O que não foi conferido

- Não abri o Studio, não testei em celular e não rodei os testes do projeto.
- O simulador é o do relatório de retenção, com as mesmas limitações e um jogador só.
- **O número de orbs por hora é o mais sensível do plano.** Vale contar as orbs de uma partida real de 10 minutos antes de fechar a curva.
- A conta usou os presentes de XP que estavam no Config em 21/12. A versão nova (1,5x no começo, 2x no fim) ainda não foi simulada.
- O fator de 60% para jogador real é estimativa. A largura dos textos também.
- As cores da aura ainda não foram escolhidas.
