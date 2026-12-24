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
	-- SKINS: prévia à esquerda (setas dos lados); à direita opções em 2 colunas, estado e botão embaixo
	Skins = table.freeze({
		Arrow = 48,
		Edge = 8, -- borda da prévia
		PreviewSide = 110, -- modelo (painel de 166 menos as 2 linhas)
		Line = 28, -- linha do nome (em cima) e do aviso (embaixo)
		Cols = 2,
		OptionH = 48,
		Gap = 4,
		OptionIcon = 34,
		ActionH = 48,
		StateH = 18, -- linha de estado logo acima do botão
		ScrollBar = 10, -- largura reservada à barra de rolagem das listas (SKINS e TITLES)
	}),
	-- TITLES (aba COSMETICS): cartões em 2 colunas; botão EQUIP/UNEQUIP embaixo
	Titles = table.freeze({ Cols = 2, CellH = 60, Gap = 6, ActionH = 48, StateH = 22, NameSize = 15, HowSize = 10 }),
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
	Select = table.freeze({ 255, 255, 255 }), -- contorno claro da seleção
	Equipped = table.freeze({ 255, 228, 90 }), -- contorno de quem está equipado (janela OBJECTS)
})
