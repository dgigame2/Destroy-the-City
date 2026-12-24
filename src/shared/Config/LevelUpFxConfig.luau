--!strict
-- Animação de subir de nível (client/City/LevelUpFx + TornadoClient.updateLevel): contrai e puxa, cresce com onda e estouro.
-- A contração dura TornadoConfig.Evolve (Seconds ou FormSeconds) x ChangeAt: 0,45 s no nível comum, 0,9 s na forma nova.
-- Tamanhos e velocidades em múltiplos do raio. Partículas já contam o corte do aparelho (Low = metade) e do slider EFFECTS.
-- Forms: visual do estouro de cada forma. Texture = chave de ElementFxConfig.Textures; Rise = raios/s² para cima
-- (negativo cai); Glow = LightEmission.

export type Look = { Texture: string, Color: { number }, Tip: { number }, Rise: number, Glow: number }
export type Strength = {
	Squeeze: number, -- escala no fim da contração
	Overshoot: number, -- quanto passa do tamanho novo antes de assentar
	Pull: number, -- partículas puxadas
	Burst: number, -- partículas do estouro
	Dust: number, -- poeira rasteira da onda
	Waves: number, -- ondas no chão
	Reach: number, -- até onde a onda vai (raios)
	Zoom: number, -- fração da distância da câmera
	Shake: number, -- multiplica o tremor do Feedback "Evolve"
}

local function look(texture: string, color: { number }, tip: { number }, rise: number, glow: number): Look
	return table.freeze({ Texture = texture, Color = color, Tip = tip, Rise = rise, Glow = glow })
end

local forms: { [string]: Look } = {
	Breeze = look("Sparkle", { 190, 230, 255 }, { 255, 255, 255 }, 0.5, 0.6),
	["Dust Devil"] = look("Smoke", { 226, 172, 108 }, { 255, 226, 170 }, 0.6, 0.1),
	Tornado = look("Smoke", { 150, 176, 206 }, { 235, 244, 255 }, 1, 0.2),
	Supertornado = look("Sparks", { 255, 236, 120 }, { 150, 170, 255 }, 0, 1),
	Hurricane = look("Sparkle", { 90, 150, 255 }, { 220, 240, 255 }, -2, 0.7),
	Typhoon = look("Sparkle", { 64, 226, 235 }, { 235, 255, 255 }, -2, 0.7),
	Firenado = look("Fire", { 255, 130, 40 }, { 255, 225, 110 }, 2, 1),
	["Void Storm"] = look("Sparkle", { 170, 84, 255 }, { 240, 200, 255 }, 0.5, 1),
	["Ash Twister"] = look("Smoke", { 120, 122, 126 }, { 255, 150, 80 }, 1.5, 0.15),
	Maelstrom = look("Sparkle", { 50, 150, 235 }, { 200, 240, 255 }, -2, 0.7),
	Reefbreaker = look("Sparkle", { 48, 214, 176 }, { 255, 140, 130 }, -1.5, 0.8),
	["Twin Vortex"] = look("Smoke", { 130, 200, 255 }, { 255, 160, 90 }, 0.8, 0.3),
	["Obsidian Fang"] = look("Sparks", { 190, 90, 255 }, { 255, 120, 200 }, -1, 1),
	["Magma Titan"] = look("Fire", { 255, 90, 20 }, { 255, 210, 80 }, 2.2, 1),
}

return table.freeze({
	Grow = 0.55, -- segundos do crescimento (depois da contração)
	Attack = 0.18, -- fração do Grow em que o zoom chega ao máximo
	Level = table.freeze({
		Squeeze = 0.72,
		Overshoot = 2.2,
		Pull = 14,
		Burst = 12,
		Dust = 10,
		Waves = 1,
		Reach = 2.6,
		Zoom = 0.07,
		Shake = 1,
	}) :: Strength,
	Form = table.freeze({
		Squeeze = 0.5,
		Overshoot = 3,
		Pull = 28,
		Burst = 32,
		Dust = 18,
		Waves = 2,
		Reach = 4,
		Zoom = 0.14,
		Shake = 1.7,
	}) :: Strength,
	Others = 0.5, -- partículas no tornado dos outros
	Glow = 0.35, -- transparência do brilho no fim da contração
	Flash = 0.35, -- segundos do clarão branco no nível comum (forma nova: TornadoConfig.Evolve.Flash)
	WaveGap = 0.14, -- segundos entre a 1ª e a 2ª onda
	WaveWidth = 0.4, -- largura da onda no começo (raios); afina até sumir
	ChargePitch = 2, -- o som da contração sobe até isto
	Text = table.freeze({
		Seconds = 1.1, -- tempo na tela; a carta NEW LEVEL! (forma nova) só entra depois
		Pop = 0.28,
		Fade = 0.25,
		HeightShare = 0.11, -- altura das letras: fração da altura da tela...
		WidthShare = 0.13, -- ...sem passar desta fração da largura (celular em pé)
		Max = 80,
		Form = 1.2, -- forma nova: letras maiores
		Sub = 0.55, -- 2ª linha ("LV 5" ou o nome da forma)
		Gap = 6, -- px abaixo da barra de XP / EVOLVE / banner do tutorial
		Lowest = 0.5, -- nunca desce além desta fração da tela
		Color = table.freeze({ 255, 228, 90 }),
	}),
	Forms = table.freeze(forms),
})
