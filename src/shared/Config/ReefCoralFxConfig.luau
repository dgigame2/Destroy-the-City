--!strict
-- Coral do Coral Crush (skill do Reefbreaker; desenho em client/City/ReefCoralFx, tempos em Logic/ReefCoral).
-- Referência: coral ramificado low-poly (galhos em "Y" rosa/vermelho, pontas mais claras) sobre rochas roxas,
-- com estrela-do-mar, cracas, tubos roxos e corais de disco. Feito só de Parts (sem malha para subir).
-- Distâncias em RAIOS DA ZONA (zone.R = Size 2.2 x raio do tornado). Final igual ao visual antigo (Look "Reef"):
-- coral central com ~1,8 R de altura (os CoralCluster antigos iam de 1,5 a 2,1 R) e base cobrindo o alcance (1 R).
-- Eixos locais: X = lado, Y = cima, +Z = frente (virada para quem soltou a skill).

local function v(x: number, y: number, z: number): { number }
	return table.freeze({ x, y, z })
end

-- Galhos de um coral de altura ~1 (antes da escala). Parent 0 = nasce no chão; At = onde nasce no pai (0..1, padrão 1).
-- Side = galho lateral (corais pequenos não têm). Z nos galhos dá volume: o recife lê bem de qualquer lado.
local TREE = table.freeze({
	table.freeze({ Parent = 0, Dir = v(0, 1, 0), Len = 0.36, Thick = 0.13 }), -- 1 tronco
	table.freeze({ Parent = 1, Dir = v(-0.5, 1, 0.08), Len = 0.3, Thick = 0.1 }), -- 2 braço esquerdo
	table.freeze({ Parent = 1, Dir = v(0.45, 1, -0.08), Len = 0.34, Thick = 0.1 }), -- 3 braço direito
	table.freeze({ Parent = 2, Dir = v(-0.2, 1, 0.35), Len = 0.22, Thick = 0.08 }), -- 4
	table.freeze({ Parent = 4, Dir = v(-0.6, 1, 0.2), Len = 0.15, Thick = 0.065 }), -- 5 ponta do Y
	table.freeze({ Parent = 4, Dir = v(0.4, 1, -0.35), Len = 0.14, Thick = 0.065 }), -- 6 ponta do Y
	table.freeze({ Parent = 3, Dir = v(0.25, 1, -0.35), Len = 0.22, Thick = 0.08 }), -- 7
	table.freeze({ Parent = 7, Dir = v(-0.4, 1, 0.3), Len = 0.14, Thick = 0.065 }), -- 8 ponta do Y
	table.freeze({ Parent = 7, Dir = v(0.6, 1, -0.2), Len = 0.15, Thick = 0.065 }), -- 9 ponta do Y
	table.freeze({ Parent = 2, At = 0.55, Dir = v(-0.55, 0.55, 0.9), Len = 0.17, Thick = 0.07, Side = true }), -- 10
	table.freeze({ Parent = 10, Dir = v(-0.5, 1, 0), Len = 0.12, Thick = 0.055, Side = true }), -- 11
	table.freeze({ Parent = 10, Dir = v(0.25, 1, 0), Len = 0.1, Thick = 0.055, Side = true }), -- 12
	table.freeze({ Parent = 3, At = 0.4, Dir = v(0.55, 0.5, -0.9), Len = 0.15, Thick = 0.065, Side = true }), -- 13
	table.freeze({ Parent = 13, Dir = v(0.2, 1, 0), Len = 0.12, Thick = 0.055, Side = true }), -- 14
})

return table.freeze({
	Floor = table.freeze({ Delay = 0.11, LiftTime = 0.18, EndTime = 0.27, Count = 7, LowCount = 4 }),
	Impact = table.freeze({
		Size = 0.14,
		Height = 0.4,
		Spread = 0.27,
		Lifetime = 0.33,
		RippleTime = 0.39,
		RippleSegments = 13,
		LowSegments = 8,
		KitCount = 9,
		LowKitCount = 5,
	}),
	Tree = TREE,
	-- corais: posição (R), Scale = altura (R), Yaw (rad), Mirror = espelha X, Delay (s) depois do central,
	-- Optional = some na qualidade baixa
	Corals = table.freeze({
		table.freeze({ At = v(0, 0, -0.05), Scale = 1.8, Yaw = 0, Mirror = false, Delay = 0, Full = true }),
		table.freeze({ At = v(-0.62, 0, 0.12), Scale = 1.05, Yaw = 1.1, Mirror = true, Delay = 0.12 }),
		table.freeze({ At = v(0.66, 0, 0.18), Scale = 1.0, Yaw = -1.0, Mirror = false, Delay = 0.18 }),
		table.freeze({ At = v(0.38, 0, -0.5), Scale = 0.85, Yaw = 2.0, Mirror = true, Delay = 0.26, Optional = true }),
		table.freeze({
			At = v(-0.36, 0, -0.55),
			Scale = 0.75,
			Yaw = -2.2,
			Mirror = false,
			Delay = 0.3,
			Optional = true,
		}),
	}),
	-- rochas roxas: centro (R), tamanho (R), giro (graus); Cap = bloco menor por cima (facetas)
	Rocks = table.freeze({
		table.freeze({ At = v(-0.45, 0, 0.45), Size = v(0.48, 0.46, 0.42), Rot = v(4, 25, -3), Cap = true }),
		table.freeze({ At = v(0.1, 0, 0.55), Size = v(0.52, 0.42, 0.4), Rot = v(-3, -15, 3), Cap = true }),
		table.freeze({ At = v(0.42, 0, 0.12), Size = v(0.46, 0.62, 0.44), Rot = v(3, 40, 4), Cap = true }),
		table.freeze({ At = v(-0.2, 0, 0.08), Size = v(0.42, 0.52, 0.38), Rot = v(-4, 10, -5), Cap = false }),
		table.freeze({ At = v(0.62, 0, 0.55), Size = v(0.3, 0.28, 0.3), Rot = v(3, 60, -3), Cap = false }),
		table.freeze({ At = v(-0.72, 0, 0.35), Size = v(0.28, 0.26, 0.28), Rot = v(-3, -30, 3), Cap = false }),
		table.freeze({ At = v(0.0, 0, -0.35), Size = v(0.6, 0.3, 0.4), Rot = v(0, 15, 0), Cap = false }),
	}),
	-- detalhes (R): estrela-do-mar, cracas, tubos e corais de disco
	Star = table.freeze({ At = v(-0.42, 0.36, 0.68), Size = 0.15, Tilt = 60 }),
	Barnacles = table.freeze({ v(0.02, 0.3, 0.76), v(0.14, 0.26, 0.76), v(0.38, 0.5, 0.35), v(0.5, 0.46, 0.33) }),
	BarnacleSize = 0.05,
	Tubes = table.freeze({ -- base (R), altura (R)
		table.freeze({ At = v(0.4, 0.15, 0.72), H = 0.34 }),
		table.freeze({ At = v(0.48, 0.12, 0.7), H = 0.24 }),
		table.freeze({ At = v(0.33, 0.1, 0.78), H = 0.18 }),
		table.freeze({ At = v(0.53, 0.1, 0.62), H = 0.16 }),
	}),
	TubeWidth = 0.075,
	Discs = table.freeze({ -- topo do disco (R), raio (R)
		table.freeze({ At = v(-0.78, 0.5, 0.15), R = 0.13 }),
		table.freeze({ At = v(-0.88, 0.36, 0.22), R = 0.1 }),
		table.freeze({ At = v(0.74, 0.3, 0.45), R = 0.1 }),
	}),

	-- cores (RGB): galho escurece na base e clareia nas pontas
	Colors = table.freeze({
		Base = v(222, 36, 72),
		Mid = v(250, 70, 88),
		Tip = v(255, 150, 138),
		Rock = v(112, 72, 150),
		RockDark = v(90, 58, 128),
		Star = v(255, 106, 44),
		Barnacle = v(226, 190, 168),
		Tube = v(178, 44, 196),
		TubeInside = v(92, 18, 110),
		Disc = v(206, 66, 108),
	}),

	-- tempos (s) dentro dos 1,5 s da skill: rochas emergem, tronco brota, galhos crescem do tronco para as pontas
	Rocks0 = 0,
	RockTime = 0.3,
	RockStagger = 0.035,
	Trunk0 = 0.1,
	SegmentTime = 0.24,
	ChildAt = 0.75, -- o filho começa quando o pai chega nesta fração
	Details0 = 0.75,
	DetailTime = 0.25,
	DetailStagger = 0.03,
	Overshoot = 1.3, -- "back" leve no fim de cada pedaço
	-- fim: afunda um pouco e some
	SinkTime = 0.45,
	SinkDepth = 0.2, -- R
	-- abaixo disso (Options.fxScale) somem os corais Optional e os detalhes
	LowFx = 0.5,
})
