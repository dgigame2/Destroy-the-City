--!strict
-- Feedback triplo de toda ação do jogador (regra da skill goat): SOM + SHAKE + NÚMERO pequeno.
-- client/Feedback.luau toca os três a partir daqui; o teste Feedback.spec confere que todo tipo tem os três.
--
-- Sound: Id, Volume, Pitch (+ Jitter de pitch), MinGap = intervalo mínimo entre dois sons desse tipo.
-- Shake: Camera = força do tremor da câmera (studs, escala com o tamanho do jogador) OU Ui = graus de
--        balanço do botão/painel; Seconds = duração.
-- Number: Color, Format ("+%d", "-%d", texto fixo...), Merge = segundos em que números seguidos se somam.
-- Sons "rbxasset://sounds/..." vêm junto com o Roblox (não precisam de upload).

-- Eq = ganhos em dB { grave < 400 Hz, médio, agudo > 4 kHz } (EqualizerSoundEffect). Números: docs/audio-audit.
export type Sound = {
	Id: string,
	Volume: number,
	Pitch: number,
	Jitter: number,
	MinGap: number,
	Eq: { number }?,
	Start: number?, -- segundo onde o arquivo começa a tocar (pula o silêncio)
	Length: number?, -- corta (com fade) depois de tantos segundos
}
export type Shake = { Camera: number?, Ui: number?, Seconds: number }
-- Hidden = true: esse tipo NÃO mostra número (decisão do usuário, 16/11/2026: "+1" a cada clique e no prêmio
-- poluía a tela). O som e o balanço continuam.
export type Number = {
	Color: { number },
	Format: string,
	Merge: number,
	Hidden: boolean?,
	Outline: number?,
	Scale: number?,
}
export type Haptic = { Power: number, Ms: number, Gap: number }
export type Kind = { Sound: Sound, Variants: { Sound }?, Shake: Shake, Number: Number }

local POP = "rbxassetid://109359226723492"
local COIN = "rbxassetid://135483737426662"
local TIER_UP = "rbxassetid://134821092416328"
-- estouro de bolha do resgate (Creator Store "bubble-pop-100784"), outro que o POP de comer
local BUBBLE = "rbxassetid://137273815815490"
-- vêm no cliente do Roblox (content/sounds), sem upload
local BOOM = "rbxasset://sounds/impact_explosion_03.mp3"
local OUCH = "rbxasset://sounds/impact_water.mp3"

local function sound(
	id: string,
	volume: number,
	pitch: number,
	jitter: number,
	minGap: number,
	eq: { number }?,
	start: number?,
	length: number?
): Sound
	return {
		Id = id,
		Volume = volume,
		Pitch = pitch,
		Jitter = jitter,
		MinGap = minGap,
		Eq = eq,
		Start = start,
		Length = length,
	}
end

-- pedaço de destruição pequena: jitter e intervalo iguais para todas as variações
local function debris(
	id: number,
	volume: number,
	pitch: number,
	minGap: number,
	start: number,
	length: number,
	eq: { number }?
): Sound
	return sound(`rbxassetid://{id}`, volume, pitch, 0.08, minGap, eq, start, length)
end

local BIG = { 3, 0, -3 } -- construção grande: um pouco mais de grave que a mesma peça numa casa

local kinds: { [string]: Kind } = {
	-- qualquer botão (número = "+1" pequeno no botão: confirma o toque)
	Click = {
		Sound = sound("rbxasset://sounds/switch.wav", 0.3, 1.1, 0.08, 0.05, { 0, 0, -6 }),
		-- sem tremida no clique (pedido do usuário 01/12): girava a janela inteira e girado não é recortado
		Shake = { Seconds = 0.15 },
		Number = { Color = { 255, 255, 255 }, Format = "+%d", Merge = 0.3, Hidden = true },
	},
	-- Paleta da UI ("de olhos fechados"): só som, sem tremida nem número. Tocados por client/Feedback.luau:
	-- Hover (mouse em cima de botão), Open/Close (janelas, Ui/Motion) e Equip (servidor confirmou; desequipar = grave)
	Hover = {
		Sound = sound("rbxasset://sounds/switch.wav", 0.13, 1.4, 0.03, 0.08, { 0, 0, -8 }),
		Shake = { Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0, Hidden = true },
	},
	Open = {
		Sound = sound("rbxasset://sounds/swoosh.wav", 0.34, 1.6, 0, 0.15),
		Shake = { Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0, Hidden = true },
	},
	Close = {
		Sound = sound("rbxasset://sounds/swoosh.wav", 0.31, 1, 0, 0.15),
		Shake = { Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0, Hidden = true },
	},
	-- compra com Robux confirmada pelo Roblox (client/Feedback.luau)
	Purchase = {
		Sound = sound(TIER_UP, 0.46, 1.15, 0, 0.5),
		Shake = { Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0, Hidden = true },
	},
	Equip = {
		Sound = sound("rbxassetid://9119669065", 0.5, 1, 0.03, 0.1), -- "Suction Pop 4" (Pro Sound Effects): o object encaixa no vento
		Shake = { Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0, Hidden = true },
	},
	-- prêmio resgatado (diário/semanal) ou prêmio especial
	-- tela NEW LEVEL: o título "bate" na tela (estrondo curto e agudo; balança o título)
	LevelUpSlam = {
		Sound = sound(BOOM, 0.35, 1.45, 0.03, 0.3),
		Shake = { Ui = 7, Seconds = 0.3 },
		Number = { Color = { 255, 228, 90 }, Format = "LV %d", Merge = 0 },
	},
	-- tela NEW LEVEL: cada linha (DAMAGE, HP) estoura ao aparecer
	LevelUpRow = {
		Sound = sound(POP, 0.47, 1.15, 0.05, 0.05),
		Shake = { Ui = 3, Seconds = 0.18 },
		Number = { Color = { 150, 255, 120 }, Format = "%d", Merge = 0 },
	},
	Reward = {
		-- bolha estourando, um pouco mais grave e variando a cada resgate (parecido, não igual)
		Sound = sound(BUBBLE, 0.57, 0.9, 0.06, 0.2),
		Shake = { Ui = 4, Seconds = 0.25 }, -- o cartão do prêmio é grande: balanço leve (antes 12 "tremia a tela")
		Number = { Color = { 255, 227, 107 }, Format = "+%d", Merge = 0, Hidden = true }, -- o cartão já mostra o prêmio
	},
	-- ===== tornado (client/City/TornadoJuice) =====
	-- o tornado quebrou algo pequeno perto de você (tom sobe na sequência: Pitch vem do TornadoJuice)
	-- Variants: um som diferente a cada quebra, sem repetir o anterior (Pro Sound Effects, licenciados pelo Roblox)
	Smash = {
		Sound = debris(9118691819, 0.2, 1, 0.35, 0, 0.7), -- pedras soltas
		Variants = {
			debris(9114199750, 0.16, 1, 0.35, 0, 0.7), -- reboco
			debris(9113481220, 0.67, 1, 0.35, 0.28, 0.7), -- madeira
			debris(9117859890, 0.2, 0.9, 0.35, 0.28, 0.7, { 0, 0, -10 }), -- cerâmica
			debris(9114591515, 0.11, 0.9, 0.35, 1.08, 0.7, { 0, -3, -10 }), -- vidro
			debris(9120801590, 0.08, 0.95, 0.35, 0, 0.7, { 0, 0, -8 }), -- madeira estalando
			debris(9116537007, 0.1, 0.9, 0.35, 0, 0.7), -- lata grande
			debris(9120256999, 0.13, 0.85, 0.35, 0.05, 0.7, { 0, 0, -6 }), -- lixeira
			debris(9114686041, 0.24, 1, 0.35, 0.45, 0.7), -- madeira se desfazendo
		},
		Shake = { Camera = 0.08, Seconds = 0.12 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0 },
	},
	-- construção grande desabou perto de você: estrondo (também varia)
	Crash = {
		-- 28/12 (usuário): os MESMOS sons das casas (Smash), só mais fortes, graves e compridos. Reprovados: explosão e
		-- gravações realistas de coisa pesada caindo
		Sound = sound("rbxassetid://9118691819", 0.34, 0.9, 0.08, 0.3, BIG, 0, 1.1), -- pedras soltas
		Variants = {
			sound("rbxassetid://9114199750", 0.27, 0.9, 0.08, 0.3, BIG, 0, 1.1), -- reboco
			sound("rbxassetid://9113481220", 1, 0.9, 0.08, 0.3, BIG, 0.28, 1.1), -- madeira
			sound("rbxassetid://9117859890", 0.34, 0.85, 0.08, 0.3, { 3, 0, -10 }, 0.28, 1.1), -- cerâmica
			sound("rbxassetid://9114686041", 0.4, 0.9, 0.08, 0.3, BIG, 0.45, 1.1), -- madeira se desfazendo
		},
		Shake = { Camera = 0.45, Seconds = 0.35 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0 },
	},
	-- ataque seu acertou e a construção ficou de pé: batida curta e seca, bem mais fraca que a destruição
	Hit = {
		Sound = sound("rbxassetid://9114686041", 0.14, 1.5, 0.08, 0.18, nil, 0.45, 0.25),
		Shake = { Camera = 0.06, Seconds = 0.1 },
		Number = { Color = { 255, 140, 40 }, Format = "-%d", Merge = 0 },
	},
	-- XP ganho (somado em sequência, sai do tornado)
	Xp = {
		Sound = sound(COIN, 0.11, 1.2, 0.08, 0.3),
		Shake = { Camera = 0.02, Seconds = 0.1 },
		Number = { Color = { 255, 216, 0 }, Format = "+%d XP", Merge = 0.6, Outline = 3.5, Scale = 1.25 },
	},
	-- EVOLVE, contração: vento cujo tom sobe até o estouro (client/City/LevelUpFx)
	EvolveCharge = {
		Sound = sound("rbxasset://sounds/action_falling.ogg", 0.5, 0.8, 0, 0.3),
		Shake = { Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0, Hidden = true },
	},
	-- EVOLVE: subiu de nível (tocado no instante em que cresce)
	Evolve = {
		Sound = sound(TIER_UP, 0.46, 1, 0, 0.2),
		Shake = { Camera = 0.7, Seconds = 0.4 },
		Number = { Color = { 125, 255, 138 }, Format = "LV %d!", Merge = 0 },
	},
	-- REBIRTH feito (número = total de rebirths)
	Rebirth = {
		Sound = sound(TIER_UP, 0.59, 0.75, 0, 1),
		Shake = { Camera = 1.2, Seconds = 0.7 },
		Number = { Color = { 255, 214, 70 }, Format = "REBIRTH %d!", Merge = 0 },
	},
	-- você destruiu outro tornado (número = XP ganho)
	Kill = {
		Sound = sound(BOOM, 0.84, 1.1, 0.03, 0.2),
		Shake = { Camera = 1, Seconds = 0.45 },
		Number = { Color = { 255, 216, 0 }, Format = "+%d XP", Merge = 0, Outline = 3.5, Scale = 1.25 },
	},
	-- skill (Q) lançada: whoosh grave, tremida mínima (o burst final é que treme)
	SkillCast = {
		Sound = sound("rbxasset://sounds/swoosh.wav", 1, 0.65, 0.08, 0.2),
		Shake = { Camera = 0.04, Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0 },
	},
	-- skill terminou em burst: estrondo (Strength = força do burst; a tremida vem do SkillLooks)
	SkillBurst = {
		Sound = sound(BOOM, 0.46, 0.8, 0.06, 0.25, { -4, 4, 0 }),
		Shake = { Camera = 0.1, Seconds = 0.2 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0 },
	},
	-- explosão do fim do Black Hole (Strength = 0..1 pela distância da câmera): tremida breve
	BlackHoleBlast = {
		Sound = sound(BOOM, 0.48, 0.65, 0.05, 0.3, { -4, 6, 0 }),
		Shake = { Camera = 0.9, Seconds = 0.3 },
		Number = { Color = { 220, 190, 255 }, Format = "%d", Merge = 0 },
	},
	-- erupção do Volcanic Cataclysm (rachaduras de lava; Strength = 0..1 pela distância da câmera; no lugar do SkillBurst)
	MagmaErupt = {
		Sound = sound(BOOM, 0.58, 0.7, 0.05, 0.3, { -4, 4, 0 }),
		Shake = { Camera = 1.2, Seconds = 0.7 },
		Number = { Color = { 255, 140, 40 }, Format = "%d", Merge = 0 },
	},
	-- raio do Supertornado caiu (Strength = 0..1 pela distância da câmera)
	Thunder = {
		Sound = sound(BOOM, 0.63, 1.35, 0.06, 0.2),
		Shake = { Camera = 0.9, Seconds = 0.35 },
		Number = { Color = { 170, 215, 255 }, Format = "%d", Merge = 0 },
	},
	-- objeto do Vento disparou um buff (só o seu): estalo curto
	WindFx = {
		Sound = sound("rbxasset://sounds/swoosh.wav", 0.3, 1.2, 0.06, 0.35), -- reserva: cada object tem o seu em SfxConfig.Objects
		Shake = { Camera = 0.03, Seconds = 0.1 },
		Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0 },
	},
	-- levou dano de outro tornado (número = vida perdida)
	Hurt = {
		Sound = sound(OUCH, 0.3, 0.8, 0.08, 0.15, { 0, 0, -8 }),
		Shake = { Camera = 0.3, Seconds = 0.2 },
		Number = { Color = { 255, 110, 110 }, Format = "-%d", Merge = 0.5 },
	},
}

return table.freeze({
	Kinds = table.freeze(kinds),
	-- vibração (HapticEffect: celular e controle) das ações grandes; desliga junto com CAMERA SHAKE.
	-- Power = força no começo (0..1), caindo a zero em Ms; Gap = segundos mínimos desde a última vibração de qualquer tipo
	Haptics = table.freeze({
		Crash = table.freeze({ Power = 0.35, Ms = 80, Gap = 0.4 }),
		Evolve = table.freeze({ Power = 0.6, Ms = 200, Gap = 0 }), -- raro: nunca é cortado por um prédio
		Rebirth = table.freeze({ Power = 0.8, Ms = 300, Gap = 0 }),
	}) :: { [string]: Haptic },
	MaxCameraShake = 1.5, -- teto (studs na escala 1): tremores seguidos não se somam sem limite
	NumberSeconds = 0.8, -- número sobe e some em menos de 1 segundo
	NumberRise = 40, -- pixels que o número sobe na tela
	NumberSize = 26, -- altura do número (px, na escala da UI)
	-- juice do tornado (client/City/TornadoJuice)
	Tornado = table.freeze({
		HearReach = 3, -- só toca o que quebrou a até 3x o seu raio (+ Margin): a destruição dos outros longe fica muda
		HearMargin = 20, -- studs
		AttackStrength = 1.4, -- caiu com um ataque seu (skill, objeto, PULL): tremida e volume x tanto
		AttackVolume = 1.35,
		BigHeight = 24, -- construção com essa altura (studs) ou mais = estrondo (Crash) em vez de pop
		-- tom e tremida pela altura do que quebrou: Small ou menos = primeiro valor, Big ou mais = segundo
		BySize = { Small = 4, Big = 70, Pitch = { 1.2, 0.84 }, Strength = { 0.7, 2 } },
		FirstStrength = 1.6, -- primeira destruição da sessão: estrondo (Crash) com a tremida x isto
		StreakWindow = 0.8, -- segundos entre quebras para a sequência continuar
		StreakStep = 0.015, -- o tom sobe 1,5% por quebra seguida (mais que isso fica estridente)...
		StreakCap = 12, -- ...até 12 quebras (+18%)
		WindId = "rbxasset://sounds/action_falling.ogg", -- vento em loop (vem no cliente do Roblox)
		WindVolume = { Base = 0.12, Step = 0.012, Max = 0.45 }, -- cresce com o nível
		WindPitch = { Base = 1.15, Step = -0.015, Min = 0.7 }, -- fica mais grave com o nível
	}),
})
