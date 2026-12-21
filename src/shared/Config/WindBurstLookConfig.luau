--!strict
-- Visual do Wind Burst (skill 1 do Breeze): menos neon, na cor dos efeitos ao redor do tornado Breeze.
-- Cores = SpinModelConfig.Breeze (Tint/Light) e GroundFxConfig.Breeze.Streak; pedido 13/12. Dano/alcance/recarga não passam por aqui.

return table.freeze({
	Leaves = 12,
	LowLeaves = 6,
	DebrisCadence = 0.1,
	LowDebrisCadence = 0.18,
	Ribbon = table.freeze({
		Color = { 168, 200, 197 }, -- Tint do vento do Breeze (132,165,164) clareado para ler contra o céu
		Material = "SmoothPlastic", -- antes Neon (brilhava)
		FrontColor = { 210, 231, 234 },
		FrontAlpha = 0.65,
		TailAlpha = 0.4,
		TailFadeAt = 0.75,
		TailFade = 0.58,
		Gap = 0.075,
		LowCount = 3,
	}),
	Trail = table.freeze({
		Count = 2,
		HalfHeight = 1.2,
		Color = { 214, 228, 225 }, -- entre Light (231,240,237) e Tint
		LightEmission = 0.2, -- antes 1
		StartTransparency = 0.62, -- antes 0.15
		Lifetime = 0.5, -- antes 0.55
	}),
	DustDash = table.freeze({
		LeanDegrees = 7,
		LeanSeconds = 0.10,
		TrailStartTransparency = 0.55,
		TrailAgedTransparency = 0.76,
		SmokeBack = 0.48,
		SmokeLift = 0.19,
		TrailRate = 57,
		LeadRate = 32,
		LowDensity = 0.64,
		RockCount = 8,
		LowRockCount = 4,
		RockLift = 0.13,
		RockBob = 0.28,
		KickCadence = 0.11,
		LowKickCadence = 0.18,
		PuffScale = 0.74,
		PuffLife = 0.66,
		ImpactPuff = 0.92,
		ImpactLife = 0.62,
		ImpactCount = 11,
		LowImpactCount = 5,
		ImpactSpread = 1.25,
		ImpactLift = 0.3,
	}),
})
