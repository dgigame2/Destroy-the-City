# Retenção — o que a UI liga (servidor pronto)

Servidor: `src/server/RetentionService.luau`. Regras: `src/shared/Logic/Retention.luau`. Números: `src/shared/Config/RetentionConfig.luau`.
O servidor decide tudo; o cliente só LÊ o atributo e PEDE pelo remote.

## 1. Ler: atributo `Retention` do LocalPlayer (JSON)

Publicado quando o save carrega e depois só quando algo muda (no máximo 2x/s): quest andou, prêmio pego (quest trocada), presente ficou pronto, entrou/saiu da partida, login do dia pago.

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
| `Gifts[i]` | `{ Minutes, XpBar, Scrap, Gears, Buff, Crate, Claimed, Ready }` — 8 presentes: 1, 3, 6, 10, 15, 20, 60, 90 min. Contagem regressiva: `Minutes*60 - tempo atual` |
| `Goals[i]` | QUESTS ativas (3; 4 com VIP `PerkGoals`): `{ Id, Kind, Text, Target, Progress, Done, Prize, PrizeKind, Claimed, XpBar, Scrap }`. Ver "QUESTS" abaixo |
| `Rerolls` | quantas trocas pagas de quest no total |
| `Login` | `{ Day, Max, Claimed, Pct, TomorrowDay, TomorrowPct }` → "DIA {Day}/{Max} +{Pct}%" e prévia "AMANHÃ +{TomorrowPct}%". Já vem em dobro para o VIP (`PerkLogin` = 2) |
| `StayWait` | segundos até poder pegar o "fique no jogo" (0 = pode) quando foi publicado |
| `StayXpBar` | prêmio do "fique no jogo" (fração da barra) |
| `SaveEvery` | intervalo mínimo entre dois "salvar agora" |

`XpBar` = fração da barra do nível ATUAL (ex.: 0.05 → mostrar "+5% XP"). `Scrap` = inteiro.

**QUESTS (rotativas, 11/12; substituem as "metas do dia"):**
- Mostrar: `Text` (ex.: "Destroy 30 buildings"), barra `Progress / Target` (Progress pode ter 1 casa: "1.7 / 2", "2.5 / 5"), `Prize` (texto pronto: "+60", sempre Scrap) e o ícone de Scrap (`PrizeKind` = `"Scrap"` sempre; quest não dá XP).
- `Done = true` → botão CLAIM (ou ✔). CLAIM = `InvokeServer("goal", i)`. O servidor confere o progresso real, paga e TROCA a quest `i` na hora por outra sorteada (nunca duas quests do mesmo `Kind` ativas: vale no sorteio, na troca e ao carregar save); o atributo atualiza sozinho com a nova quest no mesmo lugar `i`. Sem limite por dia.
- `Claimed` fica sempre `false` (campo antigo; ignorar). Não existe mais `Bonus` (prêmio das 3).
- `Kind`: `Destroy`, `Props`, `Orbs`, `Skills` (Q), `Pull`, `Evolve`, `XpBar` (barras de XP enchidas), `Buff` (orb de buff), `Minutes` (minutos na partida). Lista e prêmios em `RetentionConfig.Goals`.
- Exemplo de `Goals[1]`: `{ Id = "Destroy30", Kind = "Destroy", Text = "Destroy 30 buildings", Target = 30, Progress = 12, Done = false, Prize = "+60", PrizeKind = "Scrap", Claimed = false, XpBar = 0, Scrap = 60 }`

**Login:** o `WindService` já PAGA o login sozinho ao entrar (mensagem "DAILY REWARD"). Não existe "pegar login" no remote: a UI só mostra (`Claimed` fica `true` logo depois de entrar). No `RewardsData`, `Login.Claimable` = `not Login.Claimed` e `claim("Login")` não chama nada.

## 2. Pedir: RemoteFunction `Retention` (nome em `RemoteNames.Functions.Retention`)

`ok, info = remote:InvokeServer(acao, arg)`. Limite: 2 pedidos/s (rajada 6); passou disso → `false, "slow down"`.

| Ação | arg | Sucesso | Falha |
|---|---|---|---|
| `"state"` | — | `true, <mesma tabela do atributo>` | — |
| `"gift"` | índice 1..6 | `true, { Xp, XpBar, Scrap }` | `"not ready"`, `"not loaded"` |
| `"goal"` | índice da quest (1..3, 4 com VIP) | `true, { Xp, XpBar, Scrap }` (paga, troca a quest, salva na hora) | `"not ready"` (incompleta), `"not loaded"` |
| `"reroll"` | índice da quest | `true, "prompt"`: servidor guardou a escolha no atributo `RerollPick` e abriu a compra `GoalReroll` | `"soon"` (ProductId 0: mostrar SOON), `"bad goal"`, `"not loaded"` |
| `"stay"` | — | `true, { Xp, XpBar, Scrap = 0 }` | `{ Wait = segundos }` ou `"not ready"` (fora da partida) |
| `"save"` | — | `true, "saved"` ou `true, "recent"` (salvo há menos de `SaveEvery` s) | `"busy"`, `"nosave"` (NÃO mostrar "salvo") |

`Xp` = XP de verdade que entrou (para o número na tela). Nunca entrega duas vezes: marcar e pagar acontecem juntos no servidor.

## 3. ESC

- **Salvar agora:** botão chama `"save"`. Mostrar "SALVO" só com `ok == true`.
- **Fique no jogo:** ao abrir o ESC/sair, se `StayWait` (descontado o tempo passado) for 0, oferecer "+3% XP por ficar"; chama `"stay"`. Anti-abuso no servidor: só em partida, depois de 60 s jogados, 1x a cada 10 min.

## 4. Produtos pagos (sessão monetizacao)

- **Trocar quest (`GoalReroll`, ainda a decidir com o usuário):** a UI mostra "TROCAR" em cada quest e chama `InvokeServer("reroll", i)`. O SERVIDOR valida, põe `RerollPick = i` no jogador e abre a compra (a UI NÃO chama `PromptProductPurchase`). No recibo o `StoreService` chama `RetentionService.rerollGoal(player, RerollPick)`: a quest troca e o progresso dela volta a 0 (o atributo `Retention` atualiza sozinho).
- **Pegar todos os presentes (`AllGifts`):** a UI abre a compra do produto `AllGifts` (ProductConfig) como os outros produtos. No recibo o `StoreService` chama `RetentionService.claimAllGifts(player) -> number?`: pega todos os que faltam, ignorando o tempo (nil = save não carregou; 0 = nada faltando, o StoreService compensa).

## 5. Como testar no Studio

1. Play. No console do cliente: `print(game.Players.LocalPlayer:GetAttribute("Retention"))` → JSON com 8 presentes, 3 quests (Text/Prize), Login.
2. Jogar 1 min em partida → `Gifts[1].Ready = true`; `remote:InvokeServer("gift", 1)` → `true, {Xp=...}`; de novo → `false, "not ready"`.
3. Destruir prédios/objetos, pegar orbs/buff, usar Q/PULL, EVOLVE, ganhar XP, ficar na partida → `Progress` da quest do tipo sobe. Completa (`Done`) → `InvokeServer("goal", i)` → `true, {...}` e a quest `i` vira outra com Progress 0; de novo → `"not ready"`.
4. `InvokeServer("save")` 2x seguidas → `"saved"` e depois `"recent"`.
5. `InvokeServer("stay")` antes de 60 s → `{Wait=...}`.
