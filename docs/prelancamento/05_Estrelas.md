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


## 05 • Faça as duplicatas valerem a pena e prolongue as estrelas

Separe descoberta, evolução do favorito e conclusão total. Quero que o jogador casual experimente Objects no R1 e que o conquistador ainda tenha objetivos ao chegar ao R10. Não reduza as chances escondido. Use WindConfig, Wind.addCopy, lógica de promoção, WindService, PlayerData e a tela de evolução.

A primeira cópia desbloqueia o objeto com uma estrela. Teste estes custos adicionais em peças, apenas para a coleção normal.

| Raridade | 1→2 | 2→3 | 3→4 | 4→5 | Total |
|---|---:|---:|---:|---:|---:|
| Common | 2 | 3 | 4 | 6 | 15 |
| Uncommon | 2 | 3 | 5 | 8 | 18 |
| Rare | 2 | 4 | 6 | 10 | 22 |
| Epic | 3 | 5 | 8 | 12 | 28 |
| Legendary | 3 | 6 | 10 | 15 | 34 |
| Mythic | 4 | 8 | 12 | 20 | 44 |

- Mantenha as regras específicas de Event e Exclusive. Versione o save. Nunca reduza estrelas, peças ou a fração já cumprida da próxima promoção. Converta pelo maior entre saldo anterior e progresso proporcional arredondado para cima. Processe excedentes conforme a regra de promoção, uma única vez. Teste saves com valores ausentes e reconexão durante migração.
- Corrija o caso em que addCopy retorna peça no máximo sem incrementar o saldo. Retorne um resultado explícito de desbloqueio, peça, promoção ou compensação. No máximo, teste devolver 5% do custo unitário em Scrap, arredondado para baixo, usando preço do servidor. Para fontes gratuitas defina compensação fixa conservadora ou zero conforme a economia. Evite ciclos lucrativos. Mostre o valor efetivamente creditado. Nunca exiba +1 PIECE sem crédito.
- BUY 3 deve resolver cada resultado na ordem, inclusive se a primeira cópia completar cinco estrelas. Faça a transação uma vez e reconcilie a UI após skip ou reconexão. Não dependa do fim da animação para conceder o item.
- Mantenha a promoção direta por Gears e o saldo de peças que ela preserva. Reavalie se as peças já bastam para outra promoção. Verifique a tabela vigente. Com 5 Gears no R2 e mais 10 a cada rebirth seguinte, são 405 até R10. Uma sequência de 10, 20, 35 e 60 custa 125. Isso permite três favoritos completos sem contar outras fontes. Compare essa opção com um custo por raridade que preserve Common e Uncommon e teste aumentos de 10%, 20%, 30% e 40% nas demais. Só aplique o aumento se a simulação demonstrar necessidade.
- Simule ao menos 1.000 trajetórias por perfil com sementes repetíveis, usando a renda medida, presentes, garantias, drops e compras possíveis. Compare casual que joga em sessões curtas, conquistador que prioriza o favorito e colecionador que alterna caixas. Registre em R1, R3, R5, R7, chegada ao R10 e após jogar no R10 a mediana e os percentis 10 e 90 de itens únicos, máximos, duplicatas sem utilidade, tempo até a primeira evolução e custo por favorito. Separe o efeito trivial de a última caixa só abrir em R10. Não use esse bloqueio sozinho como evidência de longevidade.