--!strict
-- Iluminação do lobby: a mesma manhã ensolarada do Garden Village (MapConfig), para o lobby ter a vibe dos
-- mapas (diorama pastel, céu azul-claro, sombras macias e azuladas). Cores em RGB 0-255.

return table.freeze({
	ClockTime = 8.6,
	Brightness = 2.1,
	Ambient = { 92, 104, 148 },
	OutdoorAmbient = { 118, 130, 172 },
	SunColor = { 255, 226, 180 }, -- Lighting.ColorShift_Top
	EnvironmentDiffuseScale = 1,
	EnvironmentSpecularScale = 0.4,
	ShadowSoftness = 0.28,
	ExposureCompensation = -0.25, -- o chão claro da praça estourava em branco

	ColorCorrection = { Saturation = 0.36, Contrast = 0.2, Brightness = 0, TintColor = { 255, 246, 232 } },
	Bloom = { Intensity = 0.3, Size = 24, Threshold = 1.1 },
	Atmosphere = {
		Density = 0.26,
		Offset = 0.1,
		Color = { 200, 214, 240 },
		Decay = { 255, 206, 160 },
		Glare = 0.4,
		Haze = 1.8,
	},
	SunRays = { Intensity = 0.14, Spread = 0.7 },
	Clouds = { Cover = 0.62, Density = 0.6, Color = { 255, 255, 255 } },
})
