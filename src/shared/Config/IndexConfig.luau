--!strict
-- INDEX > FORMS, SKINS e OBJECTS: grade à esquerda e detalhe inteiro à direita, sem rolagem em nenhuma tela.
-- Medidas em pixels de desenho (a janela multiplica por UIScale). Lógica em Logic/IndexLayout, testada em tests/UiLayout.spec.

return table.freeze({
	CatalogShare = 0.49, -- parte da largura útil que é grade; o resto é detalhe
	Gap = 10, -- vão entre grade e detalhe
	-- 48 de desenho = 44 px reais em 854x394 (escala 0,91)
	Tiles = table.freeze({ Tile = 48, Gap = 4, NavH = 48, IconPad = 14, Radius = 10, Ring = 3, Text = 11 }),
	-- painel do detalhe: Pad = borda, Bottom = borda + faixa 3D; Source = altura de "onde achar" (2 linhas)
	Detail = table.freeze({ Pad = 9, Bottom = 14, Art = 42, Text = 14, TextMin = 11, TextMax = 18, Source = 36 }),
	-- detalhe da forma: vitrine (HeroW) com nível e estado embaixo; à direita 4 linhas de stat e o bloco da skill
	Forms = table.freeze({
		MaxH = 240, -- painel mais alto que isso: o conjunto fica centrado
		HeroW = 124,
		BadgeH = 24,
		LevelH = 34,
		Gap = 8, -- vão entre a vitrine e os stats
		IconPad = 10, -- ícone nas células da grade
		Text = 11,
		BarText = 10,
		ValueW = 42,
		BarPad = 9, -- do canto da cápsula até o texto
		BarH = 25,
		SkillH = 44,
		SkillGap = 4,
		SkillIcon = 30,
		SkillText = 17,
		BarColors = table.freeze({
			table.freeze({ 255, 84, 84 }), -- HP
			table.freeze({ 255, 160, 40 }), -- dano
			table.freeze({ 100, 220, 70 }), -- velocidade
			table.freeze({ 200, 90, 255 }), -- tamanho
		}),
	}),
	-- COSMETICS: coluna SKINS/TITLES, detalhe (com o botão embaixo) e grade de cartões com a altura toda.
	-- Rail + Gap + Detail + Gap + lista = 536. Menor altura de painel = 166.
	Cosmetics = table.freeze({
		Rail = 92,
		Gap = 8,
		Detail = 204,
		ActionH = 48,
		Arrow = 48,
		Edge = 6, -- borda da prévia até a seta
		Line = 14, -- margem do modelo em cima (linha do nome); embaixo são 28
		PreviewSide = 72, -- arte 2D / Paintball na prévia (painel de 114 menos as linhas)
		Cols = 2,
		CardGap = 6,
		Pad = 3, -- folga na lista para o contorno e o crescimento no mouse não cortarem
		ScrollBar = 8,
		SkinRows = 2, -- linhas visíveis (mais que isso rola)
		SkinMaxH = 124,
		TitleRows = 3,
		TitleMaxH = 76,
		Lock = 18,
	}),
	Rarity = table.freeze({
		Common = "gray",
		Uncommon = "green",
		Rare = "cyan",
		Epic = "purple",
		Legendary = "orange",
		Mythic = "pink",
		Event = "red",
		Exclusive = "gold",
	}),
	Silhouette = table.freeze({ 8, 10, 24 }), -- tinta do ícone de objeto ainda não achado
	MissingShade = 0.5, -- janela OBJECTS: escurece o cartão do objeto ainda não achado (0 = preto, 1 = nada)
	Select = table.freeze({ 255, 255, 255 }), -- contorno claro da seleção
	Equipped = table.freeze({ 255, 228, 90 }), -- contorno de quem está equipado (janela OBJECTS)
})
