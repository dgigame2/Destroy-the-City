--!strict
-- Visual do Wind Burst (skill 1 do Breeze): menos neon, na cor dos efeitos ao redor do tornado Breeze.
-- Cores = SpinModelConfig.Breeze (Tint/Light) e GroundFxConfig.Breeze.Streak; pedido 13/12. Dano/alcance/recarga não passam por aqui.

return table.freeze({
	Ribbon = table.freeze({
		Color = { 168, 200, 197 }, -- Tint do vento do Breeze (132,165,164) clareado para ler contra o céu
		Material = "SmoothPlastic", -- antes Neon (brilhava)
		BaseAlpha = 0.5, -- opacidade da fita no auge (antes 0.72 a 0.97)
		RandAlpha = 0.2, -- soma aleatória por fita
	}),
	Trail = table.freeze({
		Color = { 214, 228, 225 }, -- entre Light (231,240,237) e Tint
		LightEmission = 0.2, -- antes 1
		StartTransparency = 0.45, -- antes 0.15
		Lifetime = 0.5, -- antes 0.55
	}),
})
