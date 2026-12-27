--!strict
-- Botão SPRINT do HUD (client/City/SprintButton). Medidas em px DESENHADOS (a tela real, sem UIScale).
return table.freeze({
	W = 170,
	H = 52, -- >= 48: alvo de toque; uma linha só
	Gap = 14, -- vão acima dos botões PULL/SKILL (mínimo 8)
	Edge = 6, -- vão até a borda direita
	Icon = 38,
	Switch = table.freeze({ W = 42, H = 22, Knob = 18 }),
	TextSize = 16,
	SlideTime = 0.14,
	-- interruptor: verde ligado, escuro desligado; tênis apagado quando desligado
	OnTrack = { 76, 216, 60 },
	OffTrack = { 20, 26, 46 },
	OffIcon = { 165, 170, 190 },
	Knob = { 255, 255, 255 },
	Key = "TurboWind", -- chave interna do passe (nome visível: SPRINT)
	Attribute = "PerkSpeed", -- > 0 = ligado (servidor)
})
