--!strict
-- Layout das interfaces para qualquer aparelho. Funções puras (testáveis no Lune).
-- As medidas de saída são pixels reais da área da interface (já descontando barra do Roblox e bordas seguras
-- do aparelho). As medidas de entrada (UiConfig) são do layout de referência 1280x720.

local UiLayout = {}

export type Rect = { X0: number, Y0: number, X1: number, Y1: number }

export type UiConfig = {
	DesignWidth: number,
	DesignHeight: number,
	MinScale: number,
	MaxScale: number,
	[string]: any,
}

-- O layout de referência cabe inteiro na tela (usa o lado mais apertado).
function UiLayout.scale(viewportW: number, viewportH: number, config: UiConfig): number
	local s = math.min(viewportW / config.DesignWidth, viewportH / config.DesignHeight)
	return math.clamp(s, config.MinScale, config.MaxScale)
end

-- Reforço para monitor grande: 1 até From px de altura, sobe até 1 + Boost em Full.
function UiLayout.bigScreen(h: number, c: { From: number, Full: number, Boost: number }?): number
	return if c then 1 + c.Boost * math.clamp((h - c.From) / (c.Full - c.From), 0, 1) else 1
end

function UiLayout.rect(x: number, y: number, w: number, h: number): Rect
	return { X0 = x, Y0 = y, X1 = x + w, Y1 = y + h }
end

local rect = UiLayout.rect

export type Layout = {
	Scale: number,
	Toast: Rect,
	Popup: Rect,
}

-- PC = tem teclado ou não tem toque. Celular/tablet sem teclado = toque (layout de toque).
function UiLayout.isDesktop(touchEnabled: boolean, keyboardEnabled: boolean): boolean
	return keyboardEnabled or not touchEnabled
end

-- desktop = true: HUD menor (UiConfig.Desktop.HudScale). desktop = false/nil: layout de toque.
function UiLayout.place(w: number, h: number, c: UiConfig, desktop: boolean?): Layout
	local s = UiLayout.scale(w, h, c)
	if desktop then
		s *= c.Desktop.HudScale
	end
	s = UiLayout.shrink(s, if c.Shrink then c.Shrink.General else 1, c.MinScale)
	local m = c.Margin

	-- textos de aviso (não são botões)
	local toastW, toastH = math.min(c.Toast.W * s, w - 2 * m), c.Toast.H * s
	local toast = rect((w - toastW) / 2, h * c.Toast.CenterY - toastH / 2, toastW, toastH)
	local popupW, popupH = c.Popup.W * s, c.Popup.H * s
	local popup = rect((w - popupW) / 2, c.Toast.Y * s + toastH + 20 * s, popupW, popupH)

	return { Scale = s, Toast = toast, Popup = popup }
end

-- Escala para a janela ocupar `target` da largura da tela (PC e celular se encontram no meio, 27/12). Cresce só até
-- caber; encolhe só até `floor` (texto 12 px e toque 44 px).
function UiLayout.span(
	scale: number,
	w: number,
	h: number,
	areaW: number,
	areaH: number,
	target: number,
	floor: number
): number
	local wanted = target * areaW / w
	if wanted > scale then
		return math.max(scale, math.min(wanted, (areaW - 16) / w, (areaH - 16) / h))
	end
	return math.max(wanted, math.min(scale, floor))
end

-- Encolhe uma escala/medida por `factor` sem passar do piso; quem já estava abaixo do piso fica como estava.
function UiLayout.shrink(value: number, factor: number, floor: number?): number
	return math.max(value * factor, math.min(value, floor or 0))
end

-- Áreas dos controles de toque do Roblox (analógico e pulo), em pixels da TELA INTEIRA.
-- Pulo: ESTIMATIVA do PlayerModule padrão do Roblox (TouchJump): telas com lado menor <= 500 px: botão de 70 px
--   em (W-95, H-90); senão 120 px em (W-170, H-210).
-- Analógico: MEDIDO no emulador do Studio (print de 14/11/2026, celular deitado): área cinza de ~40,6% da largura
--   à esquerda, começando em ~45,6% da altura até embaixo.
-- Uma folga (Pad) é somada em volta para o dedo não esbarrar nos botões.
function UiLayout.touchZones(screenW: number, screenH: number, pad: number): { Rect }
	local small = math.min(screenW, screenH) <= 500
	local jumpSize = if small then 70 else 120
	local jumpX = if small then screenW - 95 else screenW - 170
	local jumpY = if small then screenH - 90 else screenH - 210
	return {
		rect(0, screenH * 0.456 - pad, screenW * 0.406 + pad, screenH * 0.544 + pad), -- analógico
		rect(jumpX - pad, jumpY - pad, jumpSize + pad * 2, jumpSize + pad * 2), -- pulo
	}
end

-- Menu da esquerda (prévia aprovada 13/12): SHOP largo em cima e grade 2x2 (OBJECTS/INDEX, SETTINGS/REWARDS);
-- na fileira única (celular curto/retrato): SHOP, OBJECTS, INDEX, SETTINGS, REWARDS. Retângulos {X, Y, W, H}
-- (canto de cima à esquerda) em px de desenho, antes da escala, a partir da origem da grade: x 0 = borda esquerda do
-- bloco (a cesta do SHOP usa a folga MenuPad), y 0 = centro da 1ª fileira de células (o Y do hudDock).
-- W/H = tamanho do bloco a partir da origem (sem a folga MenuTop de cima).
function UiLayout.leftMenu(horizontal: boolean, c: any, touch: boolean?, compact: boolean?)
	local cell, pad = c.Cell, c.MenuPad
	local step = if touch then cell + (if compact then c.MobileCompactGap else c.MobileSlotGap) else c.GridStep
	local top, gap = -cell / 2, step - cell
	local function r(x: number, y: number, w: number, h: number)
		return { X = x, Y = y, W = w, H = h }
	end
	local shop =
		r(pad, top, step + cell, if not touch then c.ShopHeight elseif compact then c.MobileCompactShopHeight else cell)
	if horizontal then
		-- fileira única = só celular: vão próprio (MobileSlotGap x escala >= 8 px reais entre alvos de 48)
		local slot = cell + (c.MobileSlotGap or gap)
		local x0 = pad + step + cell + gap + c.ShopGap
		return {
			Shop = r(pad, top, step + cell, cell), -- altura de uma célula: alvo >= 48 px reais, alinhado aos outros
			Objects = r(x0, top, cell, cell),
			Index = r(x0 + slot, top, cell, cell),
			Settings = r(x0 + 2 * slot, top, cell, cell),
			Rewards = r(x0 + 3 * slot, top, cell, cell),
			W = x0 + 3 * slot + cell,
			H = cell,
		}
	end
	local y1 = top + shop.H + gap
	return {
		Shop = shop,
		Objects = r(pad, y1, cell, cell),
		Index = r(pad + step, y1, cell, cell),
		Settings = r(pad, y1 + step, cell, cell),
		Rewards = r(pad + step, y1 + step, cell, cell),
		W = pad + step + cell,
		H = shop.H + gap + step + cell,
	}
end

-- Ponto de saída de uma partícula do burst: onde o raio do centro, no ângulo `angle` (radianos), cruza a borda do
-- botão tratado como RETÂNGULO w x h. Devolve (dx, dy) a partir do centro e a direção (ux, uy).
function UiLayout.burstEdge(w: number, h: number, angle: number): (number, number, number, number)
	local ux, uy = math.cos(angle), math.sin(angle)
	local t = math.min(
		if math.abs(ux) > 1e-6 then (w / 2) / math.abs(ux) else math.huge,
		if math.abs(uy) > 1e-6 then (h / 2) / math.abs(uy) else math.huge
	)
	return ux * t, uy * t, ux, uy
end

-- Geometria compartilhada por Objects, MenuButtons e Rewards. Y = centro da 1ª fileira de células (origem do
-- UiLayout.leftMenu); o bloco começa MenuTop * Scale acima do SHOP (folga do selo NEW).
function UiLayout.hudDock(
	w: number,
	h: number,
	s: number,
	touch: boolean,
	c: any,
	insetTop: number?,
	screenHeight: number?,
	reserve: number? -- celular deitado: px livres em cima do bloco (FREE SKIN em cima do SHOP)
)
	local cell = c.Cell
	local over = c.MenuTop
	if touch then
		local inset = insetTop or c.Inset
		local fullH = screenHeight or h + inset
		local preferred = if fullH < c.TinyBelow then c.MobileScaleTiny else c.MobileScale
		local wanted = math.min(math.max(preferred, s), math.max(preferred, h / 620))
		-- A carteira conserva sua escala; só a grade encolhe quando a tela segura fica mais baixa.
		local walletFit = (w - c.MobileGap * 2) / UiLayout.leftMenu(true, c, true).W
		local wallet = UiLayout.shrink(
			math.min(math.min(wanted, walletFit) * c.MobileWallet, (w - c.MobileGap * 2) / (c.MobileRow * 3)),
			c.WalletShrink or 1,
			c.WalletFloor
		)
		local portrait = w < h
		local compact = not portrait and fullH < c.MobileCompactBelow
		local grid = UiLayout.leftMenu(false, c, true, compact)
		local columnH = grid.H + over
		local top = if portrait
			then c.PortraitTop + c.PortraitGap + w * c.PortraitXp * 0.21
			else math.clamp((h - 255) * 0.08, c.MobileGap, 24)
		local startTop = top + c.WalletRow * wallet + c.MobileGap
		-- A região que inicia um arrasto é ampla; deixe livre o anel visível no rodapé, não toda essa região.
		-- DynamicThumbstick da Roblox: anel com raio 37 e centro 56 acima da borda; dobra em telas grandes.
		local zoneTop = if portrait
			then math.min(h, fullH * c.StickTop - inset) - c.MobileGap
			else h - (if math.min(w, fullH) > c.LargeTouchBelow then c.StickVisual * 2 else c.StickVisual) - c.MobileGap
		local k = math.max(0.01, math.min(wanted, (w - c.MobileGap * 2) / grid.W, (zoneTop - startTop) / columnH))
		k = UiLayout.shrink(k, c.MenuShrink or 1, c.MenuTouchFloor)
		if reserve and not portrait then
			startTop = math.max(startTop, reserve)
			k = math.max(0.01, math.min(k, (zoneTop - startTop) / columnH))
		end
		local blockH = columnH * k
		local dockTop = if portrait
			then startTop
			else math.clamp(h / 2 - blockH / 2, startTop, math.max(startTop, zoneTop - blockH))
		return {
			Scale = k,
			Wallet = wallet,
			WalletY = top,
			Y = dockTop + (over + cell / 2) * k,
			Step = cell + (if compact then c.MobileCompactGap else c.MobileSlotGap),
			Compact = compact,
			Horizontal = false,
			Cols = 2,
		}
	end
	local step = c.GridStep
	local columnH = step * 2 + cell + over
	local big = UiLayout.bigScreen(h, c.BigScreen)
	local k = math.min(s * c.GridScale, w / (step + cell) * 0.22, h / columnH * 0.64) * big
	k = UiLayout.shrink(k, c.MenuShrink or 1, c.MenuMouseFloor)
	local wallet = math.min(s * c.WalletScale, w * 0.19 / c.WalletWidth, h * 0.29 / c.WalletHeight) * big
	wallet = UiLayout.shrink(wallet, c.WalletShrink or 1, c.WalletFloor)
	local top = math.max(10, h * 0.018)
	-- bloco inteiro (2 colunas x 3 linhas) centrado na vertical, colado à esquerda; nunca sobe sobre a carteira
	local blockH = columnH * k
	local y = math.max(h / 2 - blockH / 2, top + c.WalletHeight * wallet + 10) + (over + cell / 2) * k
	y = math.min(y, h - 10 - (step * 2 + cell / 2) * k)
	return {
		Scale = k,
		Wallet = wallet,
		WalletY = top,
		Y = y,
		Step = step,
		Compact = false,
		Horizontal = false,
		Cols = 2,
	}
end

-- Celular deitado: o canto de cima à esquerda, entre os botões do Roblox e o bloco do menu (`blockTop`). A FREE SKIN fica
-- em cima do SHOP e as moedas em cima dela (Row); sem altura para as duas, as moedas vão para a direita da FREE SKIN.
function UiLayout.leftTop(
	blockTop: number,
	coinH: number,
	want: number,
	min: number
): { Row: boolean, Y: number, H: number }
	local room = blockTop - coinH - 2
	if room >= min then
		return { Row = true, Y = coinH, H = math.min(want, room) }
	end
	return { Row = false, Y = -2, H = math.max(1, math.min(want, blockTop)) }
end

function UiLayout.intersects(a: Rect, b: Rect, gap: number?): boolean
	local g = gap or 0
	return a.X0 < b.X1 + g and b.X0 < a.X1 + g and a.Y0 < b.Y1 + g and b.Y0 < a.Y1 + g
end

-- Largura aproximada de um texto em px no tamanho dado. ESTIMATIVA para a fonte Fredoka One:
-- ~0.58 do tamanho por caractere (emoji conta como 1 caractere).
function UiLayout.textWidth(text: string, size: number): number
	return utf8.len(text) :: number * size * 0.58
end

-- Escala da janela OBJECTS no compacto: sempre sobra altura para chances + BUY, mesmo com a dica numa linha própria.
function UiLayout.objectsScale(areaW: number, areaH: number, K: any): number
	local scale = math.min(K.Scale, (areaH - 12) / K.MinH)
	if (areaW - 12) / scale < K.CoachX + K.CoachMinW + 32 then
		scale = math.min(scale, (areaH - 12) / (K.MinH + K.CoachH + 4))
	end
	return scale
end

-- Cartão da caixa com altura h: Y e altura de cada parte. No largo as chances sobem a partir do BUY e a arte fica
-- com o que sobra; no compacto a arte fica à esquerda e as chances à direita, contadas do topo.
export type CrateCard = { HeroY: number, HeroH: number, OddsY: number, ChipY: number, BuyY: number }
function UiLayout.crateCard(h: number, compact: boolean, cards: any, compactBuyH: number): CrateCard
	if compact then
		local c = cards.Compact
		return { HeroY = c.HeroY, HeroH = c.HeroH, OddsY = c.OddsY, ChipY = c.ChipY, BuyY = h - c.Bottom - compactBuyH }
	end
	local w = cards.Wide
	local buyY = h - w.Bottom - w.BuyH
	local chipY = buyY - w.Gap - w.ChipH
	local oddsY = chipY - w.OddsGap - w.OddsH
	return {
		HeroY = w.HeroY,
		HeroH = math.min(w.HeroMaxH, oddsY - w.OddsGap - w.HeroY),
		OddsY = oddsY,
		ChipY = chipY,
		BuyY = buyY,
	}
end

return UiLayout
