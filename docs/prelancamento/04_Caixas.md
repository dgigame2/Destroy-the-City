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


## 04 • Reorganize as caixas e a descoberta da coleção

Leia WindConfig, Logic/Wind, WindService, PlayerData, PaidRandom, Grants, Perks, RetentionService, WindClient e IndexMenu. Faça um catálogo orientado por dados que suporte dez caixas e 30 objetos de caixa. Mantenha Cow, Shark, Baby Dragon e outros especiais separados. Preserve chaves e IDs existentes, especialmente os nomes internos IceCreamStand e FoodCart. R significa número de rebirths concluídos.

| R | Caixa | Conteúdo | Scrap por unidade |
|---:|---|---|---:|
| 1 | Neighborhood | Car, Cone, Mailbox | 500 |
| 2 | Public Works | Barrel, Hydrant, Truck | 1.500 |
| 3 | Airport | IceCreamStand, FoodCart, Plane | 4.000 |
| 4 | Industrial | OilTank, Excavator, CoolingTower | 5.000 |
| 5 | Financial | ATM, ArmoredTruck, BankVault | 6.000 |
| 6 | Harbor | Container, Crane, CargoShip | 7.500 |
| 7 | Ocean | Buoy, Submarine, CruiseShip | 9.000 |
| 8 | Metropolitan | Bus, Train, Skyscraper | 11.000 |
| 9 | Aerospace | Helicopter, Jet, Rocket | 13.000 |
| 10 | Ultimate | Satellite, Meteor, MiniBlackHole | 16.000 |

Os preços de R4 a R10 são hipóteses. Calibre pelo Scrap real do ciclo. Meta inicial para teste — um jogador sem bônus pagos, que começa a nova etapa sem saldo, deve conseguir experimentar a caixa recém-aberta em uma fração razoável do ciclo. Meça antes de fixar. Para R10 use o tempo de uma sessão curta após alcançar o teto. Evite exigir horas só para descobrir o primeiro item. Não aumente preços por jogador.

1. R1 continua liberando Objects. Mostre no Index quais caixas vêm depois. Em CRATES, priorize a última caixa liberada e mantenha acesso fácil às anteriores. Preserve as compras de 1 e 3, custo total, saldo, probabilidades individuais, feedback de erro e skip. Evite reduzir dez cartões até caberem juntos.
2. Valide a compra no servidor com o nível de rebirth, saldo, quantidade, elegibilidade e PaidRandom. Mantenha as chances atuais das três caixas iniciais na primeira comparação. Para as novas, simule 55/30/15 na ordem da tabela e compare com 50/30/20. Use Wind.crateOdds como fonte única da UI. Raridade do catálogo e chance naquela caixa devem ser legíveis separadamente. Não faça o rótulo Legendary prometer uma probabilidade.
3. Aplique o desbloqueio também aos novos drops normais da cidade quando apropriado. Mapeie cada ID para um template de fato presente ou classifique explicitamente como exclusivo de caixa. Preserve a primeira cópia garantida após 25 destruições elegíveis para os itens de cidade. Mostre o contador real no detalhe. Para itens disponíveis só em caixas, forneça caminho de coleção por mérito sem compra aleatória para quem tiver restrição, usando a progressão existente e validação do servidor.
4. Preserve toda posse, peças, estrelas, equipamentos e recompensas já concedidas. Mantenha equipável o que foi ganho legitimamente, mesmo com a caixa agora bloqueada. Preserve o acesso anterior dos perfis R1/R2 às caixas existentes que já podiam comprar, com migração versionada e idempotente que diferencie contas novas. Confira Starter, recompensas gratuitas, login nos dias 5 e 7 e presente de 60 min. Preserve os prêmios. Impeça o contorno das restrições e o resgate duplo. Não transforme um presente em permissão de compra.
5. Para cada nova caixa, defina raridades coerentes com a utilidade. Sugestão por trio — Industrial e Financial de Uncommon a Epic, Harbor e Ocean de Rare a Legendary, Metropolitan e Aerospace de Epic a Mythic, Ultimate de Legendary a Mythic. Inclua Mythic em cores, índice, filtros, efeitos e ordenação. Diferencie os objetos por função. Evite tornar todo item antigo inútil.

Teste R0–R10, contas antigas e novas, rota sem Robux, tentativas fora da faixa, saldo exato, restrição e acesso sem resposta de política, compras rápidas, tela pequena e reconexão.