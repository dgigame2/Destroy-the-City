# Como o tornado funciona

Ler ao criar assinatura, efeito próprio ou mexer no corpo. As seções 1 a 6 são do kit de lâminas (`assets/kit`, Breeze); a 7 é do kit de vento pintado (`assets/kit-vento`, Dust Devil), o indicado para formas novas. As seções 5 e 6 valem para os dois.

Sumário: 1. Ideia central · 2. Camadas · 3. Movimento · 4. VFX · 5. Limites do Roblox · 6. Erros e correções · 7. Corpo de vento pintado

## 1. Ideia central

O funil é `r = R · h^P`. Escalar uma peça em volta do pé por `(s^P, s, s^P)` a mantém encostada no mesmo funil, só que mais alta. Girar `K · ln(s)` a faz deslizar pela própria espiral. Assim cada lâmina nasce, sobe e some usando só `Size` e `CFrame`, com `BulkMoveTo`. Sem shader, sem bone, sem malha editada por quadro.

Por que não o simples: uma malha inteira girando parece pião; anéis empilhados parecem mola; tiras de largura constante parecem broca. Todos foram feitos e descartados.

Se uma camada **só gira**, a hélice precisa inclinar contra o giro para parecer que sobe. Se a peça **anda pela trilha**, a hélice segue a trilha. Trocar as duas faz o tornado descer.

## 2. Camadas

| Família | Qtde | Papel |
|---|---|---|
| `Fundo` | 4 | Massa escura entre as outras |
| `Larga`, `Media` | 7, 6 | Corpo |
| `Coroa` | 11 | Só no alto: enche o topo |
| `Aro` | 6 | Fios longos em volta da boca |
| `Gancho` | 7 | Fios finos por fora |
| `Dentro` | 9 | Lâminas vistas pela boca |
| `Vaso` | 1 | Interior, normais para dentro, borda em 10 cristas |
| `Nucleo` | 3 | Miolo, só embaixo |
| `Saia`, `CascaPo` | 6, 4 | Poeira no chão |
| `Casca` | 2 | Pinceladas transparentes por fora |
| Rastros | 25 | 10 de corpo, 10 riscos curtos, 5 soltos |
| `Assinatura` | 15 + 3 | Soltas e presas na ponta do aro |

Raios sem briga: dentro 0,73; parede 0,85; fundo 0,89; de fora 0,94 a 1,16; cascas 1,13; rastros 1,16 a 1,44. Camada nova precisa de raio próprio, ou as superfícies furam uma à outra.

`src/cores.py` tem `MAPA`: a lista de cores de cada família, alternada por número. É isso que espalha as três cores. Se uma sumir, mude ali.

## 3. Movimento

- **Subida:** freia perto da boca (`0,3u + 0,7(1-(1-u)²)`). Com velocidade igual, o topo fica pelado.
- **Balanço:** `Orbit` desloca o corpo e `Twist` atrasa o topo. `Up` acalma a boca e tira a inclinação dela.
- **Andar:** molas por altura, mais moles em cima; o topo atrasa e passa do ponto. Teleporte (salto maior que meia altura) zera as molas e a poeira.
- **Poeira:** fica 55% onde nasceu, o resto acompanha.
- Duração de cada família divide 8 s; o laço fecha sozinho.

## 4. VFX

- **Casca:** trecho do funil com pinceladas recortadas (`src/vento.py`), subindo e girando como as lâminas.
- **Rastros:** a ponta sobe e desce em cosseno, sem parar. Desligar e religar deixa a ponta quadrada.
- **Partícula:** só no pé, 3 jatos, 9 por segundo, somem **encolhendo**, não borrando.
- **Efeito próprio:** por fora, em pouca quantidade, com cor do conceito. Fagulha: poucas, curtas, subindo. Raio: curto, raro, com intervalo irregular. Nenhum dos dois foi testado neste kit: comece pequeno e confira no Roblox.

## 5. Limites do Roblox (falham em silêncio)

- Imagem criada em código (`EditableImage`) **não desenha** em `ParticleEmitter`, `Beam` nem `Trail`; só em `MeshPart`. A propriedade aceita, mas sai branco ou nada.
- O recorte transparente da textura só vale com `Transparency` acima de zero (`CUT = 0.02`).
- `EditableMesh` não recentraliza os vértices: subtraia o centro.
- Textura criada em `exportar.py` precisa ser salva em `texturas/` antes de copiar e reduzir; sem isso a peça sai preta.
- O `TornadoVfx` do jogo não move o corpo que está atrás da câmera: para esconder o tornado antigo, ponha-o longe **na frente** e abaixo do chão.
- Malha dinâmica reserva memória máxima: crie cópia com `FixedSize` e destrua a original.
- Partículas e rastros só usam textura já publicada. O kit usa `rbxassetid://70620148242875`, fumaça do próprio jogo. Publicar textura nova na conta precisa do OK do usuário.
- As peças `neon` do `MAPA` vão sem textura, só com a cor `cores.neon`. Neon com textura não foi testado aqui.
- Malha com ossos: `AddBone` precisa de `Virtual = false`, e os `Bone` são criados à mão dentro da peça. `part.Size *= altura` funciona com ossos.
- Ordem de desenho de transparentes: seção 7. É a armadilha mais cara; custou várias rodadas.
- Para testar um valor por fora com o place rodando, o `RenderStepped` do teste sobrescreve; use `task.defer` dentro de um `RenderStepped` seu.
- APIs mudam: antes de usar uma que não esteja no kit, consulte `get_best_practices` e a documentação pelo MCP do Studio.

## 6. Erros e correções

| Parece | Causa | Correção |
|---|---|---|
| Pião | Tudo gira junto | Peças que nascem e somem; `Twist` alto |
| Cone sólido no meio | Miolo alto | Miolo só até onde o interior começa |
| Anéis empilhados | `espiral` alta demais | Baixar |
| Serrilhado entre lâminas | Vizinhas **em ângulo** no mesmo raio | Ordenar por ângulo e alternar raios (o kit já faz para `Larga`, `Media`, `Coroa`) |
| Lâmina dobrada | Ondulação entrou no ângulo | Calcular o ângulo antes de ondular |
| Pontas espetadas acima da boca | Crista alta demais | Até 10% da altura |
| Madeira | Riscos finos na textura | Cor chapada |
| Massa sem forma de longe | Falta borda clara ou interior escuro | Clarear `Aro`/`Coroa`, escurecer `escuro` |
| Objetos em fila | Ângulo e tempo na mesma sequência | Duas sequências diferentes (o kit usa 0,5698 e 0,7549) |
| Poeira invisível de cima | Normais para fora | Virar para dentro (`flip`) |

## 7. Corpo de vento pintado

Arquivos: `src/corpo.py` pinta e monta; `roblox/src/Tornado.luau` move. Tudo parte de `conceito.json`.

**Como é feito.** Uma imagem só (1024×768) com oito pinceladas. A malha são tiras que seguem a mesma hélice em raios diferentes, cada uma com um pedaço da imagem. Onze ossos por camada, do pé à boca, dobram o corpo. Todas as camadas usam a mesma espinha e mudam só no raio e na velocidade, por isso nada se atravessa.

| Camada (de dentro para fora) | Raio, em bocas | Papel |
|---|---|---|
| `escuro` | 0,97, virada para dentro | Fundo: aparece na boca e nas frestas |
| `f0`, `f1`, `f2` | 0,92 a 0,99 | Três faixas claras de larguras diferentes (1,1 / 0,85 / 0,6) |
| `meio` | 1,05 e 1,17 | Fios soltos: fazem a passagem do corpo para o ar |
| `risco` | 1,12 em diante | Riscos claros curtos |
| `veu` | 1,28 | Quase nada, só fiapos |
| `risco` solto | 1,36 a 1,55 | Arcos grandes: dão porte |

**Como evitar a emenda entre modelo e efeito.**
- Nenhuma parte do corpo é opaca.
- A quantidade de tinta cai aos poucos com o raio. Se uma camada pula de cheia para vazia, aparece a linha.
- A beirada de cada faixa se desfaz em fios com opacidade própria, sem corte liso.
- Parte da poeira nasce **dentro** das faixas (alturas 0,34, 0,6 e 0,84) e sai.
- A normal das tiras é puxada para cima: luz parecida na volta toda, sem cara de peça maciça.

**Ordem de desenho (medido com cores de teste no Studio).**
1. Dentro de uma malha transparente, o Roblox reordena os triângulos. Escuro e claro na mesma malha viram quadrados escuros piscando.
2. Entre malhas, ele ordena pela geometria **já deformada**. Não adianta mover a peça e compensar nos ossos, nem criar osso-guia, nem igualar as caixas: tudo isso falhou.
3. O que funciona: duas malhas, `Fundo` (escuro) e `Vento` (claro), com o `Fundo` recuado de verdade para longe da câmera. Recuo de 0,1 altura ainda falhou; a partir de 0,2 ficou estável em todos os quadros; usamos 0,3 (`BACK_AWAY`).
4. Claro sobre claro na mesma malha não mostra o erro, por isso todo o vento claro pode ser uma malha só.
5. Não testado: vidro e água da cidade, que também são transparentes.

**Faixas.** Sobem retas e se deitam perto da boca, então afinam e se enrolam na borda. No pé viram fios de corda. O avesso tem 45% da largura da frente, para o fundo escuro aparecer.

**Balanço.** `Orbit` 0,17 e `Twist` 4,6 no corpo, `Up` 0,85 na boca. O mesmo giro em todos os ossos de uma camada: a hélice nunca torce nem rasga.

**Vento saindo.** Pontos que rodam no funil e soltam névoa macia para fora (`breath` no Luau); a névoa fica no ar e não gira junto. Fitas (`FLINGS`) nascem já fora da boca, sobem abrindo e afinam até sumir; o rastro é limpo antes da próxima, senão risca do fim ao começo.

**Peso.** 10,4 mil triângulos de corpo em duas peças. O script custa cerca de metade do Breeze, com menos chamadas de desenho; em troca, há muito mais transparência sobreposta, que pesa em celular fraco. Não medido em celular.

**O que a forma Tornado acrescentou** (aprovada em 23/12/2026; exemplo em `assets/tornado-aprovado/`):
- **Paleta com muito contraste entre claro e escuro:** ponha *tudo* que é escuro na malha `Fundo` (fundo, avessos e a faixa escura) e deixe só o claro no `Vento` (`ESCURAS` em `corpo.py`). Com a faixa escura no `Vento`, apareceram blocos cortados.
- **Tamanho do fundo:** recuado, ele parece menor que as faixas e lembra um miolo sólido. Raio multiplicado por 1,13 (`LONGE`) resolve.
- **Avesso escuro pode ser largo** (90%): a faixa contorna a borda sem parecer cortada. O avesso claro continua fino.
- **Cinza vira azul de gelo** na luz do Studio. Use cinza neutro puxado para o quente e mais escuro que o desejado.
- **Raio:** zigue-zague em Neon, por fora das faixas e no rumo delas, aceso por 0,26 s em intervalo irregular. Precisa ser peça **sem ossos**: com três raios com ossos, 16 tornados rodavam a 6 fps; com raios rígidos, a 82 fps na mesma medição. Ligar e desligar a transparência não era a causa.
- **Nuvem em volta da boca:** oito pontos lentos, fora do raio da boca e acima dela, espalhando 75 graus. Com espalhamento pequeno vira rolinho; na altura da boca tapa o corpo de frente.
- **Contorno liso:** 40 lados por volta (`SEG`). Com menos, a borda da faixa larga fica quebrada de perto.
- **Meça sempre com 16 tornados**, não só com um: com um só, o problema dos raios não aparecia.
- **Queda de fps sem causa clara:** crie os 16 tirando uma parte de cada vez (raios, fundo, vento, partículas, objetos) e compare. Levou um minuto e desmentiu o primeiro palpite, que era a transparência.
- **Pontos fracos que ficaram:** de frente, contra o céu, as faixas claras puxam para o branco azulado; de alguns ângulos dá para ver as bolinhas da nuvem.
