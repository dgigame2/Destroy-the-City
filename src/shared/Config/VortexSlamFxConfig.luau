--!strict
-- Visual da Vortex Slam (client/City/VortexSlamFx). Só aparência: alcance e dano em Config/SkillConfig.
-- Tamanhos em studs para uma zona de BaseRadius; o efeito cresce junto com o raio.

return table.freeze({
	LowDetail = 0.5, -- fração das peças no aparelho fraco (qualidade Low)

	-- sucção (enquanto a skill dura). BaseRadius = raio do puxão no nível 8
	Suction = table.freeze({
		BaseRadius = 38,
		Spin = 3, -- radianos por segundo
		Squeeze = 0.75, -- quanto cada rastro encolhe até ser engolido pelo centro
		FadeIn = 0.2, -- fração do ciclo para aparecer na borda
		FadeOut = 0.35, -- fração do ciclo para sumir no centro
		Turn = 2.1, -- radianos de giro a mais enquanto entra
		-- rastros no chão: peças do modelo achatadas. Width = x o raio do puxão, Phase em radianos
		Model = "Tornado",
		Rings = table.freeze({
			table.freeze({ Piece = "Outer", Width = 2, Phase = 0, Transparency = 0.2 }),
			table.freeze({ Piece = "Inner", Width = 1.45, Phase = 2.1, Transparency = 0.2 }),
			table.freeze({ Piece = "Wind", Width = 1.7, Phase = 4, Transparency = 0.15 }),
			table.freeze({ Piece = "Wind", Width = 2, Phase = 1.2, Transparency = 0.15 }),
		}),
		Boards = 8,
		Rocks = 16,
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
			Mesh = "M_VortexGust", -- em ReplicatedStorage.Assets (assets/malhas.luau)
			Width = 2.16, -- largura da mesh = raio da rajada x isto (os fios passam um pouco do anel)
			Height = 0.049, -- altura = largura x isto
			Spin = 2, -- radianos por segundo
			Fade = table.freeze({ 0.3, 1.1 }), -- começa a sumir / some na borda (também é o tempo da viagem)
		}),
	}),
})
