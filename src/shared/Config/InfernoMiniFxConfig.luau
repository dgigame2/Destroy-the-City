--!strict
-- Visual da Inferno Spiral (skill do Firenado; client/City/InfernoMiniFx). Só aparência: dano, alcance,
-- zigue-zague, rastro de dano e explosão continuam em Config/SkillConfig (bloco 7) e no servidor.

return table.freeze({
	-- mini tornado: o MESMO modelo do tornado do jogador na forma Firenado, em 85% do tamanho
	Mini = table.freeze({
		Model = "Firenado",
		Size = 0.85, -- fração da altura do tornado do jogador
		Particles = 0.6, -- fração das partículas/fitas (x qualidade do aparelho e Efeitos)
		Grow = 0.25, -- segundos para crescer ao sair
		StartScale = 0.3, -- tamanho ao nascer (fração do final)
	}),

	-- rastro no chão: peças do chão do Firenado (Config/GroundFxConfig.Firenado: cinza dos riscos e brasas)
	Trail = table.freeze({
		Every = 0.15, -- segundos entre cada punhado deixado para trás
		Seconds = 2.5, -- tempo até a cinza sumir
		Ash = 2, -- riscos de cinza por punhado (mínimo 1 mesmo no Low)
		AshLength = 0.45, -- comprimento do risco em raios de contato
		Spread = 0.6, -- espalha até isto x raio de contato em volta do centro
		Embers = 1, -- brasas por punhado (x qualidade; no Low pode ser 0)
		EmberSeconds = 1.2,
		EmberRise = 1.5, -- subida da brasa em raios de contato
	}),
})
