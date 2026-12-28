# Plano do tutorial (27/12/2026)

Situação: **passos 1 a 5 aplicados no código em 27/12** (sem commit). Passo 6: testado no Studio em 27/12, no PC e em tela de iPhone 7 simulada (667x375). `lune run check fix`: tudo OK, 1787 testes. Falta o celular de verdade e morrer/sair no meio do tutorial.

## Decisões

| # | Escolha |
|---|---|
| 1 | Destaque igual à imagem de exemplo |
| 2A | Aparece até a 1ª destruição, por 4 s depois de cada evolução e quando o jogador fica parado |
| 3A | Casa longe: destaca a construção quebrável mais perto |
| 4A | Símbolo de clique ao lado de `HOLD` (mouse no PC, dedo no celular) |
| 5A | `RELEASE` continua, só enquanto segura |
| 6B | Seta do PULL e da skill continua vindo de cima |
| 7A | `BASICS COMPLETE` só no fim do nível 4 |

## Como fica o destaque (imagem de exemplo)

- O alvo mantém a cor natural, sem preenchimento rosa.
- Contorno fino amarelo-claro em volta da silhueta inteira.
- Linha de setas amarelas `>>>` no chão, do tornado até o alvo.
- Uma seta amarela pequena, apontando para baixo, em cima do alvo.
- As outras construções quebráveis têm o mesmo contorno amarelo e a cor natural (pedido depois do plano, 27/12; antes eram rosa).

## Passos

### 1. Escolha do alvo
Arquivos: `src/client/City/CityClient.luau` (`guideBuilding`), `src/shared/Config/TutorialConfig.luau`, teste em `tests/`.
- Procurar casa só num raio curto (proposta: 128 studs). Hoje são 512, e uma casa longe ganha de um prédio ao lado.
- Sem casa no raio: usar a construção quebrável mais perto.
- Não contar como casa: Doghouse, Warehouse e Lighthouse (hoje entram porque o nome contém "house").
- Pronto quando: a seta nunca ignora um alvo colado no jogador.

### 2. Destaque igual à imagem
Arquivo: `src/client/City/TutorialClient.luau`.
- Tirar o preenchimento rosa só do alvo. O contorno amarelo já existe.
- Mostrar a seta pequena para baixo em cima da construção (hoje fica desligada nesse caso).
- Manter as setas no chão e os três momentos da decisão 2A.
- Pronto quando: a captura no jogo bate com a imagem, no PC e no celular.

### 3. PULL com símbolo de clique
Arquivos: `src/client/City/TutorialFocus.luau`, `src/client/City/TutorialClient.luau`.
- `TutorialFocus` só aceita texto. Adicionar um ícone opcional ao lado da legenda.
- `HOLD` com mouse (PC) ou dedo (celular). `RELEASE` sem ícone, só enquanto segura.
- A seta continua vindo de cima.
- Pronto quando: o ícone troca com o aparelho e nada cobre o joystick nem o pulo.

### 4. Conferir o que já foi feito
Não mexer se estiver certo:
- Skill: só `PRESS Q!` (PC) ou `TAP!` (celular).
- Sem avisos de recap, next form, leave, destroy, destroyed, find building e hint building.
- `SMASH TO EVOLVE` e o aviso final sem símbolo de tornado.
- `BASICS COMPLETE` só no nível 4.
- Meta de rebirth, no PC, abaixo do indicador de área.

### 5. Limpar textos sem uso
Arquivos: `src/shared/Config/TutorialConfig.luau`, `docs/localization/ui-source.csv`, `tests/Tutorial.spec.luau`.
- Apagar `Leave`, `Destroy`, `Destroyed`, `FindBuilding`, `HintBuilding`, `Recap`, `NextForm`, `SkillAim` e `SkillAhead`, depois de confirmar que nada usa.

### 6. Testar
- Conta nova no Studio, do nível 1 ao 4, no PC e num celular de tela baixa.
- Casos: casa perto, casa longe, sem casa, trocar de aparelho, morrer e sair no meio.
- Capturas novas em `docs/guias-capturas/`. As atuais são de antes da mudança das 14:20.
- Rodar `lune run check fix` quando você liberar.

## Ordem

1 → 2 → 3 → 4 → 5 → 6. O passo 2 depende do 1. O 3 é independente.

## Fora do plano

Recompensas, save, XP e a ordem das etapas do tutorial não mudam.
