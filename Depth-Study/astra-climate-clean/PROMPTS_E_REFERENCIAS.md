# Máquina Climática · briefing para reconstrução no Blender

## Instrução para o Astra 6.3
Reconstrua do zero como **asset visual fictício de Disaster Evolution**, sem depender da geometria que já foi rejeitada. As 36 imagens são originais do usuário, copiadas sem edição. Os prompts abaixo são transcrições na ordem do chat. A parte histórica anterior ao reinício vale como intenção visual; em conflito, mande a especificação modular mais recente.

Antes de modelar, escolha a referência por vista e compare escala, proporções e silhueta por peça. Use profundidade inferida apenas como apoio quando as vistas não determinarem o volume. Separe laje, chassi, placas, cunhas e anel. Mostre primeiro a reconstrução da Fase 1, com frente/topo/3–4, comparação de silhueta e .blend editável. Depois de aprovada, continue pelas fases 2 a 5. Não afirme 1:1 sem validar; informe o que a referência não resolve. Não exporte nem altere, importe ou publique no Roblox Studio.

## Guia de leitura
- Pacote 1: guia geral, referências iniciais, Fases 1 e 2.
- Pacote 2: Fases 3, 4 e 5.
- Extraia os dois ZIPs na mesma pasta; os diretórios de referências se complementam.

## Conceito original e revisões pré-reinício

### Mensagem 1 · 04:55 UTC

Quero que você dispare múltiplos agentes, se possível alguns mais potentes para tentar recriar esse modelo um pra um usando os métodos de profundidade de simetr que eu te ensinei

### **Descrição Detalhada das Partes (Guia de Montagem):**

- **`01` — Vórtice do Tornado (Cúpula Atmosférica):** Estrutura cônica facetada e translúcida em tom cinza-azulado, modelada em camadas espirais sobrepostas que representam a coluna principal do tornado em rotação.
- **`02` — Anéis de Vento & Partículas:** Anéis translúcidos de vento helicoidal que orbitam o vórtice em movimento, acompanhados por fragmentos de partículas brilhantes em tons de magenta e roxo (energia ionizada).
- **`03` — Bocal Emissor / Chaminé de Dispersão:** Anel metálico em tom azul-escuro com chanfros, localizado no topo central do maquinário, funcionando como a saída estrutural e focalizador do tornado.
- **`04` — Canhões Projetores de Energia (4 Unidades):** Conjuntos propulsores angulares posicionados em cruz no topo. Cada um é composto por:
  - Anel frontal octogonal laranja.
  - Lente/emissor de plasma brilhante em ciano.
  - Corpo cilíndrico azul-escuro com aletas de resfriamento.
  - Célula de energia interna ciano e suportes articulados de fixação.
- **`05` — Colar Tecnológico Superior (Anel de Contenção):** Carcaça mecânica hexagonal/octogonal reforçada com acabamento em cinza, painéis laranjas e dutos de ventilação azuis, que abraça o topo do núcleo.
- **`06` — Cubo / Bucha Estrutural Interna:** Cilindro mecânico estriado que ancora internamente o colar superior ao restante do chassi.
- **`07` — Cúpula Superior do Núcleo (Hemisfério Translúcido):** Metade superior da esfera de contenção facetada em cristal ciano transparente, que protege a reação de energia.
- **`08` — Cristal de Energia Central (Núcleo / Célula de Plasma):** O "coração" da máquina: um poliedro brilhante de alta energia em ciano luminoso, que flutua suspenso no centro magnético.
- **`09` — Cúpula Inferior do Núcleo (Hemisfério Translúcido):** Metade inferior da esfera facetada em ciano, que serve de base receptora para o plasma.
- **`10` — Anel de Ancoragem e Suportes do Núcleo:** Base anelar metálica com garras e travas que fixam o invólucro do núcleo à plataforma central.
- **`11` — Tubulações / Dutos de Condução (4 Conjuntos):** Dutos hidráulicos e de pressão desmontados em:
  - Joelhos de 90° em cinza-azulado.
  - Seções tubulares retas.
  - Abraçadeiras/anéis de conexão laranja.
  - Flanges de fixação que ligam a base diretamente ao núcleo.
- **`12` — Plataforma de Base Modular (Chassi & Blindagem):** Composta por múltiplos elementos segmentados:
  - **8 Placas de Blindagem Inclinadas:** Painéis de contenção com faixas diagonais de alerta (azul/ciano/amarelo) e centro laranja.
  - **8 Blocos de Canto / Cunhas:** Unidades angulares de travamento.
  - **Grade / Chassi Octogonal Interno:** Armação estrutural de sustentação.
  - **Anel Intermediário:** Plataforma de montagem das tubulações.
  - **Suportes de Chão e Sapatas de Fixação.**
  - **Base Plana Octogonal (Fundação):** Laje inferior que ancora toda a estrutura ao solo.

- [image(20261218-045533).png](referencias/image%2820261218-045533%29.png)
- [image(20261218-045534).png](referencias/image%2820261218-045534%29.png)
- [image(20261218-045535).png](referencias/image%2820261218-045535%29.png)

### Mensagem 2 · 05:04 UTC

consegue fzr alguns loops pra tentar deixar mais parecido??

### Mensagem 3 · 05:08 UTC

f oque em deixar  o core mais parecido

### Mensagem 4 · 05:09 UTC

Analisando a sobreposição com a referência, a silhueta da base está ótima, mas ainda precisamos corrigir 5 pontos específicos para bater o 1:1:

1. Canhões emissores superiores (4 unidades): Eles estão muito finos e afastados/compridos demais na versão refinada. Engrosse o corpo cilíndrico azul-escuro e encurte levemente o comprimento para ficarem mais "parrudos" (chunky), exatamente na proporção da referência. Aumente a espessura e o tamanho do anel octogonal laranja na ponta de cada canhão.
2. Ângulo e posição dos canhões: Ajuste a inclinação deles para ficar mais fechada e compacta junto ao colar superior, sem aquele espaço vazio exagerado entre a base do canhão e o anel central.
3. Tornado e anéis de vento: O cone do tornado está estreito demais na parte de cima e levemente torto em relação ao bocal. Alargue o topo do vórtice para dar mais volume e centralize a ponta inferior dentro da chaminé azul-escura. Os anéis de vento saindo dos canhões também precisam ficar mais grossos e mais bem definidos (menos finos/apagados), mantendo a mesma distância e alinhamento em frente às lentes ciano.
4. Núcleo de energia (Core): O cristal interno e a esfera translúcida ciano precisam ter um brilho mais uniforme e preencher melhor o espaço entre as 4 tubulações. Na versão refinada ele parece um pouco "murcho" ou com facetas muito escuras nas laterais.
5. Tubulações curvas (4 unidades): Engrosse levemente a secção dos tubos cinza-azulados e os colares laranjas de conexão na base e no núcleo, garantindo que eles encaixem de forma justa e sem folgas ou desalinhamentos com as placas da base.

Mantenha a base exatamente como está, mas faça essas correções de proporção e espessura na parte superior (canhões, tornado, anéis de vento) e nos tubos para aumentar a fidelidade da sobreposição acima de 90%. Mostre a comparação lado a lado com a referência novamente após o ajuste.

### Mensagem 5 · 05:15 UTC

Excelente evolução na base e no núcleo (já estão quase 100% cinza na silhueta)! Agora, olhando exatamente para as áreas em VERMELHO (só referência) e AZUL (só modelo) na imagem de silhueta, faça apenas estes 4 ajustes finos para passar de 90%:

1. Tubulações curvas (4 unidades): Na vista "Frente do duto", o azul aparece por cima e por fora da curva. Baixe levemente a altura dos joelhos e aproxime-os um pouco mais do núcleo/base para casar exatamente com o contorno da referência.
2. Canhões emissores superiores (4 unidades): Ainda sobra vermelho nas pontas e laterais. Aumente sutilmente a escala/espessura da ponta (anel octogonal laranja) e o comprimento em poucos milímetros para cobrir toda a silhueta vermelha sem deixar sobrar azul.
3. Anéis de vento: Na silhueta eles aparecem quase só em vermelho. Engrosse a malha (torus/anéis) e aumente a opacidade/escala deles, reposicionando-os um pouco mais perto das lentes ciano dos canhões para alinhar com os anéis da referência.
4. Tornado (vórtice): Há vermelho no topo (mais largo) e azul inclinado na lateral. Alargue a boca superior do cone do tornado e endireite o eixo central para ficar exatamente alinhado com a chaminé e com a altura da referência.

Não mexa na base nem no núcleo. Mantenha o resto travado e gere novamente essa mesma folha de comparação com silhueta.

### Mensagem 6 · 05:24 UTC

Excelente! A sobreposição já bateu 85% na vista do emissor e a base/núcleo estão perfeitos. Olhando para as últimas manchas vermelhas e azuis na silhueta, faça apenas estes 3 ajustes mínimos para finalizar o 1:1:

1. Anéis de vento: Na silhueta, eles aparecem deslocados (um anel vermelho e outro azul quase paralelos). Aproxime levemente os anéis das lentes ciano dos canhões, reduza um pouco o espaçamento entre eles e ajuste o ângulo para ficarem exatamente alinhados com os anéis da referência.
2. Alinhamento do Tornado (vórtice): Há vermelho na borda superior/esquerda e azul na lateral direita. Não mude a forma do cone, apenas gire/incline sutilmente o eixo dele para centralizar com a silhueta vermelha e alargue só um pouco a boca superior.
3. Tubulações (joelhos) e pontas dos canhões: Dê um aumento mínimo (~2% a 4%) na altura dos joelhos externos dos tubos para cobrir a linha fina vermelha de cima, e avance/engrosse só um pouco os anéis octogonais laranjas nas pontas dos canhões.

Mantenha todo o resto exatamente como está (não mexa na base nem no núcleo) e gere a folha de comparação novamente.

### Mensagem 7 · 05:32 UTC

Ajuste crítico na região superior (Canhões Emissores e Colar Central) para bater o 1:1 com a referência:

1. Espessura e Proporção dos Canhões (Mais Robustos/Chunky):
   - Os 4 canhões estão muito finos, compridos e afastados na versão atual. Eles precisam ser muito mais parrudas, curtos e compactos (heavy low-poly).
   - Engrosse significativamente o corpo azul-escuro de cada canhão (aumente a largura e altura da seção transversal).
   - Encurte o comprimento de cada canhão em cerca de 20% a 25% — eles devem parecer blocos curtos e pesados, não tubos ou antenas.
   - Aumente consideravelmente a espessura e o volume do anel frontal octogonal laranja. Ele deve ser largo, robusto e proeminente, quase rente ao colar.

2. Ângulo, Encaixe e Altura (Mais Compacto e Baixo):
   - Os canhões estão saindo de braços muito finos/altos. Elimine esse pescoço fino. O corpo azul-escuro de cada canhão deve nascer direto e robusto de dentro do colar octogonal central, sem folga visível.
   - Abaixe levemente a altura de todo o conjunto superior para que ele fique assentado de forma compacta em cima do núcleo de energia, sem parecer "pescoçudo".
   - Ajuste a inclinação dos 4 canhões para um ângulo diagonal mais robusto (~45°), fazendo com que eles abracem a chaminé central de forma densa e unificada, exatamente como na referência.

3. Colar Central e Bocal (Chaminé):
   - Aumente a robustez do anel hexagonal/octogonal cinza e das faixas laranjas que sustentam os canhões (aumente a largura e espessura das faces chanfradas).
   - O bocal azul-escuro da chaminé no topo deve ser um bloco pesado e chanfrado, mais rente aos canhões, onde o vórtice do tornado nasce diretamente de dentro dele.

4. Anéis de Vento e Detalhes:
   - Os anéis de vento precisam ser discos low-poly mais volumosos e geométricos, flutuando logo à frente das lentes ciano dos canhões (não afastados ou espalhados demais).

O objetivo é eliminar o aspecto fino e "esticado" dos canhões, deixando o topo com o mesmo peso visual, volume massivo e silhueta compacta da referência.

## Fluxo modular definitivo e refinamentos finais

### Mensagem 8 · 05:35 UTC

Olha, ignora esse livro por enquanto, vamos fazer do zero, calma aí.

### Mensagem 9 · 05:35 UTC

### **FASE 1: CONSTRUÇÃO DA BASE (Passo a Passo)**

#### **Passo 01 — Fundação Base**

- **Prompt para enviar:**

> "Crie a fundação de solo (Passo 01) para a máquina climática low-poly de e0146d64-3c44-56b6-aac1-1934744f98ff.jpg. Uma laje octogonal plana, baixa e sólida em cinza-claro neutro com bordas chanfradas e facetas geométricas visíveis. Sem nenhuma peça em cima ainda, servindo de placa de base no chão."

#### **Passo 02 — Chassi Interno Estrutural**

- **Prompt para enviar:**

> "Sobre a laje octogonal do Passo 01, adicione a armação do chassi interno (Passo 02): um anel octogonal vazado em perfil de vigas metálicas low-poly cinza, com encaixes/suportes verticais nos cantos e travas de fundação no piso. O centro deve permanecer aberto."

#### **Passo 03 — Placas de Blindagem Externa**

- **Prompt para enviar:**

> "Instale as 8 placas de blindagem inclinadas ao redor do chassi (Passo 03). Cada placa deve ser um bloco trapezoidal inclinado low-poly com: faces em cinza, painel rebaixado laranja no centro, e faixas de aviso diagonais alternadas em ciano e azul-escuro na face inferior. Deixe os vãos de canto vazios por enquanto."

#### **Passo 04 — Cunhas de Canto e Travamento**

- **Prompt para enviar:**

> "Feche os 8 vãos de canto da base instalando as cunhas/blocos de junção (Passo 04): blocos menores chanfrados em cinza com topo e recesso em laranja que travam as placas de blindagem entre si, completando o anel octogonal externo contínuo."

#### **Passo 05 — Anel Intermediário de Conexão**

- **Prompt para enviar:**

> "Instale o anel intermediário concêntrico (Passo 05): um colar metálico octogonal/circular cinza de diâmetro menor, assentado no topo do chassi interno, com encaixes de recepção e furos para os futuros dutos e base do núcleo."

Os métodos de profundidade e silhueta apresentam fazer um por um disso daqui.

- [image(20261218-053525).png](referencias/image%2820261218-053525%29.png)

### Mensagem 10 · 05:47 UTC

### **FASE 01 — MONTAGEM PASSO A PASSO DA BASE** (Imagem 1)

Construção modular da fundação ao anel superior da base:

- **Passo 1 — Laje de Fundação:** A laje octogonal de concreto/metal cinza-claro é assentada diretamente no solo, servindo como placa de base para toda a estrutura.
- **Passo 2 — Chassi Interno:** A armação estrutural octogonal de vigas de aço vazadas é fixada no centro da laje, fornecendo o suporte mecânico interno.
- **Passo 3 — Placas de Blindagem:** Instalação das 8 placas trapezoidais inclinadas com painel central laranja e faixas de perigo em ciano e azul-escuro ao redor do chassi.
- **Passo 4 — Cunhas de Canto:** Montagem dos 8 blocos de travamento angulares de canto (com topo laranja), vedando e unindo as placas de blindagem externas.
- **Passo 5 — Anel Intermediário:** O colar interno de montagem é encaixado e aparafusado no topo do chassi interno, deixando o centro aberto.
- **Passo 6 — Base Concluída:** A base completa e travada, pronta para receber os componentes superiores.

- [image(20261218-054722).png](referencias/image%2820261218-054722%29.png)

### Mensagem 11 · 05:59 UTC

Passo 1 (Fase 1 - Fundação): Modele exclusivamente a laje octogonal base. Use um prisma de 8 lados largo e de baixa espessura, perfeitamente plano no topo e na base. Aplique um chanfro de 45° nas bordas superiores externas para manter a leitura low-poly facetada. Cor cinza-claro fosco. Não adicione nenhuma estrutura em cima ainda.

- [image(20261218-055940).png](referencias/image%2820261218-055940%29.png)
- [image(20261218-055941).png](referencias/image%2820261218-055941%29.png)
- [image(20261218-055942).png](referencias/image%2820261218-055942%29.png)
- [image(20261218-055943).png](referencias/image%2820261218-055943%29.png)
- [image(20261218-055944).png](referencias/image%2820261218-055944%29.png)
- [image(20261218-055946).png](referencias/image%2820261218-055946%29.png)
- [image(20261218-055947).png](referencias/image%2820261218-055947%29.png)
- [image(20261218-055948).png](referencias/image%2820261218-055948%29.png)

### Mensagem 12 · 06:01 UTC

Passo 2 (Fase 1 - Chassi Interno): Centralizado sobre a laje octogonal, construa um anel estrutural octogonal vazado (gaiola de vigas). Modele 8 pilares verticais chanfrados com pequenas sapatas triangulares de fixação no piso, conectados por travessas horizontais grossas na parte superior e inferior. Mantenha o centro totalmente aberto e as proporções robustas (chunky low-poly).

### Mensagem 13 · 06:01 UTC

Passo 3 (Fase 1 - Placas de Blindagem): Modele 1 placa trapezoidal inclinada e replique em array circular (8 unidades) alinhadas às 8 faces retas do chassi. Cada placa deve ter corpo espesso cinza-claro chanfrado, um painel central rebaixado na cor laranja sólida e faixas diagonais de alerta alternadas em ciano e azul-escuro na base. Deixe os 8 cantos/vértices vazios por enquanto.

### Mensagem 14 · 06:01 UTC

Passo 4 (Fase 1 - Cunhas de Canto): Preencha os 8 espaços vazios nos vértices entre as placas de blindagem com 8 cunhas de travamento chanfradas. Cada cunha deve ter corpo cinza-claro robusto que acompanhe a altura e inclinação da base, com um painel/recesso frontal e superior em laranja sólido. O resultado deve ser um anel octogonal externo totalmente fechado e sem folgas.

### Mensagem 15 · 06:01 UTC

Passo 5 (Fase 1 - Anel Intermediário): No topo do chassi interno, encaixe um anel concêntrico espesso e chanfrado em cinza-claro com uma faixa horizontal laranja e 4 travas laterais em azul-escuro. Adicione 4 sapatas/encaixes circulares nos eixos em cruz (N, S, L, O) preparados para receber os futuros tubos. Mantenha o vão central aberto.

### Mensagem 16 · 06:10 UTC

Passo 1 (Fase 2 - Flanges de Ancoragem): Sem alterar a base concluída da Fase 1, modele e posicione 4 flanges de ancoragem octogonais baixos e robustos nos 4 encaixes em cruz (N, S, L, O) do anel intermediário. Cada flange deve ter cor laranja fosco, bordas chanfradas em low-poly, abertura central para receber o tubo e 4 pequenos furos/rebaixos de fixação no topo. Mantenha o vão central da base totalmente livre.
Passo 2 (Fase 2 - Seções Verticais): Encaixe 4 seções tubulares verticais retas no centro de cada flange laranja. Use geometria low-poly facetada (8 ou 10 lados) em tom cinza-azulado fosco, com leves anéis chanfrados na base e no topo de cada segmento. Mantenha os tubos robustos, curtos e perfeitamente verticais, sem adicionar curvas ou outras peças ainda.
Passo 3 (Fase 2 - Joelhos de 90°): No topo de cada seção vertical, acople um joelho chanfrado de 90° voltado radialmente para o centro da máquina. Modele a curva com 2 a 3 segmentos facetados limpos (chunky low-poly) na mesma espessura do tubo vertical e na cor cinza-azulado fosco. Não deixe os joelhos altos ou abertos demais; mantenha a silhueta compacta e travada.
Passo 4 (Fase 2 - Seções Horizontais): Conecte 4 seções tubulares retas curtas nas saídas internas dos joelhos de 90°, estendendo-as horizontalmente em direção ao centro. Mantenha a mesma espessura facetada (8 ou 10 lados) e cor cinza-azulado fosco. Pare os tubos exatamente na borda do vão central, deixando espaço livre e simétrico para o futuro núcleo de energia.
Passo 5 (Fase 2 - Abraçadeiras de Acoplamento): Deslize 4 anéis octogonais grossos (abraçadeiras de acoplamento) nas pontas internas de cada seção horizontal. Cor laranja sólida fosca, com chanfros limpos e pequenos rebaixos laterais de fixação. As faces internas dos 4 anéis devem formar um quadrado imaginário perfeitamente alinhado ao redor do vão central.

- [image(20261218-061036).png](referencias/image%2820261218-061036%29.png)
- [image(20261218-061038).png](referencias/image%2820261218-061038%29.png)
- [image(20261218-061039).png](referencias/image%2820261218-061039%29.png)
- [image(20261218-061040).png](referencias/image%2820261218-061040%29.png)
- [image(20261218-061041).png](referencias/image%2820261218-061041%29.png)
- [image(20261218-061042).png](referencias/image%2820261218-061042%29.png)

### Mensagem 17 · 06:15 UTC

A montagem modular e o alinhamento em cruz da Fase 02 ficaram excelentes, e a base deve permanecer 100% travada. Porém, antes de avançar para o Core (Fase 03), precisamos corrigir a espessura e a proporção dos 4 dutos para bater o 1:1 com a referência:

1. Engrossar os tubos (Mais "chunky"/robustos): Os 4 dutos (seções verticais, joelhos de 90° e seções horizontais) estão finos demais, parecendo canos estreitos. Aumente significativamente o diâmetro da seção transversal de todos os tubos (cerca de 35% a 50% mais grossos) e acompanhe esse aumento nas flanges laranjas de base e nas abraçadeiras laranjas da ponta.
2. Curva mais compacta e robusta: Com os tubos mais grossos, garanta que os 3 segmentos do joelho de 90° continuem limpos e bem chanfrados, sem esticar para cima (mantenha a altura compacta).
3. Avanço das seções horizontais: Na vista superior, as pontas laranjas estão muito recuadas na borda do anel. Estenda levemente as seções horizontais em direção ao centro para que as 4 abraçadeiras laranjas fiquem posicionadas onde vão abraçar a futura esfera do núcleo de energia.

Mantenha a base intacta e gere novamente essa folha de validação da Fase 02 com os tubos engrossados.

### Mensagem 18 · 06:18 UTC

Passo 1 (Fase 3 - Anel de Assento): Sem alterar a base (Fase 1) nem os 4 tubos engrossados (Fase 2), adicione no centro do anel intermediário um anel de assento octogonal baixo e robusto em cinza médio metálico fosco. Aplique chanfros limpos nas arestas e crie 4 pequenos rebaixos de montagem alinhados em cruz (N, S, L, O) para as futuras garras. Mantenha o centro oco e sem cristal ainda.
Passo 2 (Fase 3 - Garras de Retenção): Sobre os 4 encaixes em cruz do anel de assento, posicione 4 garras/presilhas de retenção em formato de "L" robusto (chunky low-poly). Corpo em cinza-escuro fosco com chanfros limpos e uma pequena placa de detalhe azul-escuro na face externa. As garras devem subir apenas o suficiente para apoiar a metade inferior da futura esfera do núcleo.
Passo 3 (Fase 3 - Cúpula Inferior): Assente a metade inferior (tigela) da esfera de contenção dentro das 4 garras de retenção. Modele como um hemisfério geodésico/triangulado low-poly com facetas bem nítidas (flat shading). Material em cristal ciano translúcido. A borda superior da tigela deve alinhar perfeitamente com o centro das 4 abraçadeiras laranjas dos tubos.
Passo 4 (Fase 3 - Cristal Central de Plasma): No centro exato da cúpula inferior, posicione o cristal de energia flutuante: um poliedro geométrico alongado (formato de diamante/octaedro facetado low-poly) com pontas simétricas em cima e embaixo. Use material ciano muito brilhante/emissivo para que ele se destaque claramente através da cúpula translúcida.
Passo 5 (Fase 3 - Cúpula Superior): Feche o núcleo instalando a metade superior da esfera geodésica facetada em cristal ciano translúcido (flat shading). Ela deve casar perfeitamente com a borda da cúpula inferior na altura das 4 abraçadeiras laranjas dos tubos, formando uma esfera completa e simétrica que envolve o cristal brilhante interno sem esconder o brilho dele.

- [image(20261218-061838).png](referencias/image%2820261218-061838%29.png)
- [image(20261218-061840).png](referencias/image%2820261218-061840%29.png)
- [image(20261218-061841).png](referencias/image%2820261218-061841%29.png)
- [image(20261218-061842).png](referencias/image%2820261218-061842%29.png)
- [image(20261218-061843).png](referencias/image%2820261218-061843%29.png)
- [image(20261218-061845).png](referencias/image%2820261218-061845%29.png)

### Mensagem 19 · 15:52 UTC

Passo 1 (Fase 4 - Hub Interno): Sem alterar a base (Fase 1), os 4 tubos (Fase 2) nem o núcleo de energia (Fase 3), adicione no polo superior da esfera de cristal um hub octogonal baixo e robusto em cinza médio metálico fosco, com chanfros limpos e aro interno rebaixado em azul-escuro. Mantenha o centro oco e o encaixe firme sobre o topo da cúpula superior.
Passo 2 (Fase 4 - Colar Central): Sobre o hub interno, monte o colar mecânico superior octogonal (chunky low-poly). Corpo pesado e baixo em cinza-claro fosco com faixas horizontais laranjas e 4 recessos/portas de acoplamento nas diagonais (45°: NO, NE, SE, SO). Garanta que ele fique compacto e assentado bem próximo ao núcleo de energia.
Passo 3 (Fase 4 - Carcaças dos Canhões): Nos 4 encaixes diagonais (45°) do colar superior, acople as 4 carcaças dos canhões emissores. Modele blocos curtos, muito grossos e robustos (chunky low-poly) em azul-escuro fosco chanfrado, saindo diretamente do colar sem pescoço fino. Adicione 3 a 4 ranhuras laterais emissivas em ciano brilhante em cada canhão.
Passo 4 (Fase 4 - Anéis e Lentes): Na ponta de cada um dos 4 canhões azul-escuros, instale um anel frontal octogonal grosso e volumoso na cor laranja sólida fosca. No centro de cada anel laranja, encaixe uma lente emissora facetada em ciano brilhante. Mantenha os bocais bem alinhados com o eixo de cada canhão.
Passo 5 (Fase 4 - Anéis de Vento): Diretamente à frente das 4 lentes ciano dos canhões, posicione 4 conjuntos de 3 a 4 anéis de vento geométricos (torus facetados low-poly) em material translúcido cinza-ciano. Mantenha os anéis com espessura bem visível e perfeitamente alinhados ao eixo de cada canhão, próximos às pontas laranjas.

- [image(20261218-155252).png](referencias/image%2820261218-155252%29.png)
- [image(20261218-155253).png](referencias/image%2820261218-155253%29.png)
- [image(20261218-155255).png](referencias/image%2820261218-155255%29.png)
- [image(20261218-155256).png](referencias/image%2820261218-155256%29.png)
- [image(20261218-155257).png](referencias/image%2820261218-155257%29.png)
- [image(20261218-155258).png](referencias/image%2820261218-155258%29.png)

### Mensagem 20 · 15:56 UTC

Passo 1 (Fase 5 - Bocal da Chaminé Central): Sem alterar a base (Fase 1), os 4 tubos (Fase 2), o núcleo de energia (Fase 3) nem o colar e os 4 canhões (Fase 4), instale na abertura central do topo do colar o bocal da chaminé de dispersão. Modele um anel octogonal baixo, grosso e levemente alargado no topo (chunky low-poly), em azul-escuro fosco com detalhes em cinza-claro e faixas laranjas. Mantenha o centro oco e profundo para receber o tornado.
Passo 2 (Fase 5 - Funil Interno do Tornado): Saindo diretamente de dentro do bocal da chaminé central, modele o funil principal do tornado. Crie um cone low-poly torcido em espiral (flat shading com facetas bem definidas), fino na base encaixada dentro da chaminé e bem largo na abertura superior. Mantenha o eixo perfeitamente vertical e centralizado. Material ciano-azulado translúcido com leve brilho interno.
Passo 3 (Fase 5 - Faixas Espirais de Vento): Ao redor do funil principal do tornado, adicione 2 a 3 faixas/ribbons espirais facetadas em low-poly que sobem em rotação até o topo do vórtice. Dê espessura bem visível às faixas para manter leitura forte na silhueta. Material branco-ciano translúcido, criando contraste com o funil interno.
Passo 4 (Fase 5 - Partículas de Energia): Distribua de 10 a 14 pequenas partículas geométricas low-poly (pequenos diamantes, octaedros e cubos facetados) orbitando ao redor da parte média e superior do tornado. Use material emissivo brilhante alternando entre magenta/roxo vibrante e ciano luminoso para dar o toque final de energia ionizada.

- [image(20261218-155604).png](referencias/image%2820261218-155604%29.png)
- [image(20261218-155606).png](referencias/image%2820261218-155606%29.png)
- [image(20261218-155607).png](referencias/image%2820261218-155607%29.png)
- [image(20261218-155608).png](referencias/image%2820261218-155608%29.png)
- [image(20261218-155609).png](referencias/image%2820261218-155609%29.png)

### Mensagem 21 · 16:01 UTC

O resultado final da Máquina Climática (Fase 05) ficou excelente e toda a base, tubos, núcleo, colar, bocal e funil do tornado devem permanecer 100% travados. Porém, faça apenas estes 2 ajustes finais para bater o 1:1 com a referência:

1. Aumentar e destacar as partículas de energia: As partículas orbitando o tornado estão quase invisíveis. Aumente levemente a escala delas e aplique material emissivo vibrante alternando entre magenta/roxo e ciano luminoso (de 10 a 14 pequenos diamantes/octaedros/cubos low-poly orbitando a metade média e superior do vórtice).
2. Padronizar os anéis de vento dos 4 canhões: Os anéis de vento dos canhões traseiros parecem muito finos e perdem leitura no detalhe. Engrosse levemente os torus facetados translúcidos dos 4 conjuntos e confirme que todos estão perfeitamente centralizados e alinhados ao eixo de disparo de cada canhão.

Gere novamente a folha de validação final (especialmente o detalhe do vórtice e a vista de cima) apenas com essas correções.


