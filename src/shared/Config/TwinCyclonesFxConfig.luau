--!strict
-- Visual dos Twin Cyclones (client/City/TwinCyclonesFx). Só aparência: dano e órbita em Config/SkillConfig.

return table.freeze({
	-- mini tornados: o MESMO modelo do tornado do jogador (nível 12), em 70% do tamanho
	Mini = table.freeze({ Model = "Supertornado", Size = 0.7, Particles = 0.6 }),

	Detach = 0.6, -- segundos para os ciclones saírem do tornado até a órbita
	DetachScale = 0.3, -- tamanho do ciclone quando nasce (fração do final)

	-- trilha da órbita no chão: fitas claras do funil, na distância da órbita
	Path = table.freeze({
		Model = "Tornado",
		Piece = "Wind",
		Width = 1.1, -- diâmetro da trilha = 2 x distância da órbita x isto
		Height = 2, -- studs
		Transparency = 0.25,
		Spin = 1.4, -- radianos por segundo, no sentido da órbita
		FadeIn = 0.4,
		FadeOut = 0.6,
	}),

	-- estouro de vento num dos ciclones: alterna entre os dois, o outro segue
	Burst = table.freeze({
		At = table.freeze({ 0.3, 0.62 }), -- fração da duração
		Seconds = 0.55,
		Width = 2.4, -- x o raio da zona
		Boards = 7,
		Fly = 1.5, -- x o raio da zona
	}),
})
