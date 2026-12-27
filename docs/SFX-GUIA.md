# Guia de SFX — Disaster Evolution

Mantido pela sessão "SFX (especialista)". Estado de 10/12/2026. Todo som novo passa por aqui.

## 1. Como o som funciona hoje

Três caminhos de som no cliente (o servidor não toca nenhum som):

| Onde | API | Como toca | Limite |
|---|---|---|---|
| `src/client/Feedback.luau` + `Config/FeedbackConfig.luau` | `Sound` (antiga) | cria um `Sound` novo em `SoundService.FeedbackSounds` a cada toque, destrói no fim; sempre 2D | `MinGap` por tipo + teto global com prioridade |
| `src/client/City/OrbClient.luau` + `Config/OrbConfig.luau` | `AudioPlayer -> Wire -> AudioDeviceOutput` (nova) | pool de 3 vozes; 2D | até 6 sons por lote, espaçados 0.07 s |
| `src/client/City/CrowdClient.luau` + `Config/CrowdConfig.luau` | `AudioPlayer` em loop (nova) | 2D, volume pela distância câmera → pessoa gritando | 1 loop só |
| `src/client/City/TornadoJuice.luau` (vento) | `Sound` em loop | 2D, volume/tom pelo nível | 1 loop só |

API do Feedback: `Feedback.play(kind, { Gui?, World?, Amount?, Text?, NoNumber?, Pitch?, Strength? })`.
`World` só posiciona o número e o tremor; o som continua 2D.
Todo `GuiButton` do PlayerGui toca `Click` sozinho e `Hover` com o mouse (`Feedback.init`); janelas (`Ui/Motion.panel`) tocam `Open`/`Close`. Num mesmo clique só um som: Open/Close/Equip/Reward/Denied calam o Click.
UI (FeedbackConfig): Hover = switch.wav agudo e baixo; Open/Close = swoosh.wav agudo/médio; Equip = ping (desequipar mais grave).

Volume: todo som multiplica por `Options.volume("Sfx")` (vento usa `Options.volume("Wind")`).
Isso já inclui Master e Mute. No padrão vale 1.0; no máximo ~1.39. Não existe slider de música (não há música).
Não há `SoundGroup`. Passos e pulo do personagem estão desligados (`overrides/RbxCharacterSounds.client.luau` vazio).

## 2. Lista de sons (evento → som)

Ids:
- `POP` = `rbxassetid://109359226723492`
- `COIN` = `rbxassetid://135483737426662`
- `TIER_UP` = `rbxassetid://134821092416328`
- `BUBBLE` = `rbxassetid://137273815815490` (Creator Store "bubble-pop-100784")
- `BOOM` = `rbxasset://sounds/impact_explosion_03.mp3` (vem no cliente Roblox)
- `OUCH` = `rbxasset://sounds/impact_water.mp3` (vem no cliente Roblox)
- `rbxasset://sounds/...` = arquivos que vêm com o Roblox, sem upload.

Sons em uso:

| Evento | Tipo / onde dispara | Som | Vol | Pitch (± jitter) |
|---|---|---|---|---|
| Clique em qualquer botão | `Click` / `Feedback.luau:241` | `rbxasset://sounds/switch.wav` | 0.25 | 1.1 ± 0.05 |
| Quebrar coisa pequena perto | `Smash` / `TornadoJuice.luau:64` | POP | 0.3 | 0.9 ± 0.03, sobe 4% por quebra seguida (até 12) |
| Prédio alto (≥ 24 studs) cai perto | `Crash` / `TornadoJuice.luau:64` | BOOM | 0.55 | 0.7 ± 0.08 |
| Ganhar XP | `Xp` / `TornadoJuice.luau:101` | COIN | 0.08 | 1.2 ± 0.05 |
| Subir de nível | `Evolve` / `TornadoJuice.luau:110` | TIER_UP | 0.6 | 1 |
| Tela NEW LEVEL: título | `LevelUpSlam` / `LevelUpScreen.luau:320` | BOOM | 0.35 | 1.45 ± 0.03 |
| Tela NEW LEVEL: cada linha | `LevelUpRow` / `LevelUpScreen.luau:363` | POP | 0.4 | 1.15, +0.12 por linha |
| Rebirth | `Rebirth` / `TornadoJuice.luau:120` | TIER_UP | 0.8 | 0.75 |
| Prêmio / compra de dev product | `Reward` / `InterfaceController.luau:118` | BUBBLE | 0.5 | 0.9 ± 0.06 |
| Matar outro tornado | `Kill` / `DeathScreen.luau:240` | BOOM | 0.8 | 1.1 ± 0.03 |
| Levar dano | `Hurt` / `TornadoJuice.luau:133` | OUCH | 0.35 | 0.8 ± 0.08 |
| Skill começa | `SkillCast` / `SkillFx.luau:353` | `rbxasset://sounds/swoosh.wav` | 0.5 | 0.65 ± 0.06 |
| Skill explode no fim | `SkillBurst` / `SkillFx.luau:389` | BOOM | 0.7 | 0.8, menor com skill mais forte |
| Skill de um object | `SfxConfig.Objects[id]` / `WindClient.onFx` | um som por tipo de object (`ObjectSplat`, `ObjectMoo`...), Pro Sound Effects, 25/12 | ver Config | |
| Coletar orb | `OrbClient.luau:207` | BUBBLE (0.45, pitch 1.5) + `swoosh.wav` (0.18, pitch 1.6) | | tier: 1 / 0.85 / 0.7; sobe na sequência |
| Pessoas em pânico | `CrowdClient.luau:487` | `rbxassetid://9114012583` "Crowd Panic 2" (Pro Sound Effects, licenciado pelo Roblox) | 0.08–0.9 pela distância | |
| Vento do tornado (loop) | `TornadoJuice.luau:72` | `rbxasset://sounds/action_falling.ogg` | 0.12 → 0.45 com o nível | 1.15 → 0.7 com o nível |

## 3. Regras

1. **Número no Config.** Id, volume e pitch ficam em `FeedbackConfig` (ou `OrbConfig`/`CrowdConfig`). Nunca no código.
2. **Variar o tom.** Som que toca muito (quebra, orb, clique) tem `Jitter` 0.03–0.08. Som que é "símbolo" (level up, rebirth, kill) fica **sem** jitter: o jogador aprende o som.
3. **Sequência sobe o tom.** Golpes seguidos sobem ~4% cada, com teto (já feito em Smash e orbs). Dá a sensação de combo.
4. **Limite de sons ao mesmo tempo.** Todo som novo usa `MinGap` (≥ 0.05 s). Sons em lote (orbs) têm teto por lote. O Feedback tem teto global com prioridade (`SfxConfig.MaxSounds`).
5. **Volume por categoria.** Todo som multiplica por `Options.volume("Sfx")` (ou `"Wind"`). Som sem isso ignora o slider: proibido.
6. **Mistura.** As suas ações mais altas; os outros jogadores mais baixos; UI bem mais baixa que a destruição (clique 0.25, XP 0.08).
7. **2D vs posicional.** Tudo do seu tornado é 2D (a câmera fica longe do tornado). Hoje até a destruição perto é 2D, filtrada pela distância (`HearReach`). Som posicional só para coisas dos outros, se um dia for preciso.
8. **API.** Código que já funciona com `Sound` fica. Sistema novo pode usar `AudioPlayer` (como orbs e grito). Com `AudioPlayer`: use `Asset` (não `AssetId`); `Volume` padrão é 1.
9. **Som curto e seco.** Efeito ≤ 0.6 s; explosão ≤ 2 s; sem eco embutido; início do som nos primeiros ~10 ms (sem silêncio no começo).
11. **Som repetitivo (regra do usuário, 10/12).** Ataque, rajada, acerto, orb, coleta, passos e cliques tocam muitas vezes seguidas: nada agudo/estridente nem grave demais/abafado; faixa média, curto, suave. Todo disparo varia o tom (`Jitter` 0.08–0.10, ≈ ±8–12%) e o volume (`SfxConfig.VolumeJitter` = ±10%, vale para todo tipo com `Jitter` > 0). Som "símbolo" (morte, forma, level up) fica com `Jitter` 0. Ao gerar um som repetitivo, medir o espectro antes de ligar (centroide ~300–2500 Hz; meio da energia acima de ~120 Hz).
10. **Mesmo volume na origem.** Todo arquivo nosso sai normalizado (ver fluxo). O `Volume` no Config faz a mistura.

## 4. De onde vêm os sons (licença)

1. **Creator Store, áudio licenciado pelo Roblox** (criador "Roblox"): grátis e liberado em jogos Roblox. Primeira opção quando existe algo bom.
2. **ElevenLabs (gerado por nós).** Atenção à licença: no plano **Free** a ElevenLabs não dá uso comercial e pede crédito. O jogo vende produtos, então é comercial. Antes de lançar com sons gerados, o usuário precisa de um plano pago (Starter ou acima) — conferir os termos atuais no site da ElevenLabs. Plano hoje (10/12): Free, ~1.589 créditos; cada som custa ~50 créditos (≈ 30 sons).
3. Nada de sites de "sons grátis", nem ids antigos de terceiros.

Cada som novo ganha uma linha na seção 6 (origem, data, prompt).

## 5. Fluxo para criar um som novo

1. **Prompt no ElevenLabs** (sessão SFX, ferramenta sfx `eleven_text_to_sound_v2`). Descrever: o que é, curto, seco, "game sound effect", duração. 1 take por som, salvo pedido.
2. **Baixar** o arquivo para `assets/sfx/raw/<nome>.mp3`.
3. **Cortar e normalizar** com ffmpeg (já instalado):
   ```
   ffmpeg -i raw/nome.mp3 -af "silenceremove=start_periods=1:start_threshold=-50dB,loudnorm=I=-18:TP=-1:LRA=7,afade=t=out:st=<fim-0.05>:d=0.05" -ar 44100 -ac 1 nome.ogg
   ```
   Mono para efeito; estéreo só para UI grande ou ambiente. Arquivo final em `assets/sfx/<nome>.ogg`.
4. **Upload no Roblox** (um dos dois):
   - **Pelo agente:** Open Cloud `POST /assets/v1/assets`, `assetType: "Audio"`, criador = usuário dono do jogo (userId 468632439). O escopo `asset:write` já está ligado. Falta o usuário aprovar a pasta `assets/sfx` em Studio → Assistant Settings → MCP Permissions (pastas de upload).
   - **Pelo usuário:** Studio → aba View → Asset Manager → Bulk Import → escolher os `.ogg` de `assets/sfx/` → depois clicar com o direito no áudio → Copy Asset ID.
   - O upload fica privado do jogo. **Nunca** marcar "Distribute on Creator Store".
5. **Id no Config:** trocar o `Id` do tipo em `FeedbackConfig` (ou criar tipo novo + adicionar no `tests/Feedback.spec.luau`).
6. **Testar no Studio** e anotar na seção 6.

## 6. Sons nossos (manifesto)

| Nome | Arquivo | Asset id | Origem / prompt | Data |
|---|---|---|---|---|
Todos: ElevenLabs `eleven_text_to_sound_v2`, 1 take, plano Free, 10/12/2026, 50 créditos cada (450 no total). Cortados/normalizados com o ffmpeg do fluxo (mono, 44.1 kHz). Upload Open Cloud, dono userId 468632439, fica na moderação do Roblox por alguns minutos. Tipos em `Config/SfxConfig.luau`; fontes em `assets/sfx/<nome>.ogg` (brutos em `raw/`).

| Tipo (SfxConfig) | Arquivo | Asset id | Prompt | Onde toca |
|---|---|---|---|---|
| BurstCast | burst.ogg | 72494780953596 | "Short sharp wind whoosh burst, fast air gust, crisp transient, dry, game sound effect, 0.5 seconds" | aposentado 11/12: a rajada virou PULL (som em `PullFx`); o tipo fica no SfxConfig sem uso |
| BurstHit | hit.ogg | 130787826878805 | v2 (11/12 regenerado, 50 créditos, high-pass 150 Hz): "Short mid-range punchy impact thud with a quick air whoosh, soft body hit, clear mid frequencies, dry, game sound effect, 0.4 seconds" (v1 era sub-grave, id 125691178817421, aposentado) | levou o Knock de outro tornado |
| Death | death.ogg | 121255865146637 | "Deep descending collapse, low rumbling sub drop with falling pitch, defeat, dry, game sound effect, 1.2 seconds" | evento Died |
| CrateTick | crate_tick.ogg | 89299312656704 | "Single short wooden click tick, dry, crisp, game sound effect, 0.1 seconds" | giro da caixa (`WindClient.playOpening`, tom sobe) |
| CrateReveal | crate_reveal.ogg | 96125079837865 | "Treasure chest reveal, bright sparkling chime with a soft whoosh, rewarding, game sound effect, 0.8 seconds" | revelar item (tier 1-2) |
| CrateRare | crate_rare.ogg | 125018156489437 | "Epic rare item reveal, rising magical shimmer with a powerful bright chord hit, triumphant, game sound effect, 1.5 seconds" | revelar Epic+ (tier ≥ 3) |
| FormChange | form_change.ogg | 122708507662462 | "Transformation whoosh, swirling wind rising in pitch into a powerful low boom, dry, game sound effect, 1 second" | forma do tornado mudou para cima |
| Denied | denied.ogg | 96142481531339 | "Soft negative UI buzz, short low two-tone denied beep, dry, game sound effect, 0.25 seconds" | `InterfaceController.toast` sem cor (erro/recusa) |
| VortexSlam | vortex_slam.ogg | 82992696989858 | "Large vortex slam impact, swirling wind crashing down with a heavy ground boom, dry, game sound effect, 1.5 seconds" | fim do Vortex Slam (`SkillFx.onEnd`) |
| PullTap | pull_tap.ogg | 74419497359149 | take 1 de: "Short game sound effect, 0.3 seconds: quick wind suction pulling inward (reverse whoosh, low-mid airy), ending in a tiny soft muffled air pop. Dry, no reverb, no high-pitched tones, punchy and subtle." Saiu 2 s de sucção crescente; usado o fim (1,5–1,86 s) + 0,16 s do estouro do take 2; passa-baixa 2,6 kHz (centroide 2028 Hz), 0,52 s | cada puxão (PULL) — 11/12 |
| PullCharge | pull_charge.ogg | 118612587197831 | take 1 (0,8–1,86 s: sucção crescendo), passa-baixa 2,6 kHz, -20 LUFS, 1,06 s | segurando o PULL; `:Stop()` ao soltar |
| PullRelease | pull_release.ogg | 116794863831520 | take 2: "Game sound effect, 1.5 seconds: wind suction building up steadily for 1 second (low rumbling inhale of air, growing stronger), then a bigger deep punchy air burst release. Dry, no reverb, no high-pitched tones." Saiu só o estouro (1 s); passa-baixa 2,2 kHz (centroide 2346 Hz), 0,95 s | soltar o PULL carregado |

Teto global: `SfxConfig.MaxSounds = 8` sons do Feedback ao mesmo tempo. Cheio, um som de prioridade maior (`SfxConfig.Priority`: Evolve, Rebirth, Death, FormChange) corta o menor mais antigo (`Logic/SfxMix`); mudo não ocupa vaga.
`Feedback.play` aceita `Volume` (multiplica; som de outro jogador mais baixo pela distância) e devolve o `Sound` (para parar a carga do PULL). PULL: 2 gerações (100 créditos), 11/12.
Sem som ainda: fim do Twin Cyclones (propositalmente sem explosão), skill pronta. Game pass agora dispara `RewardGranted` (PerkService.confirmPass) e toca `Reward`.


## 7. Auditoria de timbre (10/12/2026)
Medido nos .ogg (centroide / frequência abaixo da qual está 50% da energia): burst 2029/146 Hz (ok, um pouco grave); **hit 1058/40 Hz (sub-grave, abafado: regenerar)**; death 123/68 (símbolo, ok); crate_tick 2705 (ok); crate_reveal 9330/8601 Hz e crate_rare 7158/4707 Hz (agudos, mas só tocam 1x por carta: ok, volume baixo); form_change 637/44 (símbolo); denied 303/204 (ok, grave-médio); vortex_slam 605/108 (ok, raro).

## 8. Ambientação (11/12)
Código: `AmbientClient.luau` + `Config/AmbientConfig.luau`. Todos em loop (ElevenLabs deu 1–2 s; ffmpeg estendeu para 5–7 s com cópias de tom 0.92/1.08 em crossfade e emenda cabeça-cauda; passa-baixa 1,8–3,5 kHz; -24 LUFS).
| Som | Asset | Uso |
|---|---|---|
| wind_loop | 114317617907770 | vento do seu tornado (volume sobe, tom desce com o nível) e dos outros (3D) |
| roar_loop | 91854553817438 | rugido grave, entra do nível 6 ao 30 |
| city_bed | 116908645284836 | fundo da cidade, abaixa com o nível |
| region_airport / harbor / metro | 78670048517565 / 78294095695599 / 95392876805676 | atributo `Region` do Player (= Id da `RegionConfig`, posto pelo `RegionClient`). `AmbientConfig.Regions` liga Id → loop: Airport → airport; Freight, Marina, IcePort → harbor; Downtown, EastTowers → metro; o resto fica sem tom. Troca de loop: o antigo abaixa até zero e só então entra o novo. |
Low: 3 camadas (sem fundo), 2 tornados de outros; High: 5.
Fundo da cidade **não** usa distância (decisão 11/12): o jogador está sempre dentro da cidade, então não há ponto fixo que faça sentido; o fundo só abaixa com o nível (o vento cobre).

## 10. Variações de destruição (23/12)
`Smash` e `Crash` têm `Sound` + `Variants`: cada quebra sorteia um som, nunca o mesmo da anterior (`SfxMix.variant`). `Start` pula o silêncio do arquivo, `Length` corta com fade.
Todos da Pro Sound Effects (Creator Store, licenciados pelo Roblox):
- Smash: 9118691819 pedras, 9114199750 reboco, 9113481220 madeira, 9117859890 cerâmica, 9114591515 vidro.
- Crash: 9126240449 madeira rachando, 9120957493 telhado, `impact_explosion_03` (antigo), 9119042093 rocha.

Ajuste (23/12, destruição em massa): 9 sons pequenos e 7 grandes; no máximo um pequeno a cada 0,35 s e um grande a cada 0,9 s; o tom sobe 1,5% por quebra (antes 4%).

## 9. Auditoria de mixagem (23/12)
Os 29 sons foram medidos (espectrograma, dB(A), pico, centro) e a mistura foi refeita por alvo de nível efetivo. Material em `docs/audio-audit/`: `spectrograms.png`, `table.md` (antes → depois por uso), `audit.py`, `mix.py`, `capture.txt`.
Os volumes e tons das tabelas das seções 2, 7 e 8 são anteriores a 23/12; o valor atual está nos Configs.
Alvos (dB(A) = asset + volume): símbolos (rebirth, kill) -20; level up -22; impactos -25; ações frequentes -29; muito frequentes -31; UI -37 a -48; XP -42.
`Sound.Eq = { grave, médio, agudo }` no FeedbackConfig/SfxConfig cria um `EqualizerSoundEffect` no toque.
Morte: `death_v2.ogg` (death.ogg com saturação para criar harmônicos), id 113122527203802, enviado 23/12.
