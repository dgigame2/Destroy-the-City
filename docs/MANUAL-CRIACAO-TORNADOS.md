# Manual de criação de tornados

Estudo feito em 22/12/2026 para o Disaster Evolution. Resultado: um método, um piloto (Breeze) e ferramentas para repetir. Nada do jogo foi alterado.

**Base de comparação:** os tornados que estão no jogo (`src/shared/Config/SpinModelConfig.luau`), não os lotes gerados em `assets/art-rework` e `assets/breeze-pilot`.

Pasta do estudo: `assets/tornado-study/`. Todo o material é original; nenhum vídeo ou asset de terceiros foi copiado para o projeto.

## 1. Conclusão

Adotar o **funil autossemelhante com lâminas que sobem**:

1. O corpo é feito de poucas malhas pequenas (lâminas afiladas, fechadas e opacas) repetidas em alturas diferentes.
2. Cada lâmina **nasce no pé, sobe pela espiral, derrama pela boca e some**. Nenhuma fica presa num lugar.
3. O movimento usa só `Size` e `CFrame`. Não precisa de shader, bone nem malha editada em tempo de execução.
4. Um **aro claro** e um **interior escuro** dão a leitura de longe. O movimento sozinho não basta.
5. O **topo recebe peças próprias** e a parede termina em **cristas**, nunca em corte reto. Julgar primeiro pela câmera do jogador, que olha de cima.
6. Cada forma precisa do **elemento dela**. No Breeze são folhas ao vento.

Limite do método: usa 78 peças no Roblox, contra 6 ou 7 dos tornados atuais. O custo medido está na seção 8. Usar primeiro em **um** tornado e só ampliar depois da aprovação visual do usuário.

## 2. Limites desta pesquisa

- **YouTube e Vimeo não foram assistidos.** O YouTube pediu verificação de robô e o Vimeo pediu login; nenhum dos dois foi contornado.
- Por isso faltam duas categorias pedidas em vídeo: **tutorial de vórtice no Blender** e **otimização no Roblox**. Elas foram cobertas por artigos, documentação oficial e testes próprios.
- Boa parte das referências estilizadas são clipes curtos (GIF) publicados pelos próprios autores num fórum de VFX.
- Candidatos do YouTube encontrados e **não assistidos**: `Ro7cra2v6Yw` (tornado de malha no Roblox), `zYW9-zrcCwI`, `QPHDfjiIJDE`, `LRs7cDw1fG8`.
- O desempenho foi medido num PC, no Studio. **Não foi medido em celular.**

## 3. Referências

### 3.1 Tornados e redemoinhos reais

| Referência | Trecho | O que se vê | Limitação | Aplicação |
|---|---|---|---|---|
| [Funil Kankakee–Medaryville](https://commons.wikimedia.org/wiki/File:Kankakee%E2%80%93Medaryville_tornado_funnel_4.webm) (domínio público) | 0:20–0:24 | Funil rasgado; poeira da base mais larga que o pé; fiapos em hélice | Câmera distante | Silhueta com buracos; saia de poeira mais larga que o pé |
| [Tornado time lapse](https://commons.wikimedia.org/wiki/File:Tornado_time_lapse.webm) (CC BY-SA 4.0) | 0:07–0:28 | Corda fina e curva; o pé fica longe do topo | Tempo acelerado | Espinha curva; pé e topo com posições separadas |
| [pixabay-22070](https://archive.org/details/pixabay-22070) | 0:00–0:20 | Funil curvo que abre muito no alto | Pouco detalhe no chão | Perfil que abre cada vez mais rápido |
| [Tromba perto de New Orleans](https://archive.org/details/WaterspoutNearNewOrleansThursday) | 1:02–1:05 | Coluna grossa, borda ondulada, respingo macio no pé | Compressão forte | Borda nunca reta; base macia |
| [Tromba em Tampa Bay](https://archive.org/details/TornadoWaterspoutOnTampaBay7813) | 0:11–0:54 | Tubo fino inclinado que some no meio | Longe da câmera | O corpo pode ter falhas sem perder a leitura |
| [DustDevil](https://archive.org/details/DustDevil) | 0:00–0:12 | Coluna translúcida, quase reta | Sem funil aberto | Serve para a forma de areia, não para o Breeze |
| [dust_devil (Marte)](https://archive.org/details/dust_devil) | 0:00–0:01,6 | Base brilhante; o pé vai na frente do corpo | Poucos quadros | Ao andar, o pé lidera e o topo atrasa |
| Redemoinho no Kīlauea, USGS (archive.org, `usgs-volcano-kilauea-vlc-record-2026-06-16-…`) | 2:45–3:00 | Nuvem na base; coluna inclina e alarga | Contraste baixo | Largura que respira |
| [Redemoinho de fogo, Colúmbia Britânica](https://archive.org/details/B.C.FirefighterCapturesVideoOfFireWhirl) | 0:00–0:02,5 | Miolo estreito e claro, brilho em volta | Vídeo curto | Firenado: miolo claro e casca escura |
| [Firenado no EMF 2018](https://archive.org/details/emf2018_P1044329.MOV) (CC BY 2.0 UK, Robert Lee-Cann) | 0:00–0:01 | A forma muda por completo a cada 0,2 s | Escala pequena | Fogo precisa trocar de forma, não só girar |
| [Simulação de supercélula, Leigh Orf](https://minds.wisc.edu/items/dbafab08-87af-470c-aa32-83277c373163/full) | 0:22, 0:36, 0:50 | Vários tubos em volta do principal; riscos que convergem no chão | Visualização científica | O ar entra pelo chão; vários vórtices para formas altas |

### 3.2 Tornados estilizados e em tempo real

| Referência | Trecho | Técnica | Ponto forte | Limitação | Aplicação |
|---|---|---|---|---|---|
| [Spyro, Sketch 22](https://realtimevfx.com/t/spyro-sketch-22/8642), tornado | 0,0–1,1 s | Tiras opacas em hélice (~50°), vãos escuros, coroa recortada, anel no chão | **Melhor referência**: volume sem transparência | Ruído nos vértices exige shader | Lâminas opacas e vãos escuros |
| Mesma página, interior e versão em pixel | ciclo inteiro | Riscos por dentro; contorno | A boca tem conteúdo | Estilos diferentes | Interior pintado em espiral |
| [Spyro, Sketch 12](https://realtimevfx.com/t/spyro-sketch-12/4802) | ciclo inteiro | Malhas simples e um único shader; dissolução pontilhada | Barato | Shader não existe no Roblox | Poucas malhas repetidas |
| [ThermalAmp, Sketch 12](https://realtimevfx.com/t/thermal-amp-sketch-12/4700) | 2,0–6,0 s | Corpo, anéis e base mostrados separados | Ensina a separar camadas | A emenda da textura rasga | Exercícios isolados; cuidado com a emenda |
| [Chipfunk, Sketch 12](https://realtimevfx.com/t/chipfunk-sketch-12/4731) | 0,0–1,5 s | Uma malha com ruído girando inteira | Forma simples | **Exemplo do erro**: parece um objeto rodando | Não girar a malha inteira |
| [Janna Q](https://realtimevfx.com/t/how-to-create-jannas-q/14444) | 0,0–1,4 s | Aro claro com cauda; topo atrasa; disco no chão | Lê bem pequeno | Efeito curto | Aro claro, atraso do topo |
| [Veer, Sketch 12](https://realtimevfx.com/t/veer-sketch-12/4776) | 1–5 s | Antecipação, explosão, coluna e fim | Ritmo | É habilidade, não personagem | Nascer e morrer com tempos próprios |
| [Alex Fedorov, Sketch 33](https://realtimevfx.com/t/alex-fedorov-sketch-33/12201) | 0–4,8 s | Tiras com cadeia de bones | Curva bonita | Custo de esqueleto | Bones só para curvar, não para girar |
| [TassanaJ, Sketch 66](https://realtimevfx.com/t/tassanaj-sketch-66/29975) | 0–8,3 s | Textura correndo e distorcida; máscara para raios | Raios convincentes | Depende de shader | StormTornado: raio como efeito separado |
| [L-J, Sketch 12](https://realtimevfx.com/t/l-j-sketch-12/4677) | 4 quadros | Tiras pintadas à mão que se repetem | Estilo claro | Poucos quadros | 4 ou 5 tons chapados, sem degradê fino |
| [Matthew Burgess, UE5](https://matthewburgess.squarespace.com/dev-blog/3/4/2022/ue5-tornado) | 4 clipes | Ruído diagonal (u+v, u−v); emenda com metade de deslocamento; base que abre | Passo a passo claro | Depende de shader | Inclinar o desenho, nunca faixa horizontal |

### 3.3 Artigos e documentação

- [Creating a Tornado in Unity](https://80.lv/articles/creating-a-tornado-in-unity/): malhas torcidas; camadas de fora mais lentas que as de dentro.
- [Stylized Tornado em Niagara](https://80.lv/articles/neat-stylized-tornado-vfx-set-up-in-unreal-engine-s-niagara).
- Roblox: [melhorar desempenho](https://create.roblox.com/docs/performance-optimization/improve), [limites de malha](https://create.roblox.com/docs/art/modeling/specifications), [partículas](https://create.roblox.com/docs/effects/particle-emitters).

**Descartados:** um trailer de filme (efeito de cinema, sem leitura de jogo), um logotipo em neon e um efeito em esfera da página do Spyro (não são funil).

## 4. Princípios visuais

| Fenômeno | O que o olho precisa ver | Como representar sem simulação |
|---|---|---|
| Funil | Pé fino, boca muito mais larga | Raio = R · altura^1,18 |
| Rotação | Peças passando na frente e sumindo atrás | Cada peça anda pela própria espiral |
| Subida | O desenho sobe, não só gira | A peça cresce em volta do pé: mantém o contato com o funil e fica mais alta |
| Convergência no chão | Riscos entrando em direção ao pé | Riscos que fecham e aceleram ao chegar |
| Velocidades diferentes | Embaixo rápido, em cima lento | A subida freia perto da boca; o raio maior gira menos |
| Turbulência | Contorno que nunca se repete igual | Raios e tempos diferentes por peça; nunca ruído forte por quadro |
| Assimetria | Corpo que não é um eixo reto | Espinha com onda que viaja para cima; pé fixo |
| Peso ao andar | O pé vai na frente, o topo chega depois | Mola por altura, mais mole em cima, que passa um pouco do ponto |
| Leitura de longe | Boca escura com borda clara | Lâminas claras em volta da boca e interior escuro |
| Densidade | Topo tão cheio quanto a base | A área cresce com o raio: o alto precisa de lâminas que só existem lá |
| Fim do funil | Vento que se desfaz | Cristas de alturas diferentes, tombadas no sentido do giro, cobertas por lâminas que passam da borda |
| Poeira | Mais larga que o pé e fica para trás | Lâminas de poeira que nascem no pé e ficam em parte onde nasceram |

**Regra da mão da espiral.** Se uma camada só gira, a hélice precisa estar inclinada contra o giro para parecer que sobe (efeito do poste de barbeiro). Se a peça anda pela própria trilha, a hélice segue a trilha. Trocar as duas faz o tornado parecer descer.

## 5. Técnicas testadas

### 5.1 Modelagem

Imagem: `renders/modelagem/comparacao.png`. Arquivos: `prototipos/M1.blend` a `M6.blend`.

| Teste | Triângulos | Resultado | Decisão |
|---|---|---|---|
| M1 casca única com ruído | 4.992 | Pedra torcida ou vaso | Rejeitado |
| M2 anéis empilhados | 8.800 | Anéis soltos; caro | Rejeitado |
| M3 tubos em hélice (Geometry Nodes) | não medido | Mola; bom só para esboçar | Só rascunho |
| M4 três cascas transparentes | 4.080 | Leve, mas a tela inteira é redesenhada três vezes | Rejeitado para celular |
| M5 tiras de largura constante | 2.296 | Broca ou parafuso | Rejeitado |
| **M6 lâminas afiladas sobrepostas** | 12.484 na primeira versão | Única que parece ar em movimento | **Adotado e reduzido** |

Topologia da lâmina: seção em lente, fechada, com 4 vértices por fora e 1 por dentro, e 13 a 28 segmentos no comprimento. A forma recortada vem da geometria, não de textura com transparência.

### 5.2 Rig e animação

Vídeo: `renders/videos/R_comparacao_rigs.mp4`.

| Rig | O que acontece | Veredito |
|---|---|---|
| A. Uma malha com 6 bones | Curva bem, mas o desenho inteiro gira como pião | Só para curvar uma peça de núcleo |
| B. Pivôs por camada e altura | As camadas deslizam, mas nada nasce nem morre. É a técnica atual do jogo | Aceitável e barato |
| **C. Procedural, peça por peça** | O ar entra, sobe e sai | **Adotado** |

### 5.3 Exercícios de movimento separados

Em `renders/videos/`:

| Vídeo | Mostra |
|---|---|
| `E1_rigido_game` | Giro rígido, o erro de partida |
| `E2_sobe_front` | Só a subida |
| `E3_espinha_front` | Só a onda da espinha |
| `E4_respira_front` | Subida, largura variável e balanço |
| `E5_poeira_game` | Subida e poeira |
| `E6_completo_player`, `_top` | Versão atual (v6), pela câmera do jogador e de cima, ciclo inteiro de 8 s |

Os exercícios E1 a E5 foram gravados com a forma da v5; o movimento é o mesmo. Os vídeos completos da v5, com o de andar, estão em `renders/v5/`. Na v6, andar aparece no vídeo do Roblox.

## 6. Processo completo

### 6.1 Modelagem
1. Definir altura, raio da boca e a curva do funil (expoente entre 1,1 e 1,3).
2. Fazer 5 lâminas afiladas para o corpo: fundo escura, larga, média, fio fino e interna.
3. Fazer mais duas que **só existem no alto**: a **coroa** (larga e clara, 11 cópias, nasce na metade da altura) e o **aro** (fina e comprida, 6 cópias). As duas sobem, abrem e somem, então a boca se renova sempre.
4. Fazer o **interior**: casca com as **normais para dentro**. Só a parede do outro lado aparece, então nunca surge um cone sólido na frente. O topo termina em 10 cristas de alturas diferentes, tombadas no sentido do giro. A cor vai do escuro no fundo ao claro na crista, para emendar com a coroa.
5. Fazer o núcleo curto, só até onde o interior começa. Se passar disso, a borda dele aparece dentro da boca como um corte reto.
6. Pintar com 4 ou 5 tons chapados: borda de cima clara, borda de baixo escura. Dentro, a textura corre em espiral.

### 6.2 Animação
1. Escalar cada lâmina em volta do pé por (s^P, s, s^P) e girar K · ln(s). Assim ela desliza pela própria trilha.
2. Frear a subida perto da boca.
3. Passou da boca: quase não sobe mais, abre o raio e some em cerca de 0,5 s.
4. Ordenar as lâminas de fora por ângulo e alternar 4 raios. A distância em ângulo entre elas nunca muda, então basta fazer uma vez.
5. Somar a onda da espinha e as molas por altura.
6. Fazer todas as durações dividirem o ciclo (8 s). O loop fecha sozinho.

### 6.3 VFX (sempre separados da malha e da jogabilidade)
1. Riscos que convergem para o pé.
2. Saia de poeira larga, que fica em parte onde nasceu.
3. Um único emissor de partículas, fraco, só para suavizar o chão.
4. Assinatura da forma: no Breeze, 15 folhas soltas (uma em cada quatro é fio de capim) e 3 presas nas pontas do aro. A folha tem nervura, dobra no meio e dois verdes. A maioria fica no alto, onde o jogador olha.
5. Raio, fogo ou neve entram como efeito próprio, ligado e desligado sem mexer no corpo.

### 6.4 Validação
1. Blender: folha com 5 vistas, começando pela câmera do jogador (`player`), depois os vídeos.
2. Roblox: place de teste isolado, com a luz do jogo e **o tornado atual ao lado**.
3. Revisor independente com referências e notas.
4. Usuário. Só depois disso fazer outra forma.

### 6.5 Comandos

Rodar em `assets/tornado-study`, no Git Bash, com o Blender 5.2:

```
bash src/folha.sh 1.0                                  # 5 vistas paradas
blender -b --factory-startup -P src/piloto.py -- anim E6_completo game 400
blender -b --factory-startup -P src/piloto.py -- anim andar wide 440
blender -b --factory-startup -P src/piloto.py -- bake  # grava o .blend animado
blender -b --factory-startup -P src/exportar.py        # .glb e dados do Roblox
cd roblox && rojo build -o TornadoPiloto.rbxl
```

No place de teste, atributos do `Workspace`: `Camera` (`jogo`, `frente`, `topo`, `perto`), `Modo` (`parado`, `andar`), `SemMedida` (pula a medição). O resultado da medição sai no atributo `Resultado`.

## 7. Erros comuns e correções

| Erro | Causa | Correção |
|---|---|---|
| Parece pião | Malha inteira girando | Peças que nascem, sobem e morrem |
| Cone sólido no meio | Núcleo alto com faces para fora | Interior com normais para dentro; núcleo só embaixo |
| Anéis empilhados | Faixas quase horizontais | Hélice mais inclinada (K menor) |
| Broca | Tiras de largura constante | Afilar as duas pontas |
| Pano ou pétala | Faixas largas, um tom só | Menos faixas largas, mais fios finos, borda clara |
| Massa sem forma de longe | Falta de boca | Aro claro e interior escuro |
| Topo pelado | Todas sobem na mesma velocidade | Frear perto da boca |
| Serrilhado entre peças | Lâminas vizinhas **em ângulo** dividem o raio e se atravessam | Ordenar por ângulo e alternar 4 raios (não alternar por índice) |
| Dobra na lâmina | A ondulação entrou também no ângulo | Calcular o ângulo antes de ondular |
| Boca tombada ao andar | A peça inclina 100% com a curva | Inclinar 60% |
| Pontas espetadas acima da boca, vistas de lado | Cristas altas demais ou lâminas internas que passam da borda | Crista de até 10% da altura; lâmina interna para na borda |
| Topo vazio | As mesmas peças do pé espalhadas numa área muito maior | Lâminas que só existem no alto |
| Funil acaba reto | Parede termina numa altura só | Cristas tombadas, cobertas pela coroa |
| Folhas em fila | Ângulo e tempo usam a mesma sequência | Usar duas sequências diferentes |
| Manchas escuras furando lâminas claras | Camadas no mesmo raio | Separar: interna 0,73, parede 0,85, fundo 0,89, de fora 0,94 ou mais |
| Parece madeira | Riscos finos demais | 4 ou 5 tons largos |
| Poeira solta longe | O atraso não zera no teleporte | Zerar mola e nascimentos quando o salto passa da altura |
| No Roblox, peças fora do funil | `EditableMesh` não recentraliza os vértices | Subtrair o centro antes de criar a malha |
| Erro de memória de `EditableMesh` | Malha dinâmica reserva o tamanho máximo | Criar cópia com `FixedSize` e destruir a dinâmica |

## 8. Qualidade e otimização

### 8.1 Critérios de aprovação

Reprovar se qualquer resposta for "não":

- Num quadro parado, a 1/10 da tela, dá para dizer que é um tornado e qual é?
- A boca tem borda clara e interior escuro, também na câmera de jogo?
- Em 1 s, alguma peça nasceu embaixo e outra sumiu em cima?
- Dá para ver o fundo ou o interior entre as lâminas?
- Ao correr, o topo atrasa de forma visível e passa do ponto ao parar?
- O quadro 0 e o último são iguais?
- De cima, aparece uma espiral, e não um disco?
- Ao lado do tornado atual, ganha em movimento **sem perder em leitura**?

### 8.2 Custo medido

Piloto atual (v6), no Studio, em PC, com outro Studio aberto ao mesmo tempo, tornado com 30 studs de altura. "Leve" é a versão com menos peças para os outros jogadores.

| Cena | Script por quadro | Draw calls | Triângulos na cena |
|---|---|---|---|
| Vazia | 0 ms | 5 | 391 |
| 1 completo | 0,79 ms | 29 | 10.037 |
| 1 completo, sem mudar `Size` | 0,51 ms | 29 | 10.044 |
| 8 completos | 4,74 ms | 97 | 77.559 |
| 1 completo + 7 leves | 2,92 ms | 70 | 48.450 |
| 1 completo + 15 leves | 6,63 ms | 116 | 92.366 |
| **Versão aprovada (modelo + VFX): 1 completo** | 0,84 ms | 73 | 12.093 |
| **Versão aprovada: 1 completo + 15 leves** | 6,57 ms | 298 | 112.348 |

- A versão do Roblox não tem os riscos que convergem para o pé nem os tufos de poeira do Blender; o emissor de partículas cobre essa parte.
- O gargalo é o **script**, não a GPU, que ficou perto de 0,5 ms em todas as cenas.
- Peças com a mesma malha e textura são desenhadas juntas: 8 tornados não custam 8 vezes mais draw calls.
- Desses números, 5 draw calls são do cenário. Um tornado sozinho custa cerca de 24.
- Os números variam de uma rodada para outra. Servem de ordem de grandeza, não de meta exata.
- Os tornados atuais têm 6 ou 7 peças e de 2.858 a 3.486 triângulos. O piloto usa cerca do triplo de triângulos.
- A v6 custa cerca de 45% mais script que a v5 (0,54 ms), por causa da coroa e das folhas. Ela **passa das metas** da seção 8.3: cerca de 9.600 triângulos no completo e 5.500 no leve. Cortar só depois da aprovação visual.

### 8.3 Limites para produção

| Item | Meta |
|---|---|
| Triângulos, tornado do próprio jogador | até 7.500 |
| Triângulos, tornado dos outros | até 4.500 |
| Malhas diferentes por forma | até 10 |
| Texturas | até 256 × 128 cada |
| Transparência | só ao nascer e ao sumir |
| Partículas | 1 emissor, até 15 por segundo |
| Sombra | desligada em todas as peças |
| Muitos tornados na tela | versão leve; longe, atualizar 1 a cada 2 quadros, como o jogo já faz |

As metas são propostas a partir desta medição. Falta confirmar num celular fraco antes de usar no jogo.

## 9. Revisão independente

Quatro rodadas com um agente revisor que não participou da criação. Notas de 0 a 10, **piloto / Breeze do jogo** (o Breeze foi mostrado sem as fitas e os jatos de partícula que tem no jogo):

| Critério | v2 | v3 | v4 |
|---|---|---|---|
| Silhueta | 6 / 7 | 7 / 7 | 7 / 7 |
| Volume | 6 / 6 | 7 / 6 | 7 / 6 |
| Identidade | 5 / 8 | 7 / 8 | 7 / 8 |
| Fluidez | 7 / 5 | 6 / 5 | 7 / 5 |
| Camadas | 7 / 5 | 7 / 5 | 7 / 5 |
| Inclinação ao andar | 7 / 4 | 7 / 4 | 7 / 4 |
| Poeira | 5 / 6 | 7 / 6 | 6 / 6 |
| Boca vista de cima | 7 / 6 | 8 / 6 | 8 / 6 |
| Leitura pequena | 5 / 8 | 7 / 8 | 7 / 8 |
| **Como método** | reprovado | aprovado com ressalva | **aprovado** |
| **No lugar do Breeze** | reprovado | reprovado | **reprovado por pouco** |

A v1 foi reprovada: cone sólido, faixas parecendo anéis, inclinação tímida.

**v5.** Corrige três defeitos da v4: serrilhado no meio do corpo, folha solta e aro descolado. Também tira as lâminas escuras do raio da parede interna, onde as duas superfícies piscavam. **A v5 não passou pelo revisor**; foi conferida só pelo autor, quadro a quadro.

**Retorno do usuário sobre a v5.** Aprovou o VFX e a animação. Reprovou quatro pontos que o revisor não barrou: topo mais vazio que a base, funil que termina reto, vista de cima fraca e falta das plantas do Breeze.

**v6 (versão atual).** Corrige os quatro: coroa e aro que só existem no alto, parede com cristas, boca com degradê e espiral, 18 folhas novas. **A v6 não passou pelo revisor**; foi conferida só pelo autor, em quadros do Roblox.

**Defeitos que ficam na v6:**
1. A poeira tem só arcos, sem volume.
2. De perto, algumas cristas ainda têm faces retas.
3. O custo subiu (seção 8.2).
4. Ao teleportar, as partículas já emitidas ficam para trás por um instante.

Nota de revisor não vale como gosto do usuário. O lote anterior tinha nota 9 e foi recusado.

Comparação em vídeo, com o Breeze do jogo à esquerda e o piloto à direita: `assets/tornado-study/renders/roblox/jogo_vs_piloto.mp4`. As versões anteriores estão em `renders/v1` a `renders/v5`.

### 9.1 Versão aprovada pelo usuário (23/12/2026)

O usuário aprovou o Breeze com modelo + VFX, comparado com o do jogo em `renders/roblox/breeze_antigo_vs_modelo_vfx.mp4`. O que cada rodada ensinou:

- **Instabilidade:** girar reto parece pião de brinquedo. O corpo precisa serpentear (o topo atrasado em relação ao pé), mas a boca fica apontada para cima quase sempre. Medido parado: 2° de inclinação média; com 14° o usuário reprovou. É o estilo `Reta` em `Piloto.luau`.
- **Cor:** nada de degradê claro em cima e escuro embaixo. Uma cor chapada por lâmina (branco, azul claro, azul escuro), alternada, para as três aparecerem em toda a altura (`src/cores.py`).
- **VFX soma, não substitui:** trocar as lâminas por efeito fez o funil perder a forma e foi recusado. O aprovado mantém o modelo inteiro e põe por fora 2 cascas de pincelada, 25 rastros e ondas de poeira no pé (`src/vento.py`).
- **Pinceladas demais tapam o modelo:** com 4 cascas as lâminas grandes sumiam de lado; ficaram 2.
- **Rastro nunca recomeça do pé:** desligar e religar deixa a ponta quadrada. A ponta sobe e desce sem parar.
- **Não funcionou:** fumaça pequena e rápida em partícula (vira borrão alongado) e partícula esticada em risco reto (parece agulha).
- **Limite do Roblox:** imagem criada em código (`EditableImage`) não desenha em `ParticleEmitter`, `Beam` nem `Trail`, só em `MeshPart`; e o recorte transparente só vale com `Transparency` acima de zero (0,02).
- **Comparação justa:** o Breeze do jogo no place de teste usa o `TornadoVfx` real, com fitas e jatos. Vídeos anteriores a este o mostram sem eles.

### 9.2 Dust Devil aprovado (23/12/2026)

Sete versões até o OK. O corpo deixou de ser peça e virou vento pintado: tiras transparentes em camadas concêntricas, todas na mesma hélice, dobradas por ossos (`assets/tornados/dust-devil/src/corpo.py`). O passo a passo técnico está na skill, em `assets/tornado-study/skill/criar-tornado/references/tecnica.md`, seção 7. O que cada rodada ensinou:

- **Vento saindo e profundidade (v2):** névoa e fitas escapam da boca e do pé; interior escuro recuado e faixas claras saltadas.
- **Não ser recolor (v3):** cada forma precisa de silhueta, balanço, objetos e paleta próprios, partindo da que está no jogo.
- **Organização (v4):** faixas contínuas do pé à boca, na mesma hélice; nenhum anel solto, nenhum efeito cruzando o corpo.
- **Organização não é solidez (v5):** malha opaca listrada foi recusada; o corpo passou a ser pincelada transparente, com faixas claras.
- **Porte (v6):** fino só no pé e na cintura; a boca e a altura continuam grandes.
- **Mistura (v7):** nenhum miolo opaco; a densidade cai aos poucos do centro para fora, e parte da poeira nasce dentro das faixas.
- **Ordem de desenho no Roblox:** dentro de uma malha transparente os triângulos são reordenados; entre malhas vale a geometria já deformada pelos ossos. Fundo escuro e vento claro precisam ser duas malhas, com o fundo recuado de verdade 0,3 altura para longe da câmera.
- **Custo no PC:** 0,61 ms (1) e 3,84 ms (1 + 15 leves), contra 0,95 e 7,19 do Breeze v2. Mais triângulos e mais transparência. Celular não medido.

### 9.3 Tornado aprovado (23/12/2026)

Forma do nível 8, aprovada na primeira versão mostrada. Cópia congelada em `assets/tornado-aprovado/`. Usa o corpo de vento pintado do Dust Devil, com porte pesado. O que ela ensinou:

- **Tudo que é escuro vai na malha do fundo**, inclusive a faixa escura e os avessos; a malha da frente fica só com o claro. Senão aparecem blocos cortados.
- **O fundo recuado parece menor**: aumentar o raio dele em 13% evita a cara de miolo sólido.
- **Cinza vira azul de gelo na luz do céu**: usar cinza neutro, puxado para o quente e mais escuro.
- **Raios sem ossos**: com ossos, 16 tornados caíam para 6 fps; como peças rígidas, 82 fps.
- **Nuvem acima e por fora da boca**, com pontos lentos e bem espalhados.
- **Medir com 16 tornados e isolar a causa** tirando uma parte de cada vez.
- **Custo no PC:** 0,60 ms (1) e 4,16 ms (1 + 15 leves). Celular e cidade não medidos.
- **Pontos fracos conhecidos:** faixas claras puxam para o branco azulado contra o céu; de alguns ângulos dá para ver as bolinhas da nuvem.

## 10. Para entrar no jogo

O visual está aprovado, mas o usuário pediu para **não aplicar no jogo ainda**. Quando ele pedir:

1. Reduzir chamadas de desenho nos tornados dos outros jogadores (298 com 16 tornados).
2. Publicar as malhas (`export/*.glb`) e texturas na conta. O place de teste cria tudo em memória e não serve para produção.
3. Medir num celular real, dentro da cidade, com vários jogadores.
4. Ligar ao `TornadoVfx`, mantendo a versão atual como opção de volta.
5. Só então adaptar a próxima forma.
