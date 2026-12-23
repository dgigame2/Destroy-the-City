# Do conceito ao conceito.json

## Campos

| Campo | O que faz | Breeze | Faixa segura |
|---|---|---|---|
| `forma.raio_boca` | Raio da boca dividido pela altura | 0,39 | 0,28 (fino) a 0,50 (largo) |
| `forma.curva` | Curva do funil: maior = pé mais fino e boca que abre de repente | 1,18 | 1,1 a 1,35 |
| `forma.espiral` | Giro das faixas: maior = mais deitadas | 5,2 | 4,2 a 5,8. Acima disso viram anéis empilhados |
| `cores.escuro/medio/claro` | As três cores das lâminas | | |
| `cores.*_sombra` | Faixa de baixo de cada lâmina | | 20 a 30% mais escura, mesmo tom |
| `cores.neon` | Fios claros que brilham (material Neon) | branco | A cor mais clara do conceito |
| `vento.*` | Pinceladas por fora | perto de `cores` | |
| `rastros.*` | Rastros finos | mais escuros que `cores` | O rastro sai mais claro na tela: escolha 10 a 20% mais escuro |
| `poeira.*`, `jato.*` | Ondas no chão e partículas do pé | areia | Contraste com o **chão**, não com o corpo |
| `assinatura.malha` | `folha`, `lasca` ou função nova | folha | |
| `assinatura.clara/escura/detalhe` | Metades do objeto e a linha do meio | | |
| `assinatura.soltas/presas` | Quantas voam em volta; quantas na ponta do aro | 15 / 3 | até 20 / até 3 |
| `assinatura.finas` | Uma em cada quatro fina e comprida (capim) | true | `false` para pedra, gelo, brasa |
| `assinatura.neon` | Brilha, na cor `clara` | false | `true` para brasa, energia |
| `estilo.Orbit` | Quanto o corpo sai do eixo | 0,075 | 0,04 (pesado) a 0,10 |
| `estilo.Twist` | Atraso do topo (0 = pião) | 4,2 | 3,5 a 5 |
| `estilo.Rate` | Voltas por segundo do balanço | 1,1 | 0,6 (gigante) a 1,5 (nervoso) |
| `estilo.Gust` | 0 constante, 1 em trancos | 0 | até 0,5 |
| `estilo.Rim`, `estilo.Up` | Balanço da boca e quanto ela fica reta | 0,04 / 0,85 | Não mexer: é a regra da boca |

Só no kit de vento pintado (`assets/kit-vento`):

| Campo | O que faz | Dust Devil |
|---|---|---|
| `perfil` | Lista de `[altura, raio]`, de 0 a 1: desenha a silhueta. É o que mais separa uma forma da outra | pé de corda (0,085), cintura fina, boca que abre de repente |
| `forma.voltas` | Voltas das faixas do pé à boca | 2,2 |
| `forma.escala` | Porte visual acima da altura pedida | 1,12 |
| `estilo.Orbit` | Vai mais alto que no Breeze sem parecer bambo | 0,17 |
| `sopro` | Quanto vento e poeira saem, e a cor deles | 0,55 / 0,42 |
| `graveto`, `torrao` | Cores das peças 3D extras deste conceito | |

Nesse kit as cores de `cores` são usadas exatas, sem o exagero da regra 5: o corpo é pintado e quase não recebe sombra.

**Forma pesada (Tornado aprovado, `assets/tornado-aprovado/conceito.json`):** `raio_boca` 0,42, `voltas` 2,7, pé grosso no `perfil` (0,17), `Orbit` 0,12, `Twist` 3,6, `Rate` 0,38, `Gust` 0,2. Os campos `nuvem` e `raio` (cores) e a assinatura `tabua` só existem nessa pasta, não no `kit-vento`: copie de lá o trecho de `corpo.py`, `tornado_lib.py` e `Tornado.luau`.

As faixas vêm do raciocínio e dos testes com Breeze e um gelo de prova (raio 0,31, curva 1,3, espiral 4,4). Fora disso, confira com mais cuidado.

## Cores

1. As três precisam se separar em **luminosidade**, não só em tom. Teste: em cinza, ainda dá para contar três?
2. A escura é um tom profundo da própria cor (vinho, azul-marinho, verde-garrafa), não preto nem cinza.
3. A clara quase nunca é branco puro em conceito quente: creme, amarelo-claro.
4. Confira contra o **chão verde e o céu azul** do jogo. Tornado verde ou azul-claro some: aumente a escura e a clara.

5. **Cor quente precisa de exagero.** A luz do céu é azulada: na sombra, ocre vira oliva e creme vira menta. No Dust Devil, o laranja que ficou certo na tela foi (255, 134, 32), não (232, 150, 58). Em `neon` e `rastros`, creme puxa para amarelo-limão: baixe o verde, como em (255, 190, 116).

## Silhueta

- **Leve ou rápido:** fino, curva alta, `Rate` alto.
- **Pesado ou gigante:** largo, curva baixa, `Rate` baixo, `Orbit` baixo.
- "Fino" vale para pé e cintura. Boca e porte continuam grandes, ou o tornado perde imponência.
- Mude pelo menos `raio_boca` em 0,05 ou mais em relação ao Breeze, ou os dois vão parecer o mesmo.

## Assinatura

Pergunte: "o que este tornado arrancou do lugar de onde veio?" Deve ser reconhecível pequeno e ter cor que **contraste com o corpo** (as folhas verdes funcionam porque o corpo é azul). Um tipo só, bem visível, ganha de três misturados.

## Pontos de partida

Sugestões, **não testadas**, menos a tempestade (o gelo foi gerado só como prova da ferramenta). Use como começo, não como resposta.

| Conceito | Silhueta | Escura / média / clara | Assinatura | Chão | Próprio |
|---|---|---|---|---|---|
| Gelo | fino, curva 1,3 | marinho / ciano / branco | `lasca` ciano | neve | |
| Fogo | médio, `Gust` 0,4 | vinho / laranja / amarelo-claro | brasa: `lasca` pequena, `neon` | cinza escura | poucas fagulhas subindo |
| Lava | largo, `Rate` 0,7 | carvão / vermelho / laranja neon | pedra: `lasca` escura | fumaça escura | |
| Areia | largo, curva 1,1 | marrom / ocre / creme | ossinho ou pedra | areia, muita | |
| Void | fino, `Twist` 5 | quase preto roxo / roxo / lilás neon | caco: `lasca` neon | névoa roxa | |
| Água | largo, `espiral` 5,6 | azul-petróleo / turquesa / espuma | gota ou peixe (malha nova) | respingo branco | |
| Tóxico | médio | verde-garrafa / verde-limão / amarelo | bolha (malha nova) | lodo | |
| Sakura | leve | vinho / rosa / branco | pétala: `folha` rosa, `finas` false | pétalas claras | |
| Tempestade (**feito e aprovado**) | coluna grossa, `Gust` 0,2 | grafite / cinza neutro / cinza-claro quente | tábua arrancada | terra bege | raio curto e nuvem na boca |
