--!strict
-- INDEX: TORNADOES (caminho que rola para o lado), SKINS e OBJECTS.
-- SKINS e TITLES dividem o mesmo desenho (Shelf). Medidas em pixels de desenho (a janela multiplica por UIScale). Lógica em Logic/IndexLayout, testada em tests/UiLayout.spec.

return table.freeze({
	-- área útil de cada aba, fixa (a janela inteira escala)
	Width = 536,
	Height = 262,
	SelectAlpha = 0.84, -- fundo claro do escolhido
	CatalogShare = 0.49, -- parte da largura útil que é grade; o resto é detalhe
	Gap = 10, -- vão entre grade e detalhe
	-- 48 de desenho = 44 px reais em 854x394 (escala 0,91)
	Tiles = table.freeze({
		Tile = 48,
		Gap = 5,
		NavH = 48,
		IconPad = 8,
		Radius = 10,
		Ring = 2,
		Text = 11,
		Clean = 0.62, -- sem caixa: só a cor da raridade, com esta transparência
	}),
	-- painel do detalhe: Pad = borda, Bottom = borda + faixa 3D; Source = altura de "onde achar" (2 linhas)
	Detail = table.freeze({ Pad = 9, Bottom = 14, Art = 42, Text = 14, TextMin = 11, TextMax = 18, Source = 36 }),
	-- TORNADOES: fileira de formas sem caixa entre duas setas; embaixo de cada uma o rebirth que ela pede; no fim, a faixa
	-- com a forma tocada
	Path = table.freeze({
		ArrowW = 44,
		NodeW = 88,
		Gap = 2,
		Art = 72,
		ArtY = 58, -- centro do desenho
		LevelY = 112,
		RebirthY = 138,
		RowH = 156,
		Radius = 14,
		LockedFade = 0.55,
		Slide = 0.25, -- segundos até a forma escolhida ficar no meio
		InfoH = 92,
		InfoArt = 70,
		PrizeW = 78, -- até 4 por forma: skill, XP, Gears e caixa
		PrizeArt = 34,
	}),
	-- SKINS e TITLES (Ui/IndexShelf): colunas sem caixa e a faixa com nome, explicação e botão
	Shelf = table.freeze({
		InfoH = 72,
		Gap = 10,
		CellGap = 6,
		TextH = 46, -- nome + estado
		Radius = 14,
		ActionW = 180,
		ActionH = 52,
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
