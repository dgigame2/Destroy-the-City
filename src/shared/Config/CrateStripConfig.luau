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
		WideH = 34,
		CompactH = 44,
		CompactMinH = 30,
		SwitchW = 42,
		SwitchH = 22,
		KnobSize = 18,
		TextSize = 14,
		SubSize = 12,
	}),
	Hide = table.freeze({ W = 96, H = 44, Margin = 12 }), -- botão HIDE no canto de cima à direita da abertura
	OnTrack = { 255, 92, 160 },
	OffTrack = { 70, 70, 80 },
	Knob = { 255, 255, 255 },
	Yellow = { 255, 228, 90 },
})
