--!strict
-- Janelas fora da SHOP (client/Ui/WindowFx). O resto dos tempos e cores vem do ShopFxConfig. Tempos em s, medidas em px.
return table.freeze({
	Poll = 0.2, -- de quanto em quanto tempo liga/desliga o movimento (só o que está na tela)
	Stagger = 0.035, -- entre um cartão e o próximo na entrada
	Cascade = 0.3, -- atraso máximo do último cartão
	From = 0.7, -- escala inicial do cartão
	Delay = 0.08, -- depois do cabeçalho
	Rest = 1.6, -- descanso a mais entre reflexos (vários cartões juntos)
	Turn = 5, -- graus que o ícone do cartão balança
	TurnTime = 1.8,
	Glints = 4, -- brilhos no cabeçalho
	GlintSize = 9,
	GlintTime = 0.6,
	Burst = 16, -- peças na festa de resgate/equipar (metade no tier Low)
})
