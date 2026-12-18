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


## 02 • Expanda Garden Village com quatro regiões

Amplie a ilha contínua da partida Normal. Use RunConfig, CityPlans, DistrictConfig, RegionConfig, CityWorld, CityGen, Regions, ZoneBalance, HorizonClient e os limites atuais de câmera, terreno e colisão. Antes de adicionar quadras, desenhe uma planta com vias, distâncias, spawns, terreno utilizável e densidade de alvos. Preserve IDs estáveis usados por saves e configs, os caminhos iniciais, a praça, as áreas seguras, o aeroporto e os marcos existentes. Reaproveite bairros compatíveis. Não crie lobby, teleportes, barreiras ou cidades separadas.

| Área | Recomendação | Composição e função |
|---|---|---|
| Financial District | R3–5, níveis 17–19 | Torres de vidro, bancos, estacionamentos e avenidas com shopping e centro de convenções. Distribua alvos C7–9 entre alvos menores. |
| Industrial Complex | R5–7, níveis 19–21 | Silos, refinarias, tubulações e uma usina em módulos. Reutilize o polo industrial e diferencie-o com laranja e aço. |
| Mega Port | R6–8, níveis 20–22 | Cais, contêineres, navios, guindastes e pontes. Garanta contato de terra com os alvos. Não exija entrar no mar nem modifique a locomoção. |
| Upper City | R8–10, níveis 22–24 | Avenida de acesso e marcos altos com silhuetas diferentes. Deixe a Grand Spire visível de longe sem esconder o centro do mapa. |

Use recomendações informativas nos banners atuais. Distribua as novas construções da etapa 03 entre rotas que façam sentido. Em cada bairro, dê ao jogador um alvo secundário enquanto o marco principal regenera. Não concentre toda uma classe num só canto. Conecte as regiões com rotas que também tenham utilidade para jogadores abaixo do nível recomendado.

Meça cobertura de alvos por distância para os oito pontos de partida, tempo até encontrar a classe da forma e rotas sem alvo. Gere a planta duas vezes com a mesma semente e confira IDs e posições. Garanta que cliente e servidor concordem, que hitboxes não invadam pistas, água ou praça e que os testes de cidade continuem válidos. Entregue mapa superior anotado, quatro imagens no nível do jogador e medições de desempenho antes/depois.