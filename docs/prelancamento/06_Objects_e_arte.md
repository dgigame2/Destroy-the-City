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


## 06 • Crie os 21 Objects, os ícones e as animações das sete caixas

Use os IDs de 04. Confira o catálogo e a semântica real de cada Kind antes de conectar qualquer efeito. Cada objeto precisa de modelo orbital, ícone, entrada no Index, descrição fiel em inglês, raridade, efeito e prévia. As opções abaixo são direções de arte e efeitos para testar. Use as fórmulas existentes e compare em uma e cinco estrelas com um item atual da mesma função. Se dois itens tiverem o mesmo efeito, diferencie o ritmo ou a intensidade dentro dos parâmetros existentes. Evite multiplicadores cumulativos descontrolados.

| Caixa | ID | Silhueta | Kind sugerido |
|---|---|---|---|
| Industrial | OilTank | Tanque laranja com faixa preta | Hp |
| Industrial | Excavator | Escavadeira amarela com pá erguida | Burst |
| Industrial | CoolingTower | Torre de concreto estreita no meio com vapor | Auto |
| Financial | ATM | Caixa eletrônico verde com nota saindo | Scrap |
| Financial | ArmoredTruck | Blindado azul com para-choque largo | Hp |
| Financial | BankVault | Cofre quadrado com roda dourada | Scrap |
| Harbor | Container | Contêiner vermelho com duas travas | Hp |
| Harbor | Crane | Guindaste amarelo com gancho | Blast |
| Harbor | CargoShip | Navio baixo com três blocos de carga | Xp |
| Ocean | Buoy | Boia listrada com luz | Heal |
| Ocean | Submarine | Submarino amarelo com periscópio | Speed |
| Ocean | CruiseShip | Transatlântico branco de dois conveses | Auto |
| Metropolitan | Bus | Ônibus urbano com para-brisa amplo | Speed |
| Metropolitan | Train | Trem expresso com nariz inclinado | Burst |
| Metropolitan | Skyscraper | Torre de vidro com antena | Xp |
| Aerospace | Helicopter | Helicóptero verde com rotor largo | Auto |
| Aerospace | Jet | Jato prateado de asas triangulares | Speed |
| Aerospace | Rocket | Foguete branco com aletas vermelhas | Skill |
| Ultimate | Satellite | Satélite dourado com painéis azuis | Skill |
| Ultimate | Meteor | Rocha rachada com núcleo laranja | Burst |
| Ultimate | MiniBlackHole | Núcleo escuro com anel roxo inclinado | Blast |

Blast segue a função de puxar do projeto. Scrap respeita o intervalo de concessão configurado. MiniBlackHole é um colecionável visual e usa o efeito existente. Não instancie a habilidade do Void Storm, sucção persistente, novas cadeias de dano ou física de destroços. Separe os IDs de modelos de cidade dos objetos equipáveis em registros próprios.

**Produção.** Use Blender MCP para as malhas low-poly com pivô central, escala orbital consistente, sem colisão e materiais simples. Faça as sete caixas partindo do formato das três atuais. Em Industrial use faixas de obra, Financial uma roda de cofre, Harbor travas de contêiner, Ocean escotilha, Metropolitan skyline, Aerospace aletas e Ultimate anel orbital. Confira a leitura de cada silhueta em 32 e 64 px. Use Figma grátis se ajudar a conferir o conjunto.

Para toda imagem ou ícone que precisar pedir ao usuário, escreva um prompt completo e autônomo por arquivo, com nome, papel na UI e tamanho. Entregue os 21 prompts de item e sete de caixa mesmo se produzir a arte localmente. Exemplo para Excavator.png

> Ícone quadrado de uma escavadeira amarela compacta com a pá levantada à direita, esteiras azul-marinho e cabine ciano. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

**Abertura.** Reutilize o sistema atual. O servidor determina e concede o resultado antes da apresentação. Teste entrada de 0,18 s, dois balanços em 0,35 s, pausa de 0,12 s, abertura de 0,20 s e revelação de 0,60 s. Identifique a raridade por nome, cor e som. Acrescente até 0,35 s aos raros. Não simule quase ganhar outro item. O gesto característico dura dentro desse tempo — pistão industrial, giro do cofre, destravar do contêiner, onda curta, janelas acendendo, ignição, anel se expandindo. Mantenha a opção de pular imediatamente e apresente BUY 3 em paralelo. Mostre nome, raridade e resultado de 05 sem cobrir os botões. Limpe câmera, som, partículas e conexões ao fechar, morrer ou trocar de tela. Em qualidade baixa reduza partículas e preserve o impacto pela escala e pelo som.