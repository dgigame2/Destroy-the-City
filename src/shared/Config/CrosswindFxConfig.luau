--!strict
-- Visual do Crosswind Collapse (Twin Vortex; client/City/CrosswindFx). Cada um dos dois funis da skill é UM dos dois
-- tornados do modelo Twin_Vortex (SpinModelConfig), isolado, com seu giro e vento. Sempre o Twin Vortex, qualquer que
-- seja a forma atual do jogador. Só aparência: dano, alcance, duração e recarga em Config/SkillConfig.

return table.freeze({
	Model = "Twin_Vortex",
	-- peças do modelo que formam cada funil (zona 1 = A, zona 2 = B). Debris (órbita do meio) não entra em nenhum
	Funnels = table.freeze({
		table.freeze({ Pieces = table.freeze({ "Outer", "Inner" }) }),
		table.freeze({ Pieces = table.freeze({ "Smoke" }) }),
	}),
	MinRadius = 0.3, -- unidades do modelo: raio mínimo do funil isolado (o Profile do modelo soma os dois funis)
	-- altura do funil = raio da zona x isto (o funil antigo de discos usava 2,2)
	Height = 2.2,
	-- fração das partículas de vento de cada funil (x Options.fxScale)
	Particles = 0.6,
	-- Options.fxScale() abaixo disto (Low): sem fitas/jatos de vento, só o corpo girando
	WindMinScale = 0.5,
	-- giro em voltas/s (o modelo gira as peças com o Speed delas; este é o giro do corpo)
	Spin = 1.1,
	-- cresce no início e perde opacidade bem no fim (frações da duração)
	FadeIn = 0.08,
	FadeOut = 0.035,
	ClosingStart = 2 / 3, -- coincide com a janela visual de retorno (sem calcular a posição da zona)
	MouthColor = table.freeze({ 168, 255, 237 }),
	CompressionLanes = 4,
	LowCompressionLanes = 2,
	CompressionSpeed = 4.5,
	CompressionTint = table.freeze({ 171, 186, 179 }),
	DustTexture = "rbxasset://textures/particles/smoke_main.dds",
	DustRate = 12,
	ImpactSeconds = 0.32,
	ImpactSegments = 11,
	LowImpactSegments = 7,
	ImpactTint = table.freeze({ 214, 255, 251 }),
	ImpactDebrisCount = 7,
	LowImpactDebrisCount = 4,
	MouthHeight = 0.9, -- fração da altura real da boca isolada, não da forma completa
	MouthSpan = 0.84,
	MouthArc = math.rad(22),
	MouthThickness = 0.055,
	MouthMinAlpha = 0.7, -- mantém os dois sinais mesmo no último quadro de contração
	GrowFrom = 0.3, -- tamanho ao nascer (fração do tamanho cheio)
	ReducedSpin = 0.4, -- giro x isto com GuiService.ReducedMotionEnabled (sem crescer/encolher)
})
