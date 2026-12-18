# Claude • Disaster Evolution • Implementação pré-lançamento

Trabalhe em C:\Users\Win11-User\Documents\DisasterEvolution. Responda em português e mantenha os textos do jogo em inglês. Execute as etapas abaixo no projeto, teste em Play e entregue as alterações locais. Minha audiência principal combina casuais que querem destruir com pouco esforço e conquistadores que querem ficar mais fortes, descobrir alvos e completar coleções.

**Escopo aprovado.** Redistribuição de resistência, quatro áreas de Garden Village, megaconstruções, progressão de Objects até o rebirth 10, sete caixas novas com 21 objetos, estrelas, duplicatas e PvP menos punitivo. Deixe para depois do lançamento o tutorial e os desafios de destruição entre jogadores. Não implemente disputas cronometradas, duelos, revanche, arenas, missões competitivas ou reformulação do onboarding. Mantenha o primeiro rebirth rápido e o desbloqueio de Objects no R1. Não antecipe caixa grátis nem mexa nas curvas de XP ou multiplicadores para disfarçar problemas de balanceamento.

## Coordenação

Leia AGENTS.md, CONTEXTO.md e a seção de 17/12/2026 da nota de contexto apontada ali, além das atualizações posteriores. Confira TAREFAS.md, as regras de UI e o estado do Git. O código atual prevalece sobre números históricos. Preserve alterações de outras sessões, em particular o Black Hole. Não faça reset, commit, publicação, compras reais, alteração de preços em Robux ou gravações em perfis de produção. Avise antes de operações externas pagas. Não interrompa um Play que outra pessoa esteja usando.

Você é o agente integrador. Use subagentes de balanceamento, mundo/Blender, coleção, UI, PvP e revisão independente conforme disponíveis. Defina um único editor por arquivo e uma única sessão de escrita no Studio. Divida resultados, não duplique implementações. Se estiver lendo o pacote completo, execute 01 a 08 em ordem. O agente de arte pode preparar os modelos de 03 e 06 em paralelo após fixar os IDs. Coordene o merge local dos módulos compartilhados. Corrija falhas e avance até a validação. Se estiver lendo uma etapa avulsa, execute só a seção recebida, confira os pré-requisitos no repositório e entregue o teste da etapa.

## Regras comuns

- Verifique a instância de Disaster Evolution e use Roblox Studio MCP, Blender MCP, Figma Free e os demais MCPs disponíveis conforme necessário. Nunca invente IDs ou testes. Se faltar uma arte publicada, mantenha um modelo local funcional e entregue fonte, export e pendência. Se faltar acesso ao Studio, prossiga com cálculos, arquivos e testes locais.
- Números em src/shared/Config. Matemática e regras puras em src/shared/Logic com testes em tests. O servidor decide dano, drops, compras, propriedade, progresso e premiações. Não confie no cliente. Preserve o protocolo, a trava de sessão do save, a regra de nunca salvar após falha de carregamento e as restrições de PaidRandom. Nomes de remotes só em RemoteNames.
- As bases simuladas da etapa 01 são referências. Áreas, quantidades novas, stats da classe 14, custos novos, efeitos e limites descritos nas demais etapas são parâmetros iniciais propostos. Calibre com evidências e informe o que mudou. Não remova funcionalidades para fazer o teste passar.
- Registre os arquivos, os comandos de teste, os resultados, os riscos e as decisões em um diário curto de integração. Após mudar código, rode lune run check fix conforme o projeto e confira o término “Pipeline completo: tudo OK”. Rode também o fwjelaa-check.ps1 sobre src pelo caminho vigente. Centralize as checagens que formatam arquivos no integrador. Sem testes executados, não declare a etapa validada.


## 08 • Valide a integração e entregue a comparação

Atue como revisor independente. Procure primeiro regressões que comprometam o primeiro rebirth, a economia ou saves. Rode os testes no estado final. Registre a revisão e diferenças locais relevantes. Não publique.

### Simulação de progressão

Compare A, cidade original com cálculo corrigido, B, cidade original redistribuída, e C, cidade expandida com C14. Reproduza as variantes com configurações isoladas ou snapshots sem reverter trabalho da equipe. Fixe as mesmas sementes, rotas, parâmetros e spawns comparáveis. Teste todos os oito spawns originais, os novos separadamente, cada R0–R10 e cada nível alcançável. Confira que o simulador usa os mesmos argumentos de Resistance.factor do servidor, incluindo nível e mínimo do alvo. Registre se o gerador difere do mapa em Play.

O bot de .lune/xprate.luau procura alvos eficientes sozinho. Para comparação histórica, use eficiência de 60% sem orbes, habilidades, PvP ou presentes. Confira a referência anterior de aproximadamente 8,7 min para o primeiro rebirth com a correção e cerca de 9 min no ensaio antigo. Recalcule A. Acrescente uma rota casual que segue alvos próximos e uma rota que prioriza novidades. Faça Play com as fontes reais de XP e concorrência. Mantenha separadas as estimativas do bot e as observações de sessão.

| Pergunta | O que medir | Critério inicial para investigar |
|---|---|---|
| R1 ficou mais lento? | Tempo mediano e p90 até R1, por rota | Mediana piorou mais de 5% ou p90 mais de 10% |
| A repetição melhorou? | Tempo até recuperar o teto anterior e até o primeiro alvo novo por ciclo | O ciclo demora mais e a novidade só aparece perto do fim |
| A cidade tem escolha? | XP/min, Scrap/min, participação por modelo, distância, espera e tempo em contato | Variação acima de 15% por nível ou rota dominante |
| A coleção dura? | Indicadores de 05, com e sem reserva de Scrap | Coleção anterior quase toda maximizada cedo ou favorito inacessível |
| O PvP interfere? | Tempo sem controle, perdas, bônus, repetição por dupla | Qualquer perda de progresso ou vantagem de farm combinada |

Um desvio é motivo para investigar. Ajuste densidade, acesso, resistência ou recompensa local antes de alterar sistemas globais. Rode A/B/C novamente após ajustes. Não afirme aumento de retenção sem dados de jogadores.

### Testes finais

- Valide respawn de megaconstruções, dano em área e duas destruições no mesmo frame, orbes, Black Hole, efeitos de cadeia, câmera e colisões. Verifique que não há sucção residual após o fim da habilidade. Registre falhas pré-existentes separadamente.
- Teste celular estreito, controles de toque, PC, qualidade baixa e alta, entrada e saída repetida de menus, BUY 3, skip, morte e reconexão. Compare tempo de frame, memória, instâncias e conexões antes e depois de ciclos completos. Diferencie emulador de aparelho real.
- Confira perfis novos, legados, restritos, falhas de carregamento, promoções, concessões concorrentes e recibos repetidos em ambiente de teste. Rode as verificações gerais da coordenação.
- Aproveite a telemetria existente, inclusive FirstMinutes se disponível, para avaliar primeira destruição, R1, abertura de Objects, primeira caixa, primeira estrela extra, primeiro alvo avançado e retorno à destruição depois da derrota. Evite eventos por frame ou por golpe. Separe os perfis por comportamento observado e apresente hipóteses de abandono como hipóteses.
- Entregue um resumo de alterações por arquivo, matriz A/B/C com números e parâmetros, checklist de assets e IDs, capturas de Play se disponíveis, testes aprovados, falhas e pendências. Indique como desativar separadamente áreas, balanceamento, coleção e PvP preservando itens e saves. Classifique o que bloqueia o lançamento e o que pode esperar.