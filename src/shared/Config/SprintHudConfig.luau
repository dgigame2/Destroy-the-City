--!strict
-- Botão SPRINT do HUD (client/City/SprintButton). Medidas em px DESENHADOS (a tela real, sem UIScale).
return table.freeze({
	W = 150,
	H = 58, -- >= 48: alvo de toque; a face útil é H - 12 (borda e faixa de baixo), cabe SPRINT + ON/OFF em duas linhas
	TextGap = 9, -- px do centro da face até o centro de cada linha de texto
	Gap = 14, -- vão acima dos botões PULL/SKILL (mínimo 8)
	Edge = 6, -- vão até a borda direita
	Icon = 30,
	Switch = table.freeze({ W = 42, H = 22, Knob = 18 }),
	TextSize = 14,
	SubSize = 12, -- mínimo legível
	SlideTime = 0.14,
	-- cores: rosa/branco do interruptor ligado (referência do usuário), cinza desligado
	OnTrack = { 255, 92, 160 },
	OffTrack = { 70, 70, 80 },
	Knob = { 255, 255, 255 },
	Yellow = { 255, 228, 90 },
	Key = "TurboWind", -- chave interna do passe (nome visível: SPRINT)
	Attribute = "PerkSpeed", -- > 0 = ligado (servidor)
})
