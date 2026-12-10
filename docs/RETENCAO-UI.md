# Retenção — o que a UI liga (servidor pronto)

Servidor: `src/server/RetentionService.luau`. Regras: `src/shared/Logic/Retention.luau`. Números: `src/shared/Config/RetentionConfig.luau`.
O servidor decide tudo; o cliente só LÊ o atributo e PEDE pelo remote.

## 1. Ler: atributo `Retention` do LocalPlayer (JSON)

Publicado quando o save carrega e depois só quando algo muda (no máximo 2x/s): meta andou, prêmio pego, presente ficou pronto, entrou/saiu da partida, login do dia pago, virada do dia (UTC).

```lua
local raw = Players.LocalPlayer:GetAttribute("Retention") -- string JSON ou nil (save ainda não carregou)
Players.LocalPlayer:GetAttributeChangedSignal("Retention"):Connect(...)
```

Campos:

| Campo | O que é |
|---|---|
| `Day` | dia UTC (`os.time() // 86400`) |
| `Played` | segundos jogados NA SESSÃO quando foi publicado (só conta com `InMatch`) |
| `At` | `workspace:GetServerTimeNow()` da publicação |
| `Counting` | `true` = relógio andando. Tempo atual = `Played + (GetServerTimeNow() - At)` se Counting, senão `Played` |
| `Gifts[i]` | `{ Minutes, XpBar, Scrap, Claimed, Ready }` — 6 presentes: 1, 3, 6, 10, 15, 20 min. Contagem regressiva: `Minutes*60 - tempo atual` |
| `Goals[i]` | `{ Id, Kind, Target, Progress, Claimed, XpBar, Scrap }` — 3 metas do dia (4 com VIP: atributo `PerkGoals`; a 4ª aparece na hora em que o VIP chega). `Kind`: `Destroy` (prédios), `Props` (objetos pequenos), `Orbs`, `Skills` (usos do Q). Pronta = `Progress >= Target and not Claimed` |
| `Bonus` | `{ XpBar, Scrap, Ready, Claimed }` — prêmio por pegar TODAS as metas do dia |
| `Rerolls` | quantas trocas de meta hoje |
| `Login` | `{ Day, Max, Claimed, Pct, TomorrowDay, TomorrowPct }` → "DIA {Day}/{Max} +{Pct}%" e prévia "AMANHÃ +{TomorrowPct}%". Já vem em dobro para o VIP (`PerkLogin` = 2) |
| `StayWait` | segundos até poder pegar o "fique no jogo" (0 = pode) quando foi publicado |
| `StayXpBar` | prêmio do "fique no jogo" (fração da barra) |
| `SaveEvery` | intervalo mínimo entre dois "salvar agora" |

`XpBar` = fração da barra do nível ATUAL (ex.: 0.05 → mostrar "+5% XP"). `Scrap` = inteiro.

**Login:** o `WindService` já PAGA o login sozinho ao entrar (mensagem "DAILY REWARD"). Não existe "pegar login" no remote: a UI só mostra (`Claimed` fica `true` logo depois de entrar). No `RewardsData`, `Login.Claimable` = `not Login.Claimed` e `claim("Login")` não chama nada.

## 2. Pedir: RemoteFunction `Retention` (nome em `RemoteNames.Functions.Retention`)

`ok, info = remote:InvokeServer(acao, arg)`. Limite: 2 pedidos/s (rajada 6); passou disso → `false, "slow down"`.

| Ação | arg | Sucesso | Falha |
|---|---|---|---|
| `"state"` | — | `true, <mesma tabela do atributo>` | — |
| `"gift"` | índice 1..6 | `true, { Xp, XpBar, Scrap }` | `"not ready"`, `"not loaded"` |
| `"goal"` | índice 1..3 | `true, { Xp, XpBar, Scrap }` (salva na hora) | `"not ready"`, `"not loaded"` |
| `"bonus"` | — | `true, { Xp, XpBar, Scrap }` (salva na hora) | `"not ready"`, `"not loaded"` |
| `"reroll"` | índice da meta (não pega) | `true, "prompt"`: servidor guardou a escolha no atributo `RerollPick` e abriu a compra `GoalReroll` | `"soon"` (ProductId 0: mostrar SOON), `"bad goal"`, `"not loaded"` |
| `"stay"` | — | `true, { Xp, XpBar, Scrap = 0 }` | `{ Wait = segundos }` ou `"not ready"` (fora da partida) |
| `"save"` | — | `true, "saved"` ou `true, "recent"` (salvo há menos de `SaveEvery` s) | `"busy"`, `"nosave"` (NÃO mostrar "salvo") |

`Xp` = XP de verdade que entrou (para o número na tela). Nunca entrega duas vezes: marcar e pagar acontecem juntos no servidor.

## 3. ESC

- **Salvar agora:** botão chama `"save"`. Mostrar "SALVO" só com `ok == true`.
- **Fique no jogo:** ao abrir o ESC/sair, se `StayWait` (descontado o tempo passado) for 0, oferecer "+3% XP por ficar"; chama `"stay"`. Anti-abuso no servidor: só em partida, depois de 60 s jogados, 1x a cada 10 min.

## 4. Produtos pagos (sessão monetizacao)

- **Trocar meta (`GoalReroll`):** a UI mostra "TROCAR" em cada meta não pega e chama `InvokeServer("reroll", i)`. O SERVIDOR valida, põe `RerollPick = i` no jogador e abre a compra (a UI NÃO chama `PromptProductPurchase`). No recibo o `StoreService` chama `RetentionService.rerollGoal(player, RerollPick)`: a meta troca e o progresso dela volta a 0 (o atributo `Retention` atualiza sozinho).
- **Pegar todos os presentes (`AllGifts`):** a UI abre a compra do produto `AllGifts` (ProductConfig) como os outros produtos. No recibo o `StoreService` chama `RetentionService.claimAllGifts(player) -> number?`: pega todos os que faltam, ignorando o tempo (nil = save não carregou; 0 = nada faltando, o StoreService compensa).

## 5. Como testar no Studio

1. Play. No console do cliente: `print(game.Players.LocalPlayer:GetAttribute("Retention"))` → JSON com 6 presentes, 3 metas, Login.
2. Jogar 1 min em partida → `Gifts[1].Ready = true`; `remote:InvokeServer("gift", 1)` → `true, {Xp=...}`; de novo → `false, "not ready"`.
3. Destruir prédios/objetos, pegar orbs, usar Q → `Progress` das metas sobe.
4. `InvokeServer("save")` 2x seguidas → `"saved"` e depois `"recent"`.
5. `InvokeServer("stay")` antes de 60 s → `{Wait=...}`.
