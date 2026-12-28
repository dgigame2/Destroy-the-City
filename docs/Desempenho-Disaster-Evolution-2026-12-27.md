# Disaster Evolution — segunda rodada de desempenho

27/12/2026 · Place 138021965956889 · Alterações no projeto e no Studio · Sem publicação

**Recomendação atual — não publicar ainda.** O combate teve menos quadros lentos e o modo leve usou menos memória gráfica. O tempo até o primeiro quadro ainda passa de seis segundos na simulação. Não houve verificação num Android físico com pouca memória.

## Dois clientes com movimento e combate

| Métrica | Antes | Depois |
|---|---:|---:|
| FPS do cliente 1 | 30 | 36 |
| FPS do cliente 2 | 28 | 34 |
| Quadros acima de 50 ms, cliente 1 | 54 de 579 | 16 de 700 |
| Quadros acima de 50 ms, cliente 2 | 69 de 543 | 16 de 664 |
| Proporção combinada | 10,96% | 2,35% |
| Pior quadro de combate, cliente 1 | 83 ms | 86 ms |
| Pior quadro de combate, cliente 2 | 99 ms | 113 ms |
| Pior intervalo do servidor no teste | 50 ms | 35 ms |
| Registros de destruição por cliente | 624 | 660 |
| Instâncias ao fim do combate, cliente 1 | 101.163 | 92.126 |
| Instâncias ao fim do combate, cliente 2 | 102.128 | 92.698 |
| Memória gráfica de malhas, clientes 1 e 2 | 35 e 34 MB | 24 e 21 MB |
| Memória total do Studio por cliente no fim do combate | 2.750 e 2.671 MB | 2.695 e 2.602 MB |

Os dois clientes locais e o servidor compartilharam o PC. Jogadores no nível 15 partiram de aproximadamente (−704, −899) e (−934, 34) no plano XZ em direção ao centro. A segunda sessão reposicionou os jogadores nesses pontos e esperou cinco segundos para a cena se ajustar. A primeira começou um segundo após a entrada dos dois. O trecho de combate durou cerca de 19 segundos. Ambos percorreram 995 a 996 studs, receberam dois efeitos de Q e quatro de Pull e processaram os lotes da cidade sem salto de sequência ou erro de script observado.

A proporção de quadros longos caiu cerca de 79% em termos relativos. O pior quadro isolado foi mais demorado. Uma execução por cenário não determina o desempenho de todas as partidas. A referência de 21 FPS do relatório anterior veio de outra sessão. A comparação acima usa medições novas com os mesmos contadores.

## Simulador de celular

| Métrica | Antes | Depois |
|---|---:|---:|
| Qualidade automática observada após 60 s | High | Low |
| Primeiro quadro | 6,61 s | 6,07 s |
| Liberação do personagem | 9,07 s | 7,82 s |
| Intervalos acima de 50 ms no primeiro minuto, relógio do medidor | 11 | 8 |
| Memória de texturas aos 60 s | 113 MB | 94 MB |
| Memória de malhas aos 60 s | 37 MB | 19 MB |
| Memória Lua aos 60 s | 124 MB | 88 MB |
| Instâncias aos 60 s | 98.579 | 92.826 |

Simulação Galaxy A06, 800 × 360, gráficos mínimos. Os pontos iniciais foram (424, 526) e (−934, 34). A posição, o cache e a coleta de lixo variam. O comparativo é indicativo. O simulador usa a memória e o processador do PC. A leitura de Lua é uma amostra, não o pico. A sessão de 15 minutos do relatório anterior antecede estas mudanças. Esta rodada mediu a entrada e a ação, sem repetir os 15 minutos.

## Correções e efeitos visíveis

- **Dragão.** No Low, as cópias das 14 formas Galaxy Dragon usam a imagem de cor da peça. As 27 peças verificadas carregaram com textura, sem depender de SurfaceAppearance. No High, as 27 mantiveram os materiais. O modo leve perde parte do brilho. Os modelos originais permanecem intactos. Conferidas as prévias de Hurricane e Typhoon no Index. A prova mede o conteúdo carregado e as peças, sem validação visual em Android físico. Os avisos originais também citavam rostos e onda do Pull, que seguem com a proteção da rodada anterior.
- **Entrada.** SkinsMenu deixou de baixar a coleção inteira ao iniciar. A prévia usa os cartões e a forma que está sendo exibida. O primeiro acesso a uma skin sem cache pode aguardar a imagem. A multidão é montada em lotes de até dois avatares por quadro.
- **Combate.** A qualidade automática mede os quadros renderizados em janelas de três segundos. Cai quando o desempenho piora e exige três janelas com folga para subir um nível. A escolha manual tem prioridade. O ajuste também altera a multidão. O cliente deixou de criar uma caixa de destroços que era descartada sem aparecer.
- **Celular.** O modo automático reconhece a preferência por toque mesmo com teclado detectado. No Low, prédios leves caem inteiros, as pilhas comuns usam até cinco peças e as silhuetas pequenas mais distantes deixam de ocupar a cena. A distância depende da altura do prédio. Testada a volta de Low para High e de High para Auto. A lógica do servidor, dano, recargas e salvamento ficaram intactos.

## O que falta para liberar

Repetir em um Android físico de pouca memória, desde a abertura sem cache até 15 minutos de combate, com outro jogador em dispositivo separado. Conferir dragão, rostos e Pull, acompanhar o pico da memória total e a quantidade de quadros acima de 50 ms. Registrar qualquer fechamento e comparar com a versão pública no mesmo aparelho. O jogo ainda precisa dos objetos BakedMap e WindMotionMeshes que estão no Studio.

## Validação do projeto

Os onze módulos alterados foram conferidos no Studio. O comando `lune run check fix` terminou com “Pipeline completo: tudo OK”, 1.782 testes aprovados e zero falhas. A verificação adicional analisou 366 arquivos e apontou 0 erros, 4 avisos e 35 informações. Não ficaram scripts de teste no place. O simulador de dispositivo foi desligado e os seis parâmetros de rede foram verificados em zero.
