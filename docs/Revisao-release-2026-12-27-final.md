# Disaster Evolution — revisão de publicação de 27/12/2026

**Veredito atual — não publicar.** Os dois clientes da partida local ficaram em 21 FPS e mais de um terço dos quadros passou de 50 ms em cada cliente. O tablet Android da versão 901 registrou problemas de entrada, malhas e texturas. Ainda falta verificar a nova versão no aparelho físico em uma partida com muita destruição. O primeiro quadro e as pausas foram medidos no PC. O simulador reproduz o formato de tela e a qualidade gráfica, mas usa o processador e a memória do computador.

Não houve publicação nem commit. O place aberto é o 138021965956889. A verificação manual e os testes valem para o Studio.

## Lista completa em ordem de prioridade

O arquivo `Errors and warnings by count.csv` tem 175 ocorrências no cliente, sendo 165 avisos e 10 erros. A contagem pode incluir várias mensagens de uma pessoa. O CSV não especifica o intervalo nem a versão por ocorrência. Os três itens de desempenho no fim são medições separadas. A ordem privilegia frequência e impacto observado. A troca de skin estava falhando em todas as confirmações reproduzidas.

FIXED indica correção demonstrada no Studio. OPEN indica risco ainda sem resolução comprovada. A coluna de novidade fica com “?” porque falta o horário de publicação da versão em uso.

| # | Ocorrências ou medida | Nova? | Grupo | Problema | Onde | O que o jogador percebe | Veredito | Evidência |
|---|---|---|---|---|---|---|---|---|
| 1 | 152 | ? | memória | Orçamento de EditableMesh esgotado | WindMotionPlayer | Sem a peça importada, o objeto usa o efeito simples. Tentativas repetidas podiam causar engasgos. | FIXED | Studio, limite simulado e caminho de cliente publicado. Sem pasta, 3 → 0 tentativas. Sem Cow, 1 → 0. Com todas, 3/3 animações nas duas versões. 135/135 peças presentes. |
| 2 | 10 | ? | entrada | Infinite yield possible — City | OcclusionFade e TornadoClient | A câmera e as colisões aguardam a montagem da cidade. A mensagem sozinha não prova que a partida travou. | FIXED | Duas esperas acima de 5 s → zero. Pastas criadas antes do cálculo do layout. Zero peças com colisão errada nos dois testes. |
| 3 | 3 | ? | interface | WindowFx.burst recebeu nil ao equipar | SkinsMenu → WindowFx | A skin já foi aceita, mas falta o efeito de confirmação no botão. | FIXED | Callback real com confirmação simulada, 10/10 exceções → 0/10. Status SKIN UPDATED nos dois casos. Duas trocas pela interface, Default e Paintball, sem erros. |
| 4 | 7 | ? | texturas | Falha ao carregar SurfaceAppearance | Rosto de Friend, onda do Pull e Serpent da próxima forma | O rosto ou o efeito pode ficar sem textura, cor ou brilho. A imagem de reserva não reproduz todo o relevo e reflexo. | OPEN | Na falha simulada, 57/57 peças usaram a reserva. O motor ainda emitiu avisos de conteúdo sem o caminho detalhado. Falta verificar visualmente no Android. |
| 5 | 1 | ? | mapa | Mapa pré-gerado incompatível | CityClient | O mapa precisa ser reconstruído na entrada, o que pode aumentar a espera. | FIXED | A seleção isolada do layout 17 emitiu o aviso e pediu reconstrução. A 18 reutilizou o chão sem pedir geração. O cliente recebeu o mapa atual. |
| 6 | 1 | ? | chão | Chão único desatualizado | CityClient | O piso pode aparecer mais tarde enquanto o jogo cria as peças. | FIXED | Avisos 1 → 0 no teste de versão. Usado Ground pré-gerado. Se faltar a malha que cobria um piso oculto, o cliente agora reconstrói o piso. |
| 7 | 1 | ? | ruas | Ruas únicas desatualizadas | CityClient | As vias podem demorar a aparecer. | FIXED | Avisos 1 → 0 no teste de versão. Contadas 389 ruas e 1.113 calçadas no cliente com o layout 18. |
| 8 | 28 → 13 | ? | entrada | Quadros acima de 50 ms na entrada | PC com menus otimizados | A tela de carregamento pode demorar alguns segundos para liberar o jogo. | OPEN | Mesmo ponto inicial com e sem mapa pronto, uma vez em cada cenário. Primeiro intervalo do simulador de 6,47 s. Falta repetição no aparelho físico. |
| 9 | 21 FPS em cada cliente | ? | partida | Quadros acima de 50 ms depois do primeiro minuto | PC com tela simulada | Movimento e ataques ficam entrecortados com os dois clientes locais. Em 3G, a confirmação do ataque demora mais. | OPEN | Em dois clientes, 293 de 820 quadros acima de 50 ms. No teste solo, três pausas em 14 min após a entrada, a maior de 251 ms. A mediana do Q no 3G chegou a 466 ms. Sem comparação de 15 min com o cliente publicado no mesmo aparelho. |
| 10 | 114 → 89 → 100 MB | ? | memória | Memória Lua em 1, 5 e 15 min | Cliente do Studio | Em aparelho com pouca memória, o jogo pode engasgar ou fechar. Não fechou no teste. | OPEN | Sem crescimento contínuo da memória Lua. As instâncias cresceram de 97.772 para 101.382. Falta medir memória total e estabilidade em aparelho físico. |

## Teste de 15 minutos

Galaxy A06 simulado no PC, perfil 800 × 360, gráficos no mínimo e memória configurada para 2 GB. O streaming está desativado, então o orçamento de memória do simulador não limita a memória real do cliente. O jogo abriu em 8,78 s no ponto (−704, 3, −899). Não foram executados build e suíte de testes durante a coleta.

O medidor de tempo entre chamadas de PreRender contou 11 intervalos acima de 50 ms no primeiro minuto, incluindo os 6,47 s até a primeira chamada, e três nos 14 minutos seguintes. A tabela usa os deltas de quadro fornecidos pelo motor. Esse segundo relógio contou 12 no primeiro minuto, com um máximo de 319 ms, e três depois. As duas séries medem a abertura de formas diferentes.

| Minuto | FPS médio no PC | Quadros acima de 50 ms | Pior quadro em ms | Lua em MB | Instâncias |
|---|---|---|---|---|---|
| 1 | 135 | 12 | 319 | 114 | 97772 |
| 2 | 129 | 0 | 36 | 91 | 99219 |
| 3 | 136 | 0 | 23 | 78 | 98849 |
| 4 | 134 | 1 | 92 | 132 | 99883 |
| 5 | 119 | 2 | 250 | 89 | 101028 |
| 6 | 115 | 0 | 24 | 115 | 100516 |
| 7 | 119 | 0 | 23 | 110 | 101291 |
| 8 | 119 | 0 | 23 | 100 | 99956 |
| 9 | 120 | 0 | 26 | 92 | 99977 |
| 10 | 121 | 0 | 22 | 98 | 100917 |
| 11 | 119 | 0 | 28 | 110 | 100809 |
| 12 | 115 | 0 | 31 | 96 | 100557 |
| 13 | 121 | 0 | 27 | 127 | 101282 |
| 14 | 130 | 0 | 23 | 110 | 101371 |
| 15 | 130 | 0 | 20 | 100 | 101382 |

O cliente recebeu 2.620 lotes de atualização da cidade, sem saltos de sequência depois de ativar o contador no primeiro minuto. Houve 3.769 registros de vida zerada, referentes a 2.276 IDs distintos, com até 28 no mesmo lote. A contagem inclui eventos do mundo e repetições após reconstrução. Não equivale ao número de prédios derrubados pessoalmente pelo jogador. O servidor devolveu 26 efeitos de Q e 27 de Pull. Foram usados deslocamentos em várias direções, ataques e repouso no fim. O progresso da conta de teste aumentou no armazenamento separado do Studio.

## Sessão com dois jogadores

**Risco principal no PC de teste — 21 FPS em cada cliente.** O servidor e os dois clientes do Studio rodaram juntos no mesmo computador. Isso pode gerar disputa por CPU, GPU e memória. Não há uma medição anterior equivalente que permita atribuir a queda ao patch ou a um único subsistema. O próximo teste deve separar os clientes em dois aparelhos.

| Medida em cerca de 19 s de movimento e combate | Cliente 1 | Cliente 2 |
|---|---|---|
| FPS médio | 21 | 21 |
| Quadros acima de 50 ms | 154 de 412 (37,4%) | 139 de 408 (34,1%) |
| Pior quadro | 103 ms | 144 ms |
| Distância em studs | 996 | 995 |
| Tornados presentes | 2 | 2 |
| Efeitos Q próprios e do colega | 1 e 1 | 1 e 1 |
| Efeitos Pull próprios e do colega | 2 e 2 | 2 e 2 |
| Lotes da cidade recebidos | 110 | 110 |
| Saltos de sequência | 0 | 0 |
| Registros de destruição | 594 | 594 |

Os dois personagens estavam no nível 15. O servidor recebeu as duas confirmações de entrada aos 28 s do início do teste automatizado, incluindo o tempo de abertura das instâncias. O pior Heartbeat do servidor durante o trecho medido foi 29 ms. O medidor não registrou erros dos scripts do jogo. Cada cliente solicitou Q duas vezes com cerca de 9,7 s de intervalo. Foi observado um efeito por jogador, compatível com a recarga base de 15 s do Hurricane. A sessão usou movimento e chamadas de habilidade por script, sem validar toques simultâneos ou dano entre jogadores.

Na primeira tentativa o medidor tentou ouvir os efeitos no tipo errado de evento. A sessão foi descartada e repetida com o tipo correto. Os erros de ícones de plugins do editor foram separados dos do jogo. Os medidores e scripts temporários foram retirados. O Studio voltou a Edit, com gráficos automáticos, aparelho padrão e todos os seis parâmetros de rede zerados.

## Como os ajustes foram verificados

- **Entrada e menus.** Index, Settings, inventário e caixas montam o conteúdo pesado quando o jogador abre a aba. O número de objetos adicionados a PlayerGui no pior quadro caiu de 12.983 para 3.868 no comparativo de PC (−70,2%). Conferidas as cinco abas do Index, as quatro de Settings, inventário e caixas com 11 cartões. As três primeiras execuções deram 7,01 s, 6,57 s e 7,26 s até o primeiro quadro. Há variação entre entradas.
- **Mapa.** Em duas execuções com os menus otimizados, no mesmo ponto de partida (424, 3, 526), o primeiro quadro chegou em 6,79 s sem o mapa pronto e 5,77 s com ele. O atributo Entered apareceu em 12,64 s e 8,84 s. Foram 28 e 13 quadros acima de 50 ms no primeiro minuto, com 105 e 102 MB de Lua aos 60 s. Uma execução de cada não garante um ganho de 3,8 s para todos. No teste isolado, a seleção do CityClient recebeu metadados v17 simulados e depois os da v18. O jogo usou peças nativas do Roblox em GardenVillage, escala 1,414, com 7.102 filhos diretos de Ground e 736 muros. As malhas únicas antigas de Blender continuam fora de uso.
- **Custo do mapa.** No simulador, 13.134 objetos de Ground e 3.797 de PlayerGui entraram no primeiro intervalo do medidor. A replicação do mapa merece nova medição ao entrar com rede lenta. O teste 3G aqui começou depois da entrada.
- **Malhas e skins.** Com o limite de malhas simulado em cópias de WindMotionPlayer, Barrel, Cow e Jet usaram as 3 animações detalhadas quando havia peças. Sem pasta e sem Cow, os efeitos detalhados disponíveis foram 0 e 2, respectivamente. A rotina evita tentativas extras em produção. Testados os callbacks de confirmação da skin e as trocas entre Default e Paintball, encerrando com Paintball.
- **Texturas.** Dos 57 clones com falha provocada, 51 passaram para a imagem de cor e seis para o rosto básico. As 34 imagens únicas carregaram em teste de imagem. O mecanismo mantém o material saudável e depende do aviso com caminho completo para reagir a uma falha. Os avisos de representação sem caminho no Studio apontaram para Tornado GalaxyDragon (Serpent), Obsidian Fang GalaxyDragon (Sparks e Serpent) e Breeze PurpleBabyDragon (Core). As quatro imagens carregaram também nos MeshParts isolados com a textura de reserva. Isso não verifica a aparência do material original. A captura mostrou a interface, com a cena 3D escura.

## Latência durante a partida

No nível 15 (Hurricane), foi medido o tempo do pressionamento de Q ou da soltura do Pull até o evento de efeito recebido do servidor. A tabela mostra a mediana e o intervalo das respostas que puderam ser associadas a uma entrada. Uma tentativa inicial sem evento ficou fora da mediana. Não foi possível separar o efeito da recarga nessa tentativa.

| Perfil | Q | Pull |
|---|---|---|
| Local sem atraso artificial | 23 ms (21–24, 4 respostas) | 34 ms (26–59, 5) |
| 3G simulado | 466 ms (399–722, 5) | 465 ms (414–856, 5) |
| Local após restaurar | 28 ms (26–39, 4) | 35,5 ms (34–45, 4) |

No perfil 3G, atrasos mínimos de 150/180 ms, variação de 70/90 ms e perda de 0,5% em cada direção. O ping registrado enquanto os efeitos chegavam foi de 382 a 408 ms. Não houve limite artificial de banda. Durante esse trecho o contador passou de 644 para 1.267 registros de destruição. Não foi observado salto de sequência nos lotes da cidade. Os eventos medidos não substituem um teste de toque numa tela física.

## Confirmação com jogadores

Nas 24 h consultadas antes dos ajustes havia três sessões. O Windows v901 registrou 28 recusas de malha. O tablet Android v901 registrou sete recusas de malha, dois avisos de City e três falhas de textura. Em 51 s no iPhone v902, nenhum dos sete grupos apareceu. Nenhum jogador dessas sessões usou o patch. A amostra e a ausência de tempos quadro a quadro não permitem concluir que a versão publicada melhorou.

1. Antes da publicação, conferir o place que será enviado. Ele precisa conter Workspace.BakedMap v18 e as 135 peças em ReplicatedStorage.WindMotionMeshes. Esses objetos do Studio não fazem parte do build Rojo isolado. Não substituir o place por build.rbxl sem conferir os recursos.
2. Repetir em Android físico desde uma abertura a frio até o pico de destruição, com outros jogadores. Verificar os rostos, Pull e as skins de dragão, medir tempo de entrada em rede ruim, memória total e quadros acima de 50 ms. Comparar com a versão pública no mesmo aparelho.
3. Conferir o histórico de versões e registrar a última versão pública estável que contém os recursos necessários. A v902 é apenas a mais recente das sessões observadas. O histórico disponível não comprova qual versão deve ser restaurada.
4. Se o dono autorizar uma publicação futura, verificar erros novos aos 15 min e às 2 h. Comparar erros por 100 partidas, saídas no primeiro minuto, travamentos e memória por aparelho em janelas iguais. Usar pelo menos 20 sessões por aparelho em cada versão para tirar conclusões. Se a nova versão travar a entrada, comprometer o progresso ou piorar materialmente as taxas, voltar à versão estável registrada.

## Verificações do projeto

- O resultado da verificação de publicação foi **NOT READY**, com 6 dos 10 itens resolvidos no Studio. Ficam abertos os itens 4, 8, 9 e 10.
- `lune run check fix` concluiu com “Pipeline completo: tudo OK”. Foram 1.776 testes aprovados e zero falhas, incluindo dois novos testes da identificação de avisos de textura. Selene sem erros ou avisos, com a referência local em cache de 23/12. O arquivo temporário de referência foi retirado.
- A verificação adicional do projeto passou em 366 arquivos com 0 erros, 4 avisos e 35 informações. Os quatro avisos coincidem com a verificação anterior. PurchaseFx e RetentionService têm alertas heurísticos sobre itens aleatórios pagos. WindService e PerkService têm alertas sobre validação dos argumentos recebidos. Exigem revisão própria e não são quatro erros observados nas partidas.
- Os 12 módulos conferidos no projeto coincidem com os do Studio. Não houve alteração no salvamento de jogadores. A reentrada no teste anterior manteve progresso e skin.
- O Git não resolveu github.com ao tentar clonar em pasta temporária. Foi usado o ZIP oficial da revisão 18684b4, com os 12 arquivos comparados por hash na pasta .claude/skills/roblox-smooth-release. A pasta .agents é somente leitura. A instalação anterior foi preservada.
