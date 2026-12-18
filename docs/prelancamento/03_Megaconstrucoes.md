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


## 03 • Produza as megaconstruções e a classe 14

Use o pipeline real de Templates, ModelCatalog, CityBuildings, MergedModels, VisualModels, LodManager, CityPlans e WreckPresenter. Confira como o jogo calcula footprint, volume, pivô, vida e classe. Modele com Blender MCP ou o construtor procedural existente, priorizando formas simples, materiais da cidade, leitura à distância e custo no Low. Não dependa de malha externa sem fallback. Entregue os modelos editáveis e variantes de distância.

Cada linha é um pedido individual para o artista 3D. Os números são alvos iniciais para a cidade inteira após a expansão. Não conte o estádio comum como Mega Stadium.

| ID novo | Classe | Qtd. | Pedido de modelagem |
|---|---:|---:|---|
| ShoppingMall | 8 | 5 | Bloco largo de dois andares, cobertura com claraboia, entradas recuadas e toldos de três cores. |
| ConventionCenter | 9 | 4 | Pavilhão com três arcos brancos, frente envidraçada e pilares grossos. |
| NuclearPlant | 10 | 3 | Complexo compacto com duas torres de resfriamento e tubulações. Evite duplicar as torres já contadas no lote. |
| CargoShip | 10 | 5 | Casco azul-marinho, cabine branca atrás e contêineres empilhados em blocos de cor. |
| CruiseShip | 11 | 3 | Casco branco, três conveses escalonados, duas chaminés e janelas agrupadas. |
| SuspensionBridge | 11 | 2 | Duas torres vermelhas e cabos em arcos. Mantenha o piso transitável quando a superestrutura for destruída. |
| SuperSkyscraper | 12 | 4 | Fachada azul, base larga, recuos no topo e heliponto. Diferencie do Skyscraper existente. |
| MegaStadium | 13 | 2 | Anel oval de arquibancadas, cobertura segmentada e quatro refletores. |
| SpaceCenter | 13 | 2 | Hangar de montagem, torre de serviço e foguete branco preso à plataforma. |
| MegaTower | 14 | 3 | Torre de três volumes escalonados com anéis luminosos discretos. |
| GrandSpire | 14 | 1 | Marco central mais alto do horizonte, quatro apoios, corpo afunilado e um núcleo âmbar visível entre eles. |

Trate cada lote como um alvo com um único crédito de XP/Scrap. Separe dano visual por partes da recompensa lógica. Nos marcos mais fortes, faça uma placa se soltar, a fachada abrir rachaduras e a estrutura colapsar na direção coerente com o ataque. Respeite o caminho especial do Black Hole, sem blocos gigantes, dano extra de cadeia ou sucção após o fim.

Para C14, comece com 100 mil HP e 22 mil XP para MegaTower. Experimente 1,4× a vida e 1,4× o XP para GrandSpire, sem reaplicar o multiplicador de volume. No primeiro Magma Titan, teste ~10 s e ~14 s de dano passivo. Ajuste se jogadores evitarem esses alvos ou se apenas um lote dominar o XP. Confira como a recompensa funciona no nível máximo do último rebirth, quando XP pode estar limitado. Dê crédito visível ao progresso já existente de Scrap e coleção, sem criar nova moeda. Valide destruição simultânea, respawn, câmera próxima e distante, tamanho das colisões, navegação e orçamento de geometria. Reduza duplicação de malha antes de reduzir a variedade.