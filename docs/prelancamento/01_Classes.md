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


## 01 • Redistribua as classes sem atrasar o início

Implemente primeiro na planta atual, sem áreas novas. Revise MatchConfig.Resistance, Logic/Resistance, MatchCity.infos, CityGen, CityService, TornadoService, TargetBars e .lune/xprate.luau. Salve a linha de base antes da mudança. Registre classes, quantidades, HP, XP, Scrap, tempo de destruição e XP/min por nível. Garanta que o simulador passe level e info.MinLevel para Resistance.factor como o servidor.

Preserve as classes 0–5, os mínimos individuais, as exceções dos modelos pequenos e o dano de 20% por classe acima. Preserve GlassTower em C6. Use mapeamento explícito por modelo e referências de escala por classe separadas dos limites automáticos. Os valores de referência abaixo servem para calcular o multiplicador de HP/XP pela fórmula atual. **Nunca copie a coluna de escala para a sequência de limites Min**. Ela não é crescente. Mantenha os limites automáticos ordenados. Audite os outros mapas e restrinja a redistribuição a Garden Village quando necessário.

| Classe | Modelo | Quantidade inicial | Referência de escala | HP base | XP base |
|---|---|---:|---:|---:|---:|
| 6 | GlassTower | 57 | 40 | 8.300 | 1.600 |
| 7 | OfficeTower | 33 | 45 | 9.300 | 1.750 |
| 8 | Tower | 25 | 66 | 12.600 | 2.200 |
| 9 | Museum | 4 | 111 | 17.000 | 3.400 |
| 10 | TwinTowers | 4 | 60 | 22.500 | 4.900 |
| 11 | SpireTower | 6 | 115 | 30.000 | 5.900 |
| 12 | Skyscraper | 9 | 238 | 40.500 | 8.600 |
| 13 | Stadium | 1 | 560 | 65.000 | 14.000 |
| 14 | Reservada para 03 | 0 | calibrar pelo modelo | 100.000 | 22.000 |

Todos os pontos na tabela separam milhares. O HP final muda pelo fator de escala. Valide o lote real. A versão ensaiada deu cerca de 6,8–8,6 s de contato contínuo das formas de estreia nas classes 6–13. Use um teste que confira quantidade e tipo de cada modelo, limites de dano e XP. Ao separar os fatores, preserve o cálculo de modelos não afetados. Confira se efeitos, hitboxes e recompensas aceitam classe 14.

Referência histórica com três spawns e um bot por rota, antes da expansão — variação da média de XP/min nos níveis 16–24 de −3,0%, −1,6%, +1,8%, +4,3%, +14,7%, +6,0%, −4,2%, +6,2%, +14,4%. Os níveis 1–15 ficaram estáveis em uma rota. Um dos percursos do nível 24 acelerou cerca de 54%, então inspecione dispersão e rota antes de aprovar. No nível 24 ainda não havia alvo C14. Entregue comparação com a cidade atual, sem extrapolar os resultados para o mapa futuro.