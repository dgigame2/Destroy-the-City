--!strict
-- Visual da Vortex Slam (client/City/VortexSlamFx). Só aparência: alcance e dano em Config/SkillConfig.
-- Tamanhos em studs para uma zona de BaseRadius; o efeito cresce junto com o raio.

return table.freeze({
	LowDetail = 0.5, -- fração das peças no aparelho fraco (qualidade Low)

	-- sucção (enquanto a skill dura). BaseRadius = raio do puxão no nível 8
	Suction = table.freeze({
		BaseRadius = 38,
		LowRings = 3,
		GatherAt = 0.76,
		GatherPull = 0.30,
		Spin = 3, -- radianos por segundo
		Squeeze = 0.75, -- quanto cada rastro encolhe até ser engolido pelo centro
		FadeIn = 0.2, -- fração do ciclo para aparecer na borda
		FadeOut = 0.35, -- fração do ciclo para sumir no centro
		Turn = 2.1, -- radianos de giro a mais enquanto entra
		-- redemoinho (M_VortexSwirl, assets/blender/build_swirl.py) e fitas de vento (peça Wind do modelo). Width = x o raio do puxão;
		-- Height e Y (do chão) em studs; Phase em radianos
		Model = "Tornado",
		Rings = table.freeze({
			table.freeze({ Piece = "M_VortexSwirl", Width = 2.3, Height = 6, Y = 0.1, Phase = 0, Transparency = 0.28 }),
			table.freeze({ Piece = "Wind", Width = 1.25, Height = 9, Y = 2, Phase = 0.4, Transparency = 0.28 }),
			table.freeze({
				Piece = "M_VortexSwirl",
				Width = 1.5,
				Height = 4.8,
				Y = 0.3,
				Phase = 2.1,
				Transparency = 0.28,
			}),
			table.freeze({ Piece = "Wind", Width = 0.95, Height = 8, Y = 8, Phase = 2.5, Transparency = 0.28 }),
			table.freeze({ Piece = "Wind", Width = 1.55, Height = 7, Y = 4, Phase = 3.6, Transparency = 0.28 }),
			table.freeze({ Piece = "Wind", Width = 0.7, Height = 10, Y = 12, Phase = 5.1, Transparency = 0.28 }),
			table.freeze({ Piece = "Wind", Width = 1.9, Height = 5, Y = 1, Phase = 1.9, Transparency = 0.28 }),
		}),
		Boards = 8,
		Pass = 1.2, -- segundos da borda ao centro (rastros e destroços)
	}),

	-- batida e impacto (no fim). BaseRadius = raio do estouro no nível 8
	Slam = table.freeze({
		BaseRadius = 43,
		Expand = 0.35, -- base do voo dos destroços (segundos)
		DebrisFade = table.freeze({ 2, 3 }), -- também é quando tudo some
		Boards = 11,
		Rocks = 24,
		-- rajada: um anel só. Reach = x o raio do estouro
		Gust = table.freeze({
			Reach = 1.46, -- só visual: +50% além do dano (08/12)
			Mesh = "M_VortexWave", -- em ReplicatedStorage.Assets (assets/malhas.luau)
			Width = 2.34, -- largura da mesh = raio da rajada x isto (os fios passam um pouco do anel)
			ThinAtEdge = 0.45,
			Height = 0.1085, -- altura = largura x isto
			Spin = 2, -- radianos por segundo
			Fade = table.freeze({ 0.3, 1.1 }), -- começa a sumir / some na borda (também é o tempo da viagem)
		}),
	}),
})
