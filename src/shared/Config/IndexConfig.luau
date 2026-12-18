--!strict
-- INDEX > OBJECTS: catálogo 72% / detalhe persistente 28% (tela larga) ou lista + etapa de detalhe (celular estreito).
-- Medidas em pixels de desenho (a janela multiplica por UIScale). Lógica em Logic/IndexLayout, testada em tests/UiLayout.spec.

return table.freeze({
	NarrowViewport = 900, -- largura da tela (pontos) abaixo da qual o detalhe abre em etapa própria (celulares deitados)
	CatalogShare = 0.72, -- parte da largura útil que é catálogo; o resto é detalhe
	Gap = 10, -- vão entre catálogo e detalhe
	MinScale = 0.5, -- menor UIScale da janela (celular curto): alvo de toque 44 px reais = 88 de desenho
	MinRealText = 12, -- texto mínimo em pixels reais
	MinTarget = 44, -- alvo de toque mínimo em pixels reais
	Wide = table.freeze({ Columns = 3, TileH = 100, Gap = 6, Scroll = 10, ProgressH = 40 }),
	-- ProgressH: faixa fixa "COLLECTED n/N", fora da rolagem,
	Narrow = table.freeze({ RowH = 88, Gap = 8, Scroll = 10, BackH = 88, ProgressH = 56, Text = 19 }),
	-- Text: tamanho do Menu.label (x1,3 = 25 de desenho, 12,5 reais na escala 0,5),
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
})
