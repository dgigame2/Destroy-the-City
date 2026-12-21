--!strict
-- Ashfall presentation only. R is authoritative skill-zone radius.
return table.freeze({
	Count = { Low = 44, Medium = 72, High = 100 },
	ReducedCount = 36,
	Debris = { Low = 4, Medium = 7, High = 10 },
	Color = {
		Color3.fromRGB(177, 185, 196),
		Color3.fromRGB(222, 227, 234),
		Color3.fromRGB(246, 249, 253),
	},
	Gusts = { Low = 6, Medium = 9, High = 13 },
	GustHi = Color3.fromRGB(241, 245, 250),
	GustMid = Color3.fromRGB(202, 213, 224),
	StoneColor = Color3.fromRGB(112, 122, 136),
	Range = {
		Segments = 38,
		LowSegments = 24,
		Width = 0.021,
		MinWidth = 1.15,
		Color = Color3.fromRGB(174, 186, 204),
		Opacity = 0.84,
	},
	MaxViewDistance = 630,
	MinOpacity = 0.91,
	FloorOffset = 0.02,
	Height = { 0.55, 0.74 },
	FallPeriod = { 0.83, 1.27 },
	Tilt = 0.29,
	FadeOut = 0.42,
})
