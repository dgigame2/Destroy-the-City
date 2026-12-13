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
	-- nasce crescendo e some encolhendo, em fração da duração da skill (0..1)
	FadeIn = 0.12,
	FadeOut = 0.15,
	GrowFrom = 0.3, -- tamanho ao nascer/sumir (fração do final)
	ReducedSpin = 0.4, -- giro x isto com GuiService.ReducedMotionEnabled (sem crescer/encolher)
})
