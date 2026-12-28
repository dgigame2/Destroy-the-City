--!strict
-- Faixa de caixas no HUD (client/City/CrateStrip) e interruptor AUTO OPEN / HIDE (WindClient). Medidas em px.
return table.freeze({
	Slots = 4, -- últimos objetos ganhos
	Icon = 40,
	Gap = 6,
	CaptionH = 16,
	CaptionSize = 13,
	AboveGap = 8, -- vão até o botão SPRINT (mínimo 8)
	Linger = 8, -- s que a faixa fica depois da última abertura (AUTO desligado)
	SlideTime = 0.18,
	HighlightFrom = 3, -- raridade (tier) a partir da qual o item novo ganha destaque
	Tier = table.freeze({
		Common = 1,
		Uncommon = 1,
		Rare = 2,
		Epic = 3,
		Legendary = 4,
		Mythic = 5,
		Event = 4,
		Exclusive = 4,
	}),
	Auto = table.freeze({
		Key = "AutoCrate", -- chave do passe
		Attribute = "AutoCrate", -- id da caixa ligada (servidor); nil = desligado
		WideH = 44, -- a face útil é H - 12: com 34 o texto passava da borda
		CompactH = 44,
		CompactMinH = 38,
		RowW = 120, -- celular sem faixa livre: largura do AUTO na linha do BUY
		SwitchW = 42,
		SwitchH = 22,
		KnobSize = 18,
		TextSize = 14,
		SubSize = 12,
		Hold = 1.2, -- s que o resultado fica na tela no AUTO OPEN contínuo, até a próxima abertura
	}),
	Backdrop = table.freeze({ Pads = { 8, 3 }, Transparency = { 0.8, 0.45 }, Radius = 10 }), -- fundo escuro atrás da faixa
	Hide = table.freeze({ W = 220, H = 56, CompactW = 170, CompactH = 40, Gap = 8 }), -- botão HIDE da abertura: na faixa do NEXT/BUY AGAIN, logo acima dela
	OnTrack = { 255, 92, 160 },
	OffTrack = { 70, 70, 80 },
	Knob = { 255, 255, 255 },
	Yellow = { 255, 228, 90 },
})
