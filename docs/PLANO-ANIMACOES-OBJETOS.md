# Animações dos objetos: pedidos do usuário (28/12)
Regra dele: "melhorar a animação" = feita no Blender com FX e efeitos de animação real, não com partes do jogo.

| Objeto | Pedido |
|---|---|
| Plane (feito, versão 916) | mais lenta, está rápida demais para ver |
| Oil Tank (feito, versão 916) | animação boa; melhorar a explosão e os destroços |
| Excavator | fazer uma animação melhor |
| ATM | manter; microanimação de Scrap saindo dele |
| Bank Vault | mesma ideia do ATM (Scrap saindo) |
| Crane | um pouco mais lenta; bursts maiores, explosão parecer maior |
| Cargo Ship | um pouco mais lenta e melhorar |
| Submarine | animação boa; melhorar o burst |
| Train | mais lento; explosão maior e melhor |
| Skyscraper | cair de cima, bater muito forte no chão, onda de choque no chão |
| Helicopter | mais lenta; atirando nas construções |
| Jet | mais lenta; explodir conforme encosta nas construções |
| Rocket | mais lenta; barrage de verdade, vários foguetinhos |
| Satellite | mais lenta; raio laser de verdade |
| Meteor | um pouco mais lenta; cair numa área e explodir |
| Mini Black Hole | parecida com a singularidade do Black Hole normal, puxando as coisas |
| Cow | boa; explosão um pouco maior |
| Shark | um pouco mais lenta; burst maior |
| Baby Dragon | melhorar o fogo |

Ficam como estão: Cooling Tower, Armored Truck, Container, Buoy, Cruise Ship, Bus.
Não comentados (não mexer): Car, Cone, Mailbox, Barrel, Hydrant, Truck, Ice Cream, Food Cart.

## Vídeos dos 17 objetos (29/12, APROVADOS; Shark refeito com rig, aguardando OK)
- Vídeos: `docs/exemplos/objetos-blender-29-12/` (um por objeto e `TODOS-17.mp4`).
- Fonte no Blender: `assets/blender/ObjectFx/animacoes/` (`base.py` = cenário e efeitos, `cenas.py` = uma função por objeto).
- Shark: ele pediu rig com a boca abrindo. `rig_shark.py` corta a mandíbula e cria dentes, língua e 7 ossos (Body, Head, Jaw, Tail1, Tail2, FinL, FinR). Vídeos `Shark.mp4` e `SharkRig.mp4`; o anterior é `Shark_antes.mp4`.
- Nada disto está no jogo ainda.
