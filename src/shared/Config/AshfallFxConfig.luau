--!strict
-- Erupção de fumaça do Ashfall (client/City/SkillLooks, ashfallSmoke). Só aparência: dano, alcance, duração e recarga ficam em SkillConfig.
-- Tudo é ParticleEmitter com a textura de fumaça do engine. Tamanhos e velocidades marcados "xR" são múltiplos do raio da zona.
-- (As malhas M_Ash* / Ash_*_v3.glb ficam em Assets e no malhas.luau, sem uso: a bola de fumaça foi reprovada em 13/12.)

return table.freeze({
	-- mesmas cores mais escuras do Ash Twister (paleta do ashtwister.py: BLACK 14161A, SMOKE 2E3A3F): começa preta e clareia um pouco no fim da vida
	Color = table.freeze({ table.freeze({ 20, 22, 26 }), table.freeze({ 46, 58, 63 }) }),
	-- {fração da vida, transparência}
	Transparency = table.freeze({
		table.freeze({ 0, 1 }),
		table.freeze({ 0.12, 0.35 }),
		table.freeze({ 0.6, 0.5 }),
		table.freeze({ 1, 1 }),
	}),
	RotSpeed = 25, -- graus/s (±)
	-- explosão inicial em ondas: {atraso s, fração das partículas}
	Waves = table.freeze({ table.freeze({ 0, 0.4 }), table.freeze({ 0.15, 0.3 }), table.freeze({ 0.35, 0.3 }) }),
	-- explosão: nuvem para todos os lados, velocidade alta que freia (Drag) e a fumaça sobe e se espalha
	Cloud = table.freeze({
		Count = 120,
		Life = table.freeze({ 6, 8 }),
		SizeStart = 0.4, -- xR
		SizeEnd = 1.3,
		SpeedMin = 1.8, -- xR
		SpeedMax = 3.8,
		Drag = 1.5,
		Lift = 0.5, -- xR, aceleração para cima (a nuvem sobe)
	}),
	-- coluna central subindo forte (cogumelo/erupção)
	Column = table.freeze({
		Count = 70,
		Life = table.freeze({ 6, 8 }),
		SizeStart = 0.35,
		SizeEnd = 1.1,
		SpeedMin = 4,
		SpeedMax = 7.5,
		Drag = 1.1,
		Lift = 0.4,
		Spread = 16, -- graus
		Rate = 60, -- partículas/s extras durante Seconds
		Seconds = 0.7,
	}),
	-- onda rasteira pelo chão: jatos horizontais em volta
	Skirt = table.freeze({
		Holders = 12,
		PerHolder = 8,
		Life = table.freeze({ 4, 6 }),
		SizeStart = 0.4,
		SizeEnd = 1.2,
		SpeedMin = 3,
		SpeedMax = 5.5,
		Drag = 1.5,
		Lift = 0.2, -- xR, sobe devagar enquanto se espalha
		SpreadV = 12, -- graus (cima/baixo)
		SpreadH = 28, -- graus (lados)
		Height = 0.15, -- xR acima do chão
	}),
	-- fumaça que continua saindo depois da explosão, acompanha a zona e diminui até sumir
	Sustain = table.freeze({
		Rate = 24, -- partículas/s no centro (os pontos do disco, abaixo, somam mais); volume cheio até FullUntil
		FullUntil = 0.85, -- fração da duração com taxa cheia; só nos últimos 15% cai até 0
		Life = table.freeze({ 2.5, 3.5 }),
		SizeStart = 0.45, -- xR (era 0,25)
		SizeEnd = 1.4, -- (era 0,8)
		SpeedMin = 0.4,
		SpeedMax = 1.2,
		Drag = 1.2,
		Lift = 0.35,
	}),
	-- mini erupções durante o ataque (reusam os emissores da explosão com menos partículas)
	Pulse = table.freeze({
		Interval = 0.85, -- s entre sopros (varia ±15%)
		Until = 0.8, -- fração da duração em que ainda pulsa
		Cloud = 6, -- nuvem no centro
		Column = 4, -- coluna central
		PerHolder = 1, -- por jato da saia rasteira
		Spots = 4, -- quantos pontos do disco fazem mini erupção por sopro (posições re-sorteadas)
		PerSpot = 5, -- partículas por ponto
		Embers = 8,
		EmberChance = 0.5, -- chance de brasas em cada sopro (Medium+)
	}),
	-- pontos de emissão espalhados no disco do raio da zona (anéis interno, médio e externo); re-sorteados a cada sopro
	Spots = table.freeze({
		Rings = table.freeze({
			table.freeze({ 0.3, 3 }),
			table.freeze({ 0.6, 4 }),
			table.freeze({ 0.9, 5 }),
			table.freeze({ 1.2, 4 }), -- anel externo, além do raio de dano
		}), -- {fração do raio, pontos}
		MaxFrac = 1.45, -- teto da distância (xR) depois do sorteio
		Jitter = 0.15, -- xR de sorteio em volta da posição do anel
		Rate = 4.5, -- partículas/s por ponto
		Life = table.freeze({ 2.5, 3.5 }),
		SizeStart = 0.35, -- xR
		SizeEnd = 1.0,
		SpeedMin = 0.7,
		SpeedMax = 1.8,
		Spread = 60, -- graus; a peça olha para fora, então a deriva é radial,
		Drag = 1.2,
		Lift = 0.35,
	}),
	-- cinzas escuras que sobem e caem (Medium+)
	Embers = table.freeze({
		Count = 28,
		Life = table.freeze({ 2, 3 }),
		Size = 0.5, -- studs
		SpeedMin = 1.5,
		SpeedMax = 3.5,
		Drag = 0.8,
		Gravity = 6, -- studs/s²
		Color = table.freeze({ 40, 38, 36 }),
	}),
	-- poucas faíscas laranja fracas (Medium+)
	Sparks = table.freeze({
		Count = 10,
		Life = table.freeze({ 1, 1.6 }),
		Size = 0.35,
		SpeedMin = 2,
		SpeedMax = 4,
		Drag = 0.6,
		Gravity = 10,
		Color = table.freeze({ 255, 140, 50 }),
		LightEmission = 0.4,
	}),
	-- clarão curto no início (esfera translúcida que cresce e some)
	Flash = table.freeze({
		From = 0.3, -- xR
		To = 1.3,
		Seconds = 0.22,
		Transparency = 0.6,
		Color = table.freeze({ 255, 206, 150 }),
	}),
	Shake = table.freeze({ Amount = 1.2, Seconds = 0.7 }), -- só sem "reduzir movimento"
	LowScale = 0.5, -- fração das partículas no Low
	ReducedScale = 0.5, -- fração das partículas com "reduzir movimento" (explosão menor)
	CleanupSeconds = 7.5, -- depois de parar, apaga as peças de emissão (vida máxima das partículas + folga)
})
