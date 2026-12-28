--!strict
-- Botão SPRINT do HUD (client/City/SprintButton). Medidas em px DESENHADOS (a tela real, sem UIScale).
return table.freeze({
	W = 170,
	H = 52, -- >= 48: alvo de toque; uma linha só
	Gap = 14, -- vão acima dos botões PULL/SKILL (mínimo 8)
	Edge = 6, -- vão até a borda direita enquanto SKILL/PULL não existem; depois segue a borda deles
	Icon = 38,
	Switch = table.freeze({ W = 42, H = 22, Knob = 18 }),
	TextSize = 16,
	SlideTime = 0.14,
	-- SPRINT grátis: o botão mostra o tempo e uma barra que esvazia (vermelha em LowSeconds)
	Trial = table.freeze({ W = 180, H = 64, Bar = 14, Text = 28 }),
	LowSeconds = 60,
	-- celular: menor que SKILL/PULL (26/12); troca só estas medidas
	Touch = table.freeze({
		W = 104, -- a largura do PULL, que fica embaixo (28/12); ligado/desligado pela cor, sem interruptor
		H = 44,
		Gap = 6,
		Trial = table.freeze({ W = 104, H = 54, Bar = 11, Text = 20 }),
		Icon = 28,
		Switch = table.freeze({ W = 0, H = 18, Knob = 14 }),
		TextSize = 14,
	}),
	-- interruptor: verde ligado, escuro desligado; tênis apagado quando desligado
	OnTrack = { 63, 159, 137 },
	OffTrack = { 20, 26, 46 },
	OffIcon = { 165, 170, 190 },
	Knob = { 255, 255, 255 },
	Key = "TurboWind", -- chave interna do passe (nome visível: SPRINT)
	Attribute = "PerkSpeed", -- > 0 = ligado (servidor)
})
