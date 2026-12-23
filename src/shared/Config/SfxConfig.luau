--!strict
-- Sons gerados por nós (ElevenLabs → ffmpeg → upload Open Cloud, 10/12/2026). Mesmo formato do FeedbackConfig.Kinds:
-- client/Feedback.luau procura primeiro no FeedbackConfig e depois aqui. Manifesto e prompts: docs/SFX-GUIA.md seção 6.
-- Arquivos fonte em assets/sfx/*.ogg. Ids sob moderação do Roblox no upload: se um não tocar, esperar alguns minutos.
local FeedbackConfig = if script then require(script.Parent.FeedbackConfig) else require("./FeedbackConfig")

local function sound(
	id: number,
	volume: number,
	pitch: number,
	jitter: number,
	minGap: number,
	eq: { number }?
): FeedbackConfig.Sound
	return { Id = `rbxassetid://{id}`, Volume = volume, Pitch = pitch, Jitter = jitter, MinGap = minGap, Eq = eq }
end

-- sem número na tela (o som é o feedback); o resto segue a regra "som + tremida + número"
local NONE: FeedbackConfig.Number = { Color = { 255, 255, 255 }, Format = "%d", Merge = 0, Hidden = true }

local kinds: { [string]: FeedbackConfig.Kind } = {
	-- você soltou a rajada (E / botão): whoosh seco; muda um pouco a cada uso
	BurstCast = {
		Sound = sound(72494780953596, 0.5, 1, 0.1, 0.15),
		Shake = { Camera = 0.04, Seconds = 0.1 },
		Number = NONE,
	},
	-- levou o empurrão da rajada de outro tornado (Knock)
	BurstHit = {
		Sound = sound(130787826878805, 0.55, 1, 0.1, 0.2),
		Shake = { Camera = 0.4, Seconds = 0.25 },
		Number = NONE,
	},
	-- você morreu: queda grave (sem jitter: é "símbolo")
	Death = {
		Sound = sound(113122527203802, 1, 1.3, 0, 1, { -6, 6, 4 }),
		Shake = { Camera = 0.5, Seconds = 0.4 },
		Number = NONE,
	},
	-- caixa de objetos: tique do giro, revelar, revelar raro/épico
	CrateTick = {
		Sound = sound(89299312656704, 0.17, 1, 0.08, 0.04),
		Shake = { Ui = 2, Seconds = 0.1 },
		Number = NONE,
	},
	CrateReveal = {
		Sound = sound(96125079837865, 0.64, 1, 0.06, 0.2, { 0, 0, -8 }),
		Shake = { Ui = 5, Seconds = 0.25 },
		Number = NONE,
	},
	CrateRare = {
		Sound = sound(125018156489437, 0.7, 1, 0, 0.5, { 0, -2, -7 }),
		Shake = { Ui = 8, Seconds = 0.35 },
		Number = NONE,
	},
	-- mudou de forma (novo tornado): maior que o EVOLVE comum
	FormChange = {
		Sound = sound(122708507662462, 0.92, 1, 0, 1, { -8, 10, 6 }),
		Shake = { Camera = 0.5, Seconds = 0.4 },
		Number = NONE,
	},
	-- aviso de "não dá" (toast de erro: COMING SOON, SOLD OUT, sem recurso)
	Denied = {
		Sound = sound(96142481531339, 0.75, 0.9, 0.04, 0.3, { 0, -4, -20 }),
		Shake = { Seconds = 0.1 },
		Number = NONE,
	},
	-- PULL (clique): sucção curta + micro estouro. Toca muito (0,6 s): grave-médio, tom e volume variam.
	-- Outros jogadores: o mesmo tipo com Target.Volume menor pela distância (quem chama calcula).
	PullTap = {
		Sound = sound(74419497359149, 0.27, 1, 0.1, 0.08),
		Shake = { Camera = 0.03, Seconds = 0.08 },
		Number = NONE,
	},
	-- PULL segurando: sucção que cresce (1,06 s). Feedback.play devolve o Sound: dar :Stop() ao soltar antes.
	PullCharge = {
		Sound = sound(118612587197831, 0.27, 1, 0.08, 0.3),
		Shake = { Seconds = 0.1 },
		Number = NONE,
	},
	-- PULL segurando, ao soltar: estouro maior (Pitch < 1 deixa mais grave com carga cheia, se quiser)
	PullRelease = {
		Sound = sound(116794863831520, 0.35, 1, 0.1, 0.2, { 0, 0, -4 }),
		Shake = { Camera = 0.2, Seconds = 0.2 },
		Number = NONE,
	},
	-- fim do Vortex Slam (a explosão genérica das skills não toca nele)
	VortexSlam = {
		Sound = sound(82992696989858, 0.61, 1, 0.03, 0.4, { -4, 4, 0 }),
		Shake = { Camera = 0.3, Seconds = 0.3 },
		Number = NONE,
	},
}

return table.freeze({
	Kinds = table.freeze(kinds),
	VolumeJitter = 0.1, -- sons com Jitter > 0 (repetitivos) também variam ±10% de volume a cada disparo
	MaxSounds = 8, -- teto de sons do Feedback tocando juntos (evita pilha de som)
	-- cheio: som de prioridade maior corta o menor mais antigo (Logic/SfxMix); fora da lista = 1
	Priority = table.freeze({
		Hover = 0,
		Click = 0,
		Smash = 0,
		Xp = 0,
		Evolve = 2,
		Rebirth = 2,
		Death = 2,
		FormChange = 2,
	}),
	-- num mesmo clique só um som: se um destes tocar junto, o Click fica mudo
	OverClick = table.freeze({ Open = true, Close = true, Equip = true, Reward = true, Denied = true }),
	SameClick = 0.05, -- s
	-- botão maior que isto nos dois eixos é fundo de janela/tela: sem Hover
	HoverMaxWidth = 260,
	HoverMaxHeight = 200,
})
