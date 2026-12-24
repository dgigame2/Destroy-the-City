--!strict
-- Janela de oferta de passe, escolha de jogador e loja GIFT (client/Ui/PassModal, Ui/GiftShop). Medidas de desenho (px).
return table.freeze({
	MaxScale = 1.6,
	HeaderH = 56,
	Backdrop = 0.45, -- transparência do fundo escuro atrás da janela
	Offer = table.freeze({
		W = 440,
		H = 400,
		WellY = 76,
		WellH = 164,
		Art = 136,
		TextY = 250,
		TextH = 60,
		ButtonY = 316,
		ButtonH = 54,
		GiftW = 140,
		Gap = 12,
	}),
	Pick = table.freeze({
		W = 440,
		H = 380,
		RowH = 60,
		RowGap = 6,
		Avatar = 44,
	}),
})
