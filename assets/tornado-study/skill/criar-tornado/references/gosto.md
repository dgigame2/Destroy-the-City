# O que o usuário aprovou e recusou

Tirado das rodadas do Breeze, do Dust Devil e do Tornado (22 e 23/12/2026). Vale para qualquer tornado, salvo pedido em contrário.

**Resumo:** corpo de vento pintado em camadas organizadas, sem miolo sólido e sem emenda entre modelo e efeito; grande; com fundo escuro e faixas claras; vento e poeira saindo; silhueta, paleta e objetos só dele. Exemplos aprovados: Dust Devil v7 (fino, nervoso) e Tornado v1 (grosso, pesado).

## Aprovado

| Tema | Decisão | Palavras dele |
|---|---|---|
| Movimento | Lâminas nascem no pé, sobem pela espiral, derramam pela boca e somem | "gostei da vfx usada no modelo, e da animação" |
| Corpo | Serpenteia como saca-rolha | "o corpo ta daora" |
| Boca | Apontada para cima na maior parte do tempo | "é mais ideal que o funil esteja na maior parte do tempo apontado pra cima" |
| Cor | "Faixas": cada lâmina de uma cor só, três cores espalhadas em todas as alturas | "faixas eu achei mais lgl" |
| VFX | Modelo inteiro **mais** rastros, pinceladas e poeira por fora | Achou melhor que o Breeze do jogo |
| Assinatura | Elementos próprios do tornado; no Breeze, folhas e capim | Sentiu falta quando não tinha |
| Corpo de vento pintado | Pinceladas transparentes em camadas concêntricas, todas na mesma hélice (Dust Devil v5) | "eu gostei desse novo estilo" |
| Mistura | Nada opaco no corpo; a densidade cai aos poucos de dentro para fora (Dust Devil v7) | "tem que ser mais mixado", depois "aprovo" |
| Forma pesada | Tornado v1, aprovado na primeira versão: coluna grossa, duas faixas largas (clara e escura), nuvem escura em volta da boca, raios curtos, tábuas e pedras | "Aprovo", sem comentar cada item |
| Vento saindo | Névoa e fitas que escapam da boca e do pé e ficam para trás | Pediu nos dois tornados |
| Profundidade | Interior escuro e fundo, faixas claras saltadas, raios diferentes por camada | Pediu com duas imagens |

## Recusado

| O que foi feito | Por que não serviu | Regra |
|---|---|---|
| Topo com as mesmas peças do pé | "parece muito mais vazio" | A área cresce com o raio: o alto precisa de lâminas que só existem lá (`Coroa`, `Aro`) |
| Parede acabando numa altura só | "o funil acaba reto" | Cristas tombadas, de alturas diferentes, cobertas por lâminas |
| Boca simples vista de cima | É a vista que o jogador mais tem | Julgar primeiro de cima |
| Giro limpo, sem balanço | Estável demais, parecia artificial | Corpo com atraso entre o pé e o topo |
| Boca balançando 14° em média | "parece uma peça de peão estranha" | Cerca de 2° de média; o balanço fica no meio do corpo |
| Degradê claro em cima, escuro embaixo | Parece tornado real, estranho em jogo fictício | Cores chapadas e separadas, com contraste |
| Versão só com VFX | "não gostei de ter tirado os modelos 3d" | VFX **soma**, nunca substitui as lâminas |
| Pouco VFX | Parecia "modelo", não vento | VFX tem que ser bem visível |
| Corpo com o mesmo tamanho em tudo, sem profundidade | "isso é muito ruim" | Fundo escuro recuado, faixas claras saltadas, camadas em raios diferentes |
| Dust Devil com o corpo do Breeze em outra cor (v2) | "estão parecendo quase um recolor" | Perfil, balanço, objetos e paleta próprios, partindo da forma que está no jogo |
| Anéis grossos inclinados e soltos (v3) | "um monte de argola jogada estranha" | Faixas contínuas do pé à boca, na mesma hélice; nenhum efeito cruza o corpo |
| Malha contínua opaca (v4) | "muito sólida, sem VFX", "praticamente igual o original" | "Mais organização" não é "mais sólido". Cone listrado de silhueta lisa também conta como sólido |
| Faixas escuras demais (v4) | "as faixas tem que ser mais claras" | A maior parte do corpo nos tons médio e claro; o escuro é só o fundo |
| Corpo afinado inteiro (v5) | "perdeu tamanho, e imponência" | "Mais fino" vale para pé e cintura; boca e porte continuam grandes |
| Cone opaco dentro do vento (v6) | "dá pra perceber claramente quando para de ser modelagem 3d e vira vfx" | Sem miolo opaco. Peça 3D só no que é objeto: pedra, graveto, torrão, onda do chão |
| Lote de vários tornados de uma vez (`art-rework`) | Recusado inteiro, com nota 9 do revisor | Um por vez. Nota de revisor não vale como gosto dele |

## Reprovado nos testes, antes de mostrar

- Fumaça pequena e rápida em partícula: vira salsicha borrada.
- Partícula esticada em risco reto: parece agulha.
- Textura de faísca com brilho em estrela: parece purpurina.
- Quatro cascas de pincelada: tapam as lâminas de lado. Ficaram duas.
- Rastro que recomeça do pé: a ponta fica cortada em quadrado.
- Fundo escuro e faixas claras na mesma malha transparente: aparecem quadrados escuros (ver `tecnica.md`, seção 7).
- Avesso das faixas tão largo quanto a frente: tapa o fundo escuro e a boca fica lavada. Avesso com 45% da largura.
- Um "cone de sombra" opaco pequeno para dar contraste: traz de volta o miolo sólido.

- Cinza exato da paleta do jogo: na luz do céu parece gelo, e o Tornado ficava perto do Breeze.
- Nuvem na altura da boca: tapa o corpo de frente. Ela fica acima e por fora.

## Por que o Tornado passou de primeira

O Dust Devil levou sete versões. No Tornado, estas checagens foram feitas antes de mostrar (leitura minha, ele só disse "Aprovo"):

- A tabela de recusas foi conferida a cada versão interna, e cinco foram descartadas sem mostrar.
- Silhueta, objetos e efeito próprio foram decididos antes das cores.
- Os três tornados novos foram vistos lado a lado (`Par` = `trio`): se dois parecem o mesmo, refaça.
- Foram conferidos quadros parados de perto, de frente e de cima.

## Como ele trabalha

- Vídeo primeiro. Ele decide vendo em movimento, ao lado do que já existe.
- Cada crítica corrige **uma** coisa e o resto continua valendo. Antes de mostrar, releia a tabela: a v4 consertou a bagunça e perdeu o VFX, a v5 consertou o VFX e perdeu o tamanho.
- Manda imagem de um quadro parado: confira quadros parados de frente, de cima e de perto, não só o movimento.
- Escolhe bem entre duas versões lado a lado. Descreve pouco em palavras técnicas: traduza.
- "ainda n faz nd, calma" significa parar e só anotar.
- Aprovar o visual **não** é autorizar a pôr no jogo, nem a começar a próxima forma. Cada um é um pedido separado: depois do "Aprovo" do Tornado, ele disse para não fazer o Supertornado ainda. Salve, anote e espere.
