# Auditoria dos primeiros 180 segundos

Data: 23/12/2026. Só diagnóstico: nenhum código, mapa, interface ou número foi alterado durante a auditoria. Mudanças posteriores estão marcadas na seção 5.

**Base:** 1 sessão real de 180 s no Studio, no PC, jogada pelo dono do jogo, sem comandos de admin observados, em perfil no nível 1. Mais leitura do código por 8 agentes e uma segunda revisão dos achados graves.

**Relógio:** t = 0 é o nascimento do personagem, deduzido do escudo de 15 s. Margem de ±2 s. O tempo entre apertar Play e nascer **não foi medido**.

## 1. Resumo: os 5 maiores riscos

1. **O jogador nasce e fica cerca de 15 s parado, sem nenhuma mensagem.** A cidade já aparece na tela, mas o controle só é liberado quando a montagem termina. Parece jogo travado. Isso foi num PC forte; no celular não foi medido.
2. **O escudo de 15 s é gasto nessa espera.** Quando o controle chega, resta 1 s.
3. **A tela escurece 3 vezes em cerca de 7 s, logo depois da primeira destruição.** "PRESS Q FOR SKILL" duas vezes e depois "EVOLVE", cortando o primeiro momento divertido.
4. **Quem joga com controle não tem botão ligado a PULL, SKILL e EVOLVE.** SKILL e EVOLVE talvez funcionem pela navegação de menus do Roblox; segurar o PULL, não. O tutorial ainda manda usar o mouse. Não foi testado com controle real.
5. **Os dados não mostram onde o novato sai.** Entre "entrou" e "primeira destruição" não há nenhum evento, e é justamente onde está a espera de 15 s.

## 2. O que aconteceu na sessão

| Momento | Ação esperada | O que aconteceu | Sensação provável | Atrito | Prova |
|---|---|---|---|---|---|
| 0–5 s | Entender onde está | Quase só chão verde; painel do topo ainda fora do lugar | "Carregou?" | Sem aviso de carregamento | `t005s_nasceu_mapa_vazio.jpg` |
| 5–15 s | Andar | Cidade visível, tornado parado, sem texto, seta ou brilho | "Travou?" | **Sem controle e sem explicação** | `t010s_preso_sem_aviso.jpg` |
| ~15 s | Ir ao alvo | Surgem juntos o texto "WASD: MOVE INTO THE GLOWING BUILDING", o brilho e a seta. Escudo em 1 s | Alívio | Seta transparente em cima do próprio tornado | `t015s_controle_liberado.jpg` |
| 15–21 s | Chegar ao alvo | Câmera afasta e o tornado anda até a casinha | Claro | Título "SUBURBS" aparece junto com a instrução | vídeo, 5–11 s |
| ~22 s | Destruir | Primeira destruição, +9 XP, "DESTROYED! BUILDINGS GIVE YOU XP" | Recompensa clara | Texto quebra em 2 linhas | `t023s_primeira_destruicao.jpg` |
| ~25 s | Continuar destruindo | Tela escurece: "PRESS Q FOR SKILL" | Interrupção | Dica entra por cima da festa | `t025s_foco_skill.jpg` |
| 26–28 s | Pegar orb | "XP ORB: +0.5 XP FOR YOUR BAR" | Ganho parece inútil | O orb mostrou "+1 XP" na tela, texto diz 0.5 | vídeo, 16–18 s |
| ~29 s | Usar skill | Tela escurece de novo com a mesma dica; skill usada; barra enche | Skill é forte | Mesma dica 2 vezes | `t029s_foco_skill_de_novo.jpg` |
| ~31 s | Evoluir | Tela escurece pela 3ª vez, "PRESS R OR CLICK EVOLVE"; nível 2 cerca de 1,5 s depois | Evolução clara | Três focos seguidos | vídeo, 20–22 s |
| ~50 s | Evoluir de novo | Nível 3, barra cheia, foco no EVOLVE | Bom ritmo | – | `t050s_nivel3_barra_cheia.jpg` |
| ~89 s | Jogar livre | Dust Devil nível 6. Já estão na tela SHOP, OBJECTS, INDEX, SETTINGS, REWARDS, FREE SKIN, SKIP EVOLVE e STARTER PACK | Muita coisa | Um dos maiores botões diz "SOON" | `t089s_nivel6_menu_completo.jpg` |
| ~133 s | Crescer | Tornado nível 11 | Poder claro | – | `t133s_nivel11.jpg` |
| ~158 s | Crescer | Supertornado nível 12, "REBIRTH LVL 14" | Próxima meta clara | – | `t158s_nivel12.jpg` |

Depois dos 180 s: a foto de ~290 s já mostra Dust Devil nível 5 **depois** do primeiro rebirth. O jogador conhece o jogo, então este ritmo não representa um novato. Fica só como dado, sem recomendação de calibragem.

### Tempos pedidos

| Medida | Valor |
|---|---|
| Entrar no jogo até nascer | Não medido |
| Nascer até ter controle | ~15 s |
| Controle até primeira destruição | ~7 s |
| Nascer até primeira destruição e primeiro XP | ~22 s |
| Nascer até primeira skill | ~30 s |
| Nascer até primeira evolução (nível 2) | ~32 s |
| Nascer até nova forma (Dust Devil, nível 4) | entre 50 e 89 s |
| Controle até primeiro movimento; ataque até primeiro dano | Não medidos com precisão |

## 3. Achados

Confiança: **Teste** = visto na sessão. **Código** = confirmado lendo o código, não visto em jogo. **Hipótese** = falta testar.

| ID | Janela | Agente | Problema | Como repetir | Onde | Aparelhos | Por que faz sair | Grav. | Confiança | O que fazer | Como validar |
|---|---|---|---|---|---|---|---|---|---|---|---|
| A1 | 0–60 | H1 | ~15 s parado sem aviso | Entrar em perfil novo e tentar andar | `CityClient.luau:670-682` prende até `ready` (`:828`). O aviso "Building the city..." some antes, quando o **servidor** termina (`InterfaceController.luau:283`) | Todos | Parece travado | **P0** | Teste (espera) + Código (causa) | Manter o aviso até o cliente ficar pronto; depois reduzir a espera | Nunca haver personagem preso sem mensagem |
| A2 | 0–60 | H1 | Mapa assado está na versão 17 e o código pede 18; chão e ruas são gerados na hora | Ver os 3 avisos no console | `CityConfig.luau:10` | Todos, pior no celular | Aumenta a espera | **P1** | Teste (avisos); Hipótese (quanto pesa na espera) | Reassar o mapa e medir de novo | Avisos somem; comparar tempo até o controle |
| A3 | 0–60 | H2, H7 | Escudo inicial acaba durante a espera | Olhar "SHIELD" quando o controle chega | `PvpService.luau:426` | Todos | Proteção não protege. Risco baixo até o fim do tutorial, pois o novato não pode ser atingido | P2 | Teste | Contar os 15 s só a partir do controle | Controle chega com 15 s de escudo |
| A4 | 0–60 | H4 | Tela escurece 3 vezes em ~7 s e a dica de skill repete | Destruir a 1ª casa e seguir jogando | `TutorialClient.luau:740`; gatilho em `TornadoService.luau:345-366` (1 s de contato) | Todos | Tira o ritmo no melhor momento | **P1** | Teste | Dica de skill sem escurecer, ou só depois da 1ª evolução; não repetir em seguida | No máximo 1 foco antes do nível 2 |
| A5 | 0–180 | H4, H5 | Sem tecla de controle para PULL, SKILL e EVOLVE; texto fala em clique | Jogar com gamepad | `Settings.luau` (DefaultKeys), `Options.luau` (`matches`), `TutorialClient.luau:784` | Controle e console | PULL carregado é impossível (`PvpClient.luau:752-765` só ouve a tecla). SKILL e EVOLVE dependem da navegação de menus do Roblox, nunca ensinada | **P1** | Código (falta de botão); Hipótese (se a navegação padrão basta) | Ligar botões do controle e trocar os textos | Chegar ao nível 4 só com controle |
| A6 | 0–180 | H8 | Nenhum evento entre `Joined` e `FirstDestroy` | Ler os passos do funil | `AnalyticsConfig.luau:8-28`, `Analytics.luau:78` | – | Não causa saída; impede descobrir a causa | **P1** | Código | Criar funil separado (seção 4) | Eventos aparecem na ordem certa |
| A7 | 0–180 | H8 | Veterano dispara `Joined` e níveis de uma vez ao entrar, sem `FirstDestroy` | Entrar com save avançado | `Analytics.luau` (`step`) | – | Pode sujar o funil | P2 | Teste (13 eventos na entrada). Se o Roblox descarta repetidos: Hipótese | Só registrar passo de quem é novo | Veterano entra e gera 0 passos de novato |
| A8 | 61–180 | H6 | "SKIP EVOLVE" grande com "SOON" | Passar do nível 4 e jogar mais um pouco | `TornadoClient.luau:1252`; `ProductConfig.luau` com `ProductId = 0` | Todos | Passa imagem de jogo inacabado | P2 | Teste | Esconder enquanto não houver produto | Nenhum "SOON" nos primeiros 180 s |
| A9 | 61–180 | H6 | Starter Pack mostra 79, mas a compra não existe ainda | Abrir o Starter Pack | `StarterHud.luau:79-85, 150`; `ProductConfig.luau:167` | Todos | Clique sem resultado | P2 | Teste (preço) + Código (compra) | Esconder até ter ID real | Clique abre a compra real |
| A10 | 61–180 | H5, H6 | 8 grupos de tela liberados em ~21 s | Chegar ao nível 4 | `TutorialConfig.luau:82-91` | Pior no celular | Excesso de informação | P2 | Código; menu cheio visto em ~89 s | Ligar cada tela a um momento em que ela é útil | No máximo 1 novidade por evolução |
| A11 | 61–180 | H6 | Pacote vende Scrap e Gears antes de o jogador conhecê-los | Abrir o pacote no rebirth 0 | `MonetizationConfig.luau:225-237` | Todos | Oferta sem sentido | P3 | Código | Mostrar depois do 1º rebirth | – |
| A12 | 0–60 | H3 | Prédio forte demais só mostra "LVL N" depois do contato | Encostar em prédio grande no nível 1 | `TargetBars.luau:99-106` | Todos | "Meu ataque não funciona" | P2 | Código | Aviso curto no contato. O brilho já separa os alvos bons | Novato sabe explicar por que não quebrou |
| A13 | 0–60 | H2, H4 | Seta inicial fica sobre o tornado e quase some; dois alvos brilham | Olhar a tela ao receber o controle | `t015s_controle_liberado.jpg` | Todos | Dúvida de direção | P3 | Teste | Seta à frente do tornado e mais opaca | 1º movimento vai na direção do alvo |
| A14 | 0–60 | H4 | Texto do orb diz "+0.5 XP" e a tela mostra "+1 XP" | Pegar orb verde no começo | `TutorialClient.luau` (`orbText`) | Todos | Recompensa parece nada | P3 | Teste | Dizer só "XP ORB: FILLS YOUR BAR" | Texto e ganho não se contradizem |
| A15 | 0–60 | H4, H5 | Avisos em 2 linhas; título da região junto com a 1ª instrução; textos trocando dentro do foco | Assistir ao vídeo | Banner do tutorial | Pior no celular | Leitura cansativa | P3 | Teste | Encurtar textos e adiar o título da região | Avisos em 1 linha no celular |
| A16 | 0–180 | H3 | SKILL ou PULL em recarga não dá resposta ao apertar | Apertar Q duas vezes | `PvpClient.luau:735-760` | Todos | "O botão falhou" | P3 | Código | Som ou tremida curta | – |
| A17 | 0–180 | H7 | Morte sem atacante zera a barra e pode tirar nível | Usar Reset Character | `PvpService.luau:149-162, 431-436` | Todos | Perda sem explicação | P2 | Código (o Reset do menu do Roblox não é bloqueado). Queda pela borda é improvável: há parede invisível de 2000 studs (`CityConfig.luau:163-166`). REVIVE HERE também está "SOON" | Decidir se Reset deve punir novato | – |
| A18 | 0–180 | H1, H7 | Queda e volta rápida: save pode ficar preso até 90 s; carregamento de save não tem aviso | Derrubar a conexão e voltar | `PlayerData.luau` | Pior no celular | Expulso ao voltar | P2 | Código | Só melhorar a mensagem. **Não mexer na trava** | – |
| A19 | 0–60 | H1 | Início do cliente chama ~35 módulos em fila, sem proteção; um erro para os seguintes | Forçar erro num módulo | `init.client.luau` | Todos | Tela sem HUD ou controles | P2 | Código; nunca visto acontecer | Isolar cada início e registrar o erro | Erro forçado não derruba o resto |
| A20 | 0–60 | H1 | Servidor monta a cidade de uma vez, sem pausas; ninguém nasce antes | Entrar primeiro num servidor vazio | `CityService.luau:52`, `MatchService.luau:241-305` | Todos | Soma espera antes de nascer | P2 | Código; duração é Hipótese | Medir antes de mexer | Tempo do servidor registrado no log |

### Achados descartados

- **"XP ganho com a barra cheia se perde":** falso. `Tornado.evolve` guarda a sobra, e no vídeo o nível 2 começou com 14 XP.
- **"O novato pode ser morto por veterano logo ao nascer":** falso pelo código. Ele não pode ser atingido antes de terminar o tutorial. O veterano ainda pode destruir o alvo inicial dele; a seta então muda para outro.

### Segunda revisão dos graves

Um revisor separado tentou derrubar pelo código os achados A1, A5, A6, A7, A8, A10, A12, A17 e A20. O A2 e o A4 se apoiam no console e no vídeo e não passaram por ele. Divergências resolvidas:

- **A1:** o revisor deu P1 porque não viu o vídeo. Mantido P0: a espera foi vista em jogo e a trava vale para todo jogador que entra.
- **A5:** reduzido de "não consegue evoluir" para "sem botão direto".
- **A17:** a queda pela borda foi descartada como caminho provável; sobrou o Reset.
- **A8:** o revisor sugeriu P1. Mantido P2: incomoda, mas não impede jogar.

## 4. Funil

**Hoje:** `Joined` → `FirstDestroy` → `Level2` → `Level3` → `Level4` → `Level5` → `Level8` → `Level12` → rebirths 1, 2, 3, 5 e 10. O `Joined` dispara antes de o save carregar.

**Proposta:** funil novo `Start180`, só para quem nunca jogou, sem mexer no atual.

| Passo | Já existe? | O que responde |
|---|---|---|
| 1. Entrou, com save carregado | Parcial | Quantos novatos chegam |
| 2. Personagem nasceu | Não | Espera do servidor |
| 3. Controle liberado | Não | **Quantos saem durante a montagem** |
| 4. Primeiro movimento | Não | Entendeu o comando |
| 5. Primeiro dano | Não | Achou o alvo |
| 6. Primeira destruição | Sim | Primeira recompensa |
| 7. Barra cheia | Não | Sabe que pode evoluir |
| 8. Nível 2 | Sim | Entendeu EVOLVE |
| 9. Primeira skill | Não | Dica funcionou |
| 10. Nível 4 | Sim | Terminou o básico |

Faltam também: tempo de sessão na saída, primeira morte, tipo de aparelho (celular, PC, controle) e versão do jogo. A origem do jogador precisa ser conferida no Creator Dashboard, que não foi acessado.

## 5. Propostas, da mais barata para a mais cara

| # | Proposta | Resolve | Pronto quando | Depende de |
|---|---|---|---|---|
| 1 | Reassar o mapa na versão 18 | A2 | Os 3 avisos somem e o tempo até o controle é medido antes e depois | Plugin City Preview; chão e ruas no Blender |
| 2 | **Tela de carregamento bonita**, na frente de tudo até o controle liberar (decisão do usuário, 23/12). **Feita e testada no Studio em 23/12; falta perfil novo e celular real** | A1 | Nunca há personagem preso sem tela ou mensagem; a barra mostra progresso real | Visual aprovado em 23/12 |
| 3 | ~~Esconder SKIP EVOLVE e Starter Pack sem ID~~ **Recusado pelo usuário em 23/12:** os produtos serão ligados em breve | A8, A9 | Ofertas com ID real antes de lançar | Criar os produtos no Roblox |
| 4 | Ajustar textos: orb, avisos de 1 linha, título da região | A14, A15 | Cabe em 1 linha no celular curto | – |
| 5 | Dica de skill mais clara, **mantendo o escurecimento (decisão do usuário, 23/12)**: botão inteiro iluminado, dizer o que ela faz, prédio ao alcance, sem repetir | A4 | Dica aparece 1 vez; novato sabe dizer o que a skill faz | – |
| 6 | Funil `Start180` | A6, A7 | 10 passos na ordem; veterano não conta | **Precisa estar pronto antes de comprar tráfego** |
| 7 | Escudo conta a partir do controle, com limite no servidor. **Feito e testado no Studio em 23/12** | A3 | Controle chega com escudo cheio; cliente não consegue prolongar | Aviso de "pronto" do cliente |
| 8 | Espalhar as telas novas | A10, A11 | 1 novidade por evolução | Sua decisão |
| 9 | Suporte a controle | A5 | Nível 4 só com gamepad | Teste com controle real |
| 10 | Reduzir a espera (liberar com o bairro inicial pronto). **Feito em 23/12: pular em ~3,3 s no PC; falta medir no celular** | A1 | Meta definida depois da medição no celular | Itens 1 e 2; é o mais arriscado |

## 6. O que funciona e não deve mudar

- Alvo brilhando perto do nascimento e instrução curta: controle até destruição em ~7 s.
- Primeira destruição dá retorno claro: texto, número e barra.
- Barra enche rápido e o EVOLVE em foco é impossível de não ver.
- Sobra de XP vai para o nível seguinte.
- "NEXT: LVL N" com a imagem da próxima forma.
- Mudança de forma muito visível entre Breeze, Dust Devil, Tornado e Supertornado.
- Menus escondidos durante o tutorial.
- Novato protegido de PvP até o fim do tutorial.
- Trava de sessão do save.

## 7. Limites desta auditoria

- **Jogador não era novato.** Os tempos dele são provavelmente melhores que os de um iniciante.
- **Uma sessão só, no Studio, em PC forte** (Ryzen 5 5500, RTX 4060). No Studio, servidor e cliente dividem a mesma máquina, então os 15 s podem ser diferentes no jogo publicado.
- **Não testado:** celular (físico ou emulado), controle, som desligado, 2 jogadores, latência, morte, reconexão e jogador que ignora a seta.
- **Vídeo cobre só de ~10 s a ~40 s.** A gravação do Studio parou em 30 s. O resto vem de fotos em momentos soltos; não há registro exato em 45, 60, 90, 120 e 180 s.
- **Sem medição de FPS ou memória**, e sem dados do Creator Dashboard.
- Nenhuma estimativa de redução de saída foi feita, porque não há dado para isso.
- **Efeito colateral do teste:** antes da sessão, um Play curto iniciado pelo auditor usou o save de teste do Studio e somou um pouco de XP nele (nível 24, rebirth 10: XP 18.256.561.287 para 18.344.567.847). O save do jogo publicado é separado e não foi tocado.

## 8. Evidências

Pasta `evidencias-onboarding/`: 13 imagens da sessão com o tempo no nome (8 fotos e 5 quadros do vídeo), `video_t010s_a_t040s.mp4` e `build_local_perfil_zerado.jpg` (versão local sem os modelos finais, usada só para comparar a ausência de aviso).
