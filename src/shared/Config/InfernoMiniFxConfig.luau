--!strict
-- Visual da Inferno Spiral (skill do Firenado; client/City/InfernoMiniFx). Só aparência: dano, alcance,
-- zigue-zague, rastro de dano e explosão continuam em Config/SkillConfig (bloco 7) e no servidor.

return table.freeze({
	-- mini tornado: o MESMO modelo do tornado do jogador na forma Firenado, em 85% do tamanho
	Mini = table.freeze({
		Model = "Firenado",
		Size = 0.85, -- fração da altura do tornado do jogador
		Mouth = 0.78,
		Lean = 9,
		SmokeTransparency = 0.60,
		Particles = 0.48, -- fração das partículas/fitas (x qualidade do aparelho e Efeitos)
		Grow = 0.25, -- segundos para crescer ao sair
		StartScale = 0.3, -- tamanho ao nascer (fração do final)
	}),

	-- rastro no chão: peças do chão do Firenado (Config/GroundFxConfig.Firenado: cinza dos riscos e brasas)
	Trail = table.freeze({
		Every = 0.15, -- segundos entre cada punhado deixado para trás
		Seconds = 3, -- tempo até a cinza sumir
		Ash = 2, -- riscos de cinza por punhado (mínimo 1 mesmo no Low)
		AshLength = 0.45, -- comprimento do risco em raios de contato
		Spread = 0.6, -- espalha até isto x raio de contato em volta do centro
		-- 20/12: partículas com sprite próprio no lugar dos cubinhos; fitas de fogo/fumaça atrás do mini
		Flames = 6,
		FlameLife = 1.1,
		Smoke = 2,
		SmokeLife = 1.6,
		Embers = 5,
		RibbonSeconds = 0.7,
		EmberSeconds = 1.2,
		EmberRise = 1.6, -- subida da brasa em raios de contato
	}),
	Impact = table.freeze({
		-- burst em camadas de partículas texturizadas (20/12): faíscas sugadas -> flash -> fogo -> fumaça -> brasas,
		-- faíscas esticadas e onda de poeira; rachaduras em zigue-zague
		-- sprites próprios (assets/vfx/build_burst_textures.py); a cor vem do emissor
		Textures = table.freeze({
			Fire = "rbxassetid://80646530766750",
			Smoke = "rbxassetid://126835890716415",
			Spark = "rbxassetid://118200889572183",
			Flash = "rbxassetid://99902475657290",
		}),
		Anticipation = 0.09,
		FireCount = 22,
		SmokeCount = 16,
		EmberCount = 30,
		Streaks = 20,
		DustRing = 30,
		LowShare = 0.4, -- fração das partículas na qualidade baixa
		Debris = 18,
		LowDebris = 6,
		Core = Color3.fromRGB(255, 244, 205),
		Smoke = Color3.fromRGB(70, 30, 28),
		Cracks = 9,
		CrackSeconds = 1.2,
		EmberSeconds = 0.45,
		DebrisDelay = 0.06,
		Char = Color3.fromRGB(46, 33, 37),
		Heat = Color3.fromRGB(255, 98, 18),
		HotTip = Color3.fromRGB(255, 172, 52),
	}),
})
