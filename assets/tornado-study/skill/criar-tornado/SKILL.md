---
name: criar-tornado
description: Cria um tornado novo para o Disaster Evolution (Roblox), de qualquer conceito (gelo, fogo, lava, void, areia, doces, tóxico, água, sakura...), no mesmo padrão do Breeze, do Dust Devil e do Tornado novos que o usuário aprovou - corpo de vento em camadas organizadas, sem miolo sólido, fundo escuro e faixas claras, vento saindo, boca para cima, silhueta e assinatura próprias. Traz os kits prontos (Blender + Roblox), as regras de gosto já aprovadas e recusadas e o jeito de comparar em vídeo. Use sempre que o usuário pedir para criar, refazer, estilizar, melhorar ou animar um tornado, funil, ciclone, furacão ou redemoinho, uma forma ou skin de tornado, ou disser "faz um tornado de X", "nesse padrão do Breeze", "refaz o Firenado", mesmo que não cite a skill. Não use para skills de ataque, partículas soltas, UI, calibração de números ou cenário.
---

# Criar tornado

Um conceito vira tornado em quatro passos: traduzir o conceito em dados, gerar pelo kit, julgar ao lado dos aprovados e mostrar em vídeo. Os kits já trazem geometria, movimento e VFX aprovados. O trabalho está no **conceito**: silhueta, cores e assinatura que façam alguém dizer o que é num relance.

## Antes de começar

Leia `references/gosto.md`. São as decisões do usuário, várias depois de recusas. Repetir um erro de lá custa uma rodada inteira.

Regras de trabalho com este usuário:

- **Um conceito por vez.** Ele já recusou um lote inteiro. Mostre um e espere o OK. Depois do OK, salve e anote; só comece outro quando ele pedir.
- **Não ligue nada ao jogo** (`src/`), não publique na conta e não commite sem ele pedir. O kit funciona sem upload.
- Se faltar algo que muda o resultado (por exemplo, "tornado de doce" é fofo ou assustador?), pergunte com `AskUserQuestion`, com opções. O que dá para decidir pelo conceito, decida.
- Responda em português, curto. Explique o que mudou no visual, não no código.

## Passo 1: traduzir o conceito

Leia `references/conceitos.md` e preencha esta ficha antes de mexer em arquivo:

| Item | Pergunta |
|---|---|
| Silhueta | Largo e pesado ou fino e nervoso? Desenhe o perfil do pé à boca. É o que mais separa um do outro de longe |
| Três cores | Qual é a escura, a média e a clara? As três com contraste forte entre si |
| Assinatura | Que objeto voa nele e só nele? (Breeze: folhas) |
| Chão | Que poeira ele levanta? (areia, neve, cinza, respingo) |
| Balanço | Calmo, nervoso, pesado? |
| Efeito próprio | Precisa de algo além do vento? (brasa, raio) Só se o conceito pedir |

Se o conceito já é uma forma do jogo, leia as cores dela em `src/shared/Config/SpinModelConfig.luau` (`Light`, `Tint`, `DustColor`) e parta dali: o jogador já a reconhece por elas.

## Passo 2: gerar

Há dois kits e um ponto de partida pronto no projeto:

- **`assets/kit-vento` (use este para formas novas):** corpo de vento pintado, do Dust Devil, o último estilo aprovado. Depende de `assets/tornados/breeze` no projeto, que aparece ao lado como régua.
- **Forma pesada, com nuvem, raio ou muito contraste:** parta de uma cópia de `assets/tornado-aprovado` do projeto, se ela existir. É o mesmo kit com essas peças a mais. Ajuste os caminhos de `roblox/default.project.json`: a pasta fica um nível mais fundo em `assets/tornados/`.
- **`assets/kit`:** lâminas 3D que sobem pelo funil, do Breeze. Só para mexer no próprio Breeze ou se o usuário pedir lâminas.

Copie para **dentro do projeto** (o `rojo` só roda onde existe `rokit.toml` acima):

```bash
cp -r <pasta desta skill>/assets/kit-vento <projeto>/assets/tornados/<nome>
```

Se a pasta de destino já existir, olhe o que tem nela e use outro nome; não sobrescreva.

No kit de vento, o kit sai igual ao Dust Devil. Trocar só as cores dá um recolor, o que já foi recusado: mude também `perfil`, `forma`, `estilo`, a assinatura e as peças do pé. As camadas e pinceladas ficam em `src/corpo.py` (`references/tecnica.md`, seção 7).

Edite só `conceito.json` na primeira versão (campos em `references/conceitos.md`). Depois:

```bash
bash gerar.sh          # malhas no Blender, cores, vento e place (uns 10 s)
bash gerar.sh cores    # só cores, balanço ou Luau mudaram (uns 3 s)
bash src/folha.sh 1.0 player,front,top   # prévia parada do Blender em renders/vistas/folha.png
```

A prévia do Blender serve para **forma**. Cor e VFX só valem no Roblox: os rastros, as cascas de pincelada e a poeira pintada só existem lá.

Quando `conceito.json` não bastar:

- **Assinatura nova:** escreva uma função de malha em `src/tornado_lib.py` (perto de `leaf` e `lasca`) e some em `ASSINATURAS`. Comprimento 2, centrada em 0, até uns 40 triângulos.
- **Quantidade ou posição das lâminas:** `families` em `roblox/src/Tornado.luau` é o que vale; repita em `FAMILIES` de `src/tornado.py` para a prévia bater.
- **Efeito próprio:** some em `Tornado.new` e `Tornado.update`, sempre por fora do corpo. Leia `references/tecnica.md` antes: há limites do Roblox que falham em silêncio.

Não edite `roblox/referencia/`: é o Breeze aprovado, congelado, que serve de régua.

## Passo 3: ver no Roblox ao lado do Breeze

Siga `references/roblox.md` (abrir o Studio, gravar, montar o vídeo, medir). O place mostra o Breeze aprovado à esquerda e o novo à direita.

Olhe os quadros você mesmo antes de entregar. Refaça se qualquer resposta for "não":

1. Pela câmera do jogador (de cima), a boca está cheia, com borda clara e interior escuro?
2. Num quadro pequeno, dá para dizer **qual** tornado é, sem ler o nome?
3. As três cores aparecem do pé ao topo, em vez de um degradê?
4. A boca fica apontada para cima quase o tempo todo, com o corpo serpenteando?
5. O topo está tão cheio quanto a base e termina em pontas de vento, não num corte reto?
6. Parando o vídeo em qualquer quadro, **não** dá para apontar onde acaba o modelo e começa o efeito? Nenhum cone sólido no meio?
7. Ao andar, o topo atrasa e a poeira fica para trás?
8. Ao lado do Breeze, do Dust Devil e do Tornado, parecem do **mesmo jogo**, mas não o mesmo tornado repintado?
9. É tão grande e imponente quanto a forma do jogo que ele substitui?
10. As faixas seguem todas a mesma hélice, sem anel solto nem efeito cruzando o corpo?
11. Sai vento da boca e poeira do pé?

A pergunta 8 é a armadilha dos kits. Se só as cores mudaram, volte à silhueta e à assinatura.

## Passo 4: entregar

- Um vídeo comparado, com rótulos: de cima, de frente e andando.
- Três ou quatro linhas: a ideia, o que ficou diferente do Breeze, o que você acha mais fraco.
- O custo medido com 1 e com 16 tornados, e que **não foi testado em celular** (a menos que tenha sido).
- Uma pergunta só: aprovado ou o que mudar?

Depois do retorno, mude **uma coisa por vez** e mostre antes/depois. Se ele der duas direções possíveis, faça as duas e mostre lado a lado: foi assim que ele escolheu cor e balanço no Breeze.

Quando aprovar, congele uma cópia em `assets/<nome>-aprovado/` com um `LEIA-ME.md`, anote o caminho na memória e acrescente em `references/gosto.md` o que ele aprovou ou recusou de novo.
