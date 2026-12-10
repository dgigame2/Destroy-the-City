--!strict
-- Tutorial do core loop (destrua -> encha a barra -> EVOLVE) e dica de "parado". Textos e números do TutorialClient.
-- A lógica dos passos está em Logic/Tutorial.luau (pura, testada).

return table.freeze({
	-- um passo por vez, texto curto (<= 4 palavras) e grande
	Text = table.freeze({
		Destroy = "DESTROY A BUILDING!",
		Fill = "FILL THE XP BAR!",
		Evolve = "TAP EVOLVE!",
		Recap = "GREAT! DESTROY, FILL, EVOLVE!",
		Unlocked = "NEW BUTTONS UNLOCKED!",
		HintOrb = "GRAB A WIND ORB!",
		HintBuilding = "DESTROY A BUILDING!",
	}),
	-- dica quando parado: segundos sem mover nem destruir, e até que nível ela aparece
	StillSeconds = 8,
	HintMaxLevel = 3,
	-- nesta distância (studs) uma orb ganha da construção mais perto (orb é XP mais rápido)
	OrbPreferRatio = 0.6,
	-- depois do 1º EVOLVE: o resumo fica tanto tempo e as UIs voltam uma a uma (segundos desde o fim do resumo)
	RecapSeconds = 3.5,
	-- o que some no tutorial e volta nesta ordem: Gui = ScreenGui na PlayerGui; Child = só aquele filho (achado por nome)
	Reveal = table.freeze({
		table.freeze({ Key = "Objects", At = 0, Gui = "WindObjects" }),
		table.freeze({ Key = "Shop", At = 1.2, Gui = "MenuButtons", Child = "SHOP" }),
		table.freeze({ Key = "Index", At = 2.2, Gui = "MenuButtons", Child = "INDEX" }),
		table.freeze({ Key = "Settings", At = 3.2, Gui = "MenuButtons", Child = "SETTINGS" }),
		table.freeze({ Key = "Skip", At = 4.2, Gui = "TornadoHud", Child = "SkipEvolveBox" }),
	}),
	-- queda até esta distância (studs) do jogador conta como "destruiu" (igual ao FirstGuide)
	DestroyRadius = 90,
	-- andar menos que isto (studs) a cada amostra = parado
	MoveMin = 1.5,
	-- banner (px de design; escala pelo viewport, nunca abaixo de MinScale: texto 34 * 0.45 = 15 px)
	Banner = table.freeze({
		W = 540,
		H = 64,
		TextSize = 34,
		MinScale = 0.45,
		MaxScale = 1.25,
		Gap = 8,
		Pad = 8, -- folga em volta do analógico e do pulo
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		Fade = 0.2,
	}),
	-- seta no mundo + disco no chão (construção) ou contorno (orb)
	Marker = table.freeze({
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		ArrowSize = 64, -- px (BillboardGui, tamanho fixo na tela)
		Height = 26, -- studs acima do chão da construção
		Bob = 3, -- studs que a seta sobe e desce
		BobSpeed = 6,
		Disc = 30, -- diâmetro do disco no chão
		Search = 0.5, -- segundos entre buscas do alvo mais perto
		Edge = 52, -- seta presa na borda da tela quando o alvo está fora dela (px)
		EdgeMargin = 28,
		-- só abaixo desta fração da altura a seta de borda NÃO anda (não cobre o analógico/pulo): ela fica acima
		EdgeBottom = 0.45,
	}),
	-- pulso leve do botão EVOLVE quando a barra enche
	Pulse = table.freeze({ Scale = 1.06, Seconds = 0.5 }),
})
