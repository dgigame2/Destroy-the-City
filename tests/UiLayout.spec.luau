-- Checklist de UI do goat em APARELHOS REAIS (não só 4 resoluções):
-- celulares curtos e com entalhe, tablet e PCs. Para cada aparelho, a área da interface desconta a barra do
-- Roblox (TopbarInset) e as bordas seguras do aparelho (entalhe, cantos arredondados, barra de gestos).
-- Verifica: cabe na tela, nada encosta, botões do tamanho do polegar e, no toque, analógico e pulo livres.
local UiLayout = require("../src/shared/Logic/UiLayout")
local UiConfig = require("../src/shared/Config/UiConfig")
local IndexLayout = require("../src/shared/Logic/IndexLayout")
local IndexConfig = require("../src/shared/Config/IndexConfig")
local WindConfig = require("../src/shared/Config/WindConfig")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")
local MonetizationConfig = require("../src/shared/Config/MonetizationConfig")

-- Tamanhos em pontos (como o Roblox enxerga), deitado. Insets: L, R, B (pontos).
-- MEDIDOS das especificações públicas dos aparelhos; bordas seguras = ESTIMATIVA dos valores do iOS/Android.
local DEVICES = {
	{ Name = "Android pequeno 640x360", W = 640, H = 360, L = 0, R = 0, B = 0, Touch = true },
	{ Name = "iPhone SE 667x375", W = 667, H = 375, L = 0, R = 0, B = 0, Touch = true },
	{ Name = "Galaxy S8/A curto 740x360", W = 740, H = 360, L = 24, R = 24, B = 0, Touch = true },
	{ Name = "Android 800x360 (tela 20:9)", W = 800, H = 360, L = 32, R = 32, B = 0, Touch = true },
	{ Name = "iPhone 14 844x390 (entalhe)", W = 844, H = 390, L = 47, R = 47, B = 21, Touch = true },
	{ Name = "iPhone 15 Pro Max 932x430", W = 932, H = 430, L = 59, R = 59, B = 21, Touch = true },
	{ Name = "iPad mini 1133x744", W = 1133, H = 744, L = 0, R = 0, B = 20, Touch = true },
	{ Name = "Notebook HD 1366x768", W = 1366, H = 768, L = 0, R = 0, B = 0, Touch = false },
	{ Name = "Full HD 1920x1080", W = 1920, H = 1080, L = 0, R = 0, B = 0, Touch = false },
	{ Name = "4K 3840x2160", W = 3840, H = 2160, L = 0, R = 0, B = 0, Touch = false },
}

local function inside(r, w, h)
	return r.X0 >= -0.5 and r.Y0 >= -0.5 and r.X1 <= w + 0.5 and r.Y1 <= h + 0.5
end

return function(t)
	t.test("span: cresce até o alvo sem passar da tela; encolhe só até o piso", function()
		t.equal(UiLayout.span(1, 500, 300, 1000, 800, 0.6, 0.7), 1.2)
		t.equal(UiLayout.span(1, 500, 300, 1000, 316, 0.6, 0.7), 1)
		t.equal(UiLayout.span(1, 500, 300, 1000, 800, 0.4, 0.7), 0.8)
		t.equal(UiLayout.span(1, 500, 300, 1000, 800, 0.1, 0.7), 0.7)
		t.equal(UiLayout.span(1, 500, 300, 1000, 800, 0.4, math.huge), 1)
	end)

	local c = UiConfig

	t.test("HUD low poly: grade e carteira separadas no PC", function()
		for _, size in
			{
				{ 1684, 876 },
				{ 1374, 704 },
				{ 1024, 600 },
				{ 1920, 1022 },
				{ 1280, 1000 },
				{ 2560, 1382 },
				{ 3840, 2102 },
			}
		do
			for _, factor in { 0.8, 1, 1.2 } do
				local w, h = size[1], size[2]
				local d = UiLayout.hudDock(w, h, (h + c.TopbarInset) / c.Hud.Ref * factor, false, c.LowPoly)
				t.truthy(not d.Horizontal and d.Step > c.LowPoly.Cell)
				t.truthy(
					d.Y - (c.LowPoly.Cell / 2 + c.LowPoly.MenuTop) * d.Scale
						> d.WalletY + c.LowPoly.WalletHeight * d.Wallet
				)
				t.truthy(d.Y + (2 * d.Step + c.LowPoly.Cell / 2) * d.Scale < h)
			end
		end
	end)
	t.test(
		"celular deitado: FREE SKIN em cima do SHOP, moedas em cima dela ou ao lado, sem encostar no menu",
		function()
			local lp = c.LowPoly
			for _, size in { { 685, 280, 360 }, { 666, 296, 375 }, { 749, 323, 402 } } do
				local w, h, fullH = size[1], size[2], size[3]
				local d = UiLayout.hudDock(w, h, 0.4, true, lp, 58, fullH, lp.FreeReserve)
				local blockTop = d.Y - (lp.MenuTop + lp.Cell / 2) * d.Scale
				t.truthy(blockTop >= lp.FreeReserve - 0.01)
				local m = UiLayout.leftMenu(false, lp, true, d.Compact)
				t.truthy(d.Y + (m.Rewards.Y + m.Rewards.H) * d.Scale <= h - lp.StickVisual)
				local coin = lp.MobileCoinRow * d.Wallet
				local place = UiLayout.leftTop(blockTop, coin, 52, lp.FreeMin)
				t.truthy(place.H >= lp.FreeMin and place.Y + place.H <= blockTop + 0.01)
				t.truthy(not place.Row or place.Y >= coin)
			end
		end
	)
	t.test("HUD mobile mantem grade na rotacao e com inset oscilando", function()
		local lp = c.LowPoly
		for _, sizes in
			{
				{ 568, 320, 0 },
				{ 640, 360, 0 },
				{ 667, 375, 0 },
				{ 750, 390, 21 },
				{ 814, 430, 21 },
				{ 354, 844, 34 },
				{ 810, 1080, 20 },
				{ 1133, 744, 20 },
			}
		do
			local w, fullH, bottom = sizes[1], sizes[2], sizes[3]
			for _, inset in { 35, 42, 48, 58 } do
				local h = fullH - inset - bottom
				local d = UiLayout.hudDock(w, h, 0.5, true, lp, inset, fullH)
				t.truthy(not d.Horizontal and d.Cols == 2 and d.Scale > 0)
				local m = UiLayout.leftMenu(d.Horizontal, lp, true, d.Compact)
				t.equal(m.Shop.W, m.Index.X + m.Index.W - m.Shop.X)
				t.equal(m.Objects.Y, m.Index.Y)
				t.equal(m.Settings.Y, m.Rewards.Y)
				t.truthy(m.Shop.Y < m.Objects.Y and m.Objects.Y < m.Rewards.Y)
				local blockTop = d.Y - (lp.MenuTop + lp.Cell / 2) * d.Scale
				t.truthy(blockTop >= d.WalletY + lp.WalletRow * d.Wallet + lp.MobileGap - 0.001)
				local slots = { m.Shop, m.Objects, m.Index, m.Settings, m.Rewards }
				local portrait = w < h
				local stick, jump = table.unpack(UiLayout.touchZones(w, fullH, 0))
				local visibleTop = fullH
					- bottom
					- lp.StickVisual * (if math.min(w, fullH) > lp.LargeTouchBelow then 2 else 1)
				local real = {}
				for _, r in slots do
					table.insert(real, {
						X0 = 6 + r.X * d.Scale,
						Y0 = d.Y + r.Y * d.Scale + inset,
						X1 = 6 + (r.X + r.W) * d.Scale,
						Y1 = d.Y + (r.Y + r.H) * d.Scale + inset,
					})
				end
				for i, r in real do
					t.truthy(inside(r, w, fullH - bottom))
					t.truthy(r.Y0 > d.WalletY + inset + lp.WalletRow * d.Wallet)
					for j = i + 1, #real do
						t.truthy(
							not UiLayout.intersects(
								r,
								real[j],
								(if d.Compact then lp.MobileCompactGap else lp.MobileSlotGap) * d.Scale - 0.001
							)
						)
					end
					t.truthy(not UiLayout.intersects(r, jump))
					if portrait then
						t.truthy(not UiLayout.intersects(r, stick))
					else
						t.truthy(r.Y1 <= visibleTop - lp.MobileGap + 0.001)
					end
				end
				local minCell = if fullH <= 320 then 36 elseif fullH < 390 then 40 elseif fullH < 440 then 44 else 48
				t.truthy(m.Objects.H * d.Scale >= minCell - 0.01)
				t.truthy(m.Shop.H * d.Scale >= (if fullH <= 320 then 35 elseif fullH < 390 then 39 else minCell) - 0.01)
			end
		end
	end)

	t.test("menu da esquerda: SHOP largo em cima, grade 2x2 embaixo, nada encostando", function()
		local lp = c.LowPoly
		for _, horizontal in { false, true } do
			local m = UiLayout.leftMenu(horizontal, lp)
			local list = { m.Shop, m.Objects, m.Index, m.Settings, m.Rewards }
			for i, a in list do
				t.truthy(a.X >= lp.MenuPad and a.X + a.W <= m.W + 0.01 and a.Y >= -lp.Cell / 2)
				for j = i + 1, #list do
					local b = list[j]
					local ra = { X0 = a.X, Y0 = a.Y, X1 = a.X + a.W, Y1 = a.Y + a.H }
					local rb = { X0 = b.X, Y0 = b.Y, X1 = b.X + b.W, Y1 = b.Y + b.H }
					t.truthy(not UiLayout.intersects(ra, rb, lp.GridStep - lp.Cell - 0.01))
				end
			end
		end
		local v = UiLayout.leftMenu(false, lp)
		t.equal(v.Shop.W, 200)
		t.equal(v.Shop.H, 84)
		t.equal(v.Objects.Y, v.Index.Y) -- OBJECTS | INDEX
		t.equal(v.Settings.Y, v.Rewards.Y) -- SETTINGS | REWARDS
		t.truthy(v.Objects.X < v.Index.X and v.Settings.X == v.Objects.X)
		t.equal(v.Objects.Y, v.Shop.Y + 84 + 8)
		t.equal(v.Shop.X + v.Shop.W, v.Index.X + v.Index.W) -- SHOP da largura da grade
		local hz = UiLayout.leftMenu(true, lp)
		t.equal(hz.Shop.Y, hz.Rewards.Y) -- fileira única alinhada em cima (TornadoClient confere isso)
		t.truthy(hz.Objects.X - (hz.Shop.X + hz.Shop.W) >= 8 + lp.ShopGap)
	end)

	t.test("monitor: +15% de 1080p para cima, 720p e celular iguais", function()
		local screen = { From = 720, Full = 1000, Boost = 0.15 }
		t.near(UiLayout.bigScreen(390, screen), 1)
		t.near(UiLayout.bigScreen(720, screen), 1)
		t.near(UiLayout.bigScreen(860, screen), 1.075)
		t.near(UiLayout.bigScreen(1022, screen), 1.15)
		t.near(UiLayout.bigScreen(2160, screen), 1.15)
		t.near(UiLayout.bigScreen(2160, nil), 1)
	end)

	t.test("shrink: corta, para no piso e não mexe em quem já estava abaixo", function()
		t.equal(UiLayout.shrink(100, 0.8, 44), 80)
		t.equal(UiLayout.shrink(50, 0.7, 44), 44)
		t.equal(UiLayout.shrink(40, 0.7, 44), 40)
	end)

	t.test("menu da esquerda menor: PC 30% e celular nunca abaixo do alvo de 48 px", function()
		local lp = c.LowPoly
		local old = table.clone(lp)
		old.MenuShrink = 1
		local pc = UiLayout.hudDock(1920, 1022, 0.95, false, lp)
		local pcOld = UiLayout.hudDock(1920, 1022, 0.95, false, old)
		t.truthy(math.abs(pc.Scale - pcOld.Scale * c.Shrink.Shop) < 1e-6)
		for _, v in { { 667, 317 }, { 844, 332 }, { 1133, 666 } } do
			local phone = UiLayout.hudDock(v[1], v[2], 0.38, true, lp, 58)
			local before = UiLayout.hudDock(v[1], v[2], 0.38, true, old, 58)
			t.truthy(phone.Scale >= math.min(before.Scale, lp.MenuTouchFloor) - 1e-6)
			t.truthy(phone.Scale <= before.Scale)
		end
	end)

	t.test("burst: partícula sai da borda do RETÂNGULO, não de um círculo", function()
		local function near(a, b)
			return math.abs(a - b) < 1e-6
		end
		local x, y = UiLayout.burstEdge(200, 84, 0)
		t.truthy(near(x, 100) and near(y, 0))
		x, y = UiLayout.burstEdge(200, 84, math.pi / 2)
		t.truthy(near(x, 0) and near(y, 42))
		x, y = UiLayout.burstEdge(96, 96, math.pi / 4)
		t.truthy(near(x, 48) and near(y, 48)) -- canto
		x, y = UiLayout.burstEdge(200, 84, math.pi / 6) -- 30°: bate em cima/baixo antes do lado
		t.truthy(near(y, 42) and x < 100)
		for i = 0, 11 do
			local ex, ey, ux, uy = UiLayout.burstEdge(200, 84, i * math.pi / 6)
			t.truthy(near(math.max(math.abs(ex) / 100, math.abs(ey) / 42), 1)) -- sempre na borda
			t.truthy(near(ux * ux + uy * uy, 1))
		end
	end)

	for _, device in DEVICES do
		local w, h = device.W - device.L - device.R, device.H - c.TopbarInset - device.B
		local layout = UiLayout.place(w, h, c, not device.Touch)
		local name = device.Name

		t.test(`{name}: menor botão >= {c.MinTouch}px`, function()
			t.truthy(88 * layout.Scale >= c.MinTouch)
		end)

		t.test(`{name}: aviso e cartão de prêmio dentro da área segura (nada cortado)`, function()
			for label, r in { Toast = layout.Toast, Popup = layout.Popup } do
				if not inside(r, w, h) then
					error(`{label} sai da tela: {r.X0},{r.Y0} - {r.X1},{r.Y1} (área {w}x{h})`)
				end
			end
		end)
	end

	-- confere uma página: células dentro da área, sem cruzar entre si nem com a faixa das setas
	local function checkTiles(w: number, h: number, look: IndexLayout.Tiles, strip: boolean): (number, number)
		local count = #WindConfig.Objects
		local cells, pages, nav = IndexLayout.tiles(w, h, count, look, strip)
		t.truthy(#cells * pages >= count and #cells * (pages - 1) < count) -- todos aparecem, sem página vazia
		t.truthy(pages == 1 or nav ~= nil)
		for i, a in cells do
			t.truthy(a.X >= 0 and a.Y >= 0 and a.X + a.W <= w + 0.001 and a.Y + a.H <= h + 0.001)
			t.truthy(math.min(a.W, a.H) >= look.Tile - 0.001)
			t.truthy(nav == nil or not IndexLayout.intersects(a, nav))
			for j = i + 1, #cells do
				t.truthy(a.X + a.W <= cells[j].X + 0.001 or a.Y + a.H <= cells[j].Y + 0.001)
			end
		end
		return math.min(cells[1].W, cells[1].H), pages
	end

	t.test("INDEX > OBJECTS: grade e detalhe inteiros, sem rolagem, com alvo de 44 px em 854x394", function()
		local ic = IndexConfig :: any
		local catalog, detail = IndexLayout.split(536, 166, ic)
		t.equal(catalog.W + ic.Gap + detail.W, 536) -- ocupa exatamente a largura útil
		t.truthy(not IndexLayout.intersects(catalog, detail))
		-- 166 = menor painel (janela de 350 com abas em faixa: celular curto e PC 16:9); 854x394 menos a barra do
		-- Roblox (58) dá escala (336 - 16) / 350
		local scale = (394 - 58 - 16) / 350
		local side, pages = checkTiles(catalog.W, 166, ic.Tiles, true)
		t.truthy(side * scale >= 44 - 0.2 and ic.Tiles.NavH * scale >= 43.8)
		t.truthy(pages <= 4)
		checkTiles(catalog.W, 248, ic.Tiles, true) -- tablet
		-- detalhe: cabeçalho + efeito + origem dentro do painel; sobram 3 linhas de efeito no texto padrão
		local d = ic.Detail
		local about = 166 - d.Pad - d.Bottom - d.Art - 3 - d.Source
		t.truthy(about >= 3 * d.Text * 1.2)
		t.truthy(d.Text * scale >= 12)
	end)

	t.test("INDEX > FORMS: tudo no menor painel (166), sem rolagem", function()
		local ic = IndexConfig :: any
		local catalog, side = IndexLayout.split(536, 166, ic)
		local forms = #TornadoConfig.Forms
		for _, h in { 166, 248, 343 } do
			local cells, pages = IndexLayout.tiles(catalog.W, h, forms, ic.Tiles, false)
			t.truthy(pages == 1 and #cells >= forms)
			t.truthy(cells[forms].Y + cells[forms].H <= h + 0.001 and cells[1].W >= ic.Tiles.Tile)
			local f = ic.Forms
			local at = IndexLayout.formDetail(h, f)
			local statW = side.W - f.HeroW - f.Gap
			t.truthy(at.Y >= 0 and at.Y + at.SkillY + f.SkillH <= h + 0.001)
			t.truthy(at.Y + at.HeroH + f.LevelH <= h + 0.001 and at.HeroH >= 130)
			t.truthy(4 * at.Step + f.SkillGap <= at.SkillY + 0.001)
			t.truthy(f.BarH + 3 <= at.Step and f.BarText * 1.3 + 6 <= f.BarH) -- barras não encostam; texto dentro
			t.truthy(statW - 2 * f.BarPad - f.ValueW >= 72)
		end
	end)

	t.test("INDEX > COSMETICS: skins e títulos visíveis sem rolar no menor painel (166)", function()
		local k = IndexConfig.Cosmetics
		local listW = 536 - k.Rail - k.Gap - k.Detail - k.Gap
		local cardsW = listW - k.ScrollBar - 2 * k.Pad
		t.truthy((cardsW - k.CardGap) / k.Cols >= 96)
		for _, case in
			{ { 2 + #MonetizationConfig.Bundles, k.SkinRows }, { 3 + #MonetizationConfig.Bundles, k.TitleRows } }
		do
			local h = IndexLayout.cardHeight(166 - 2 * k.Pad, case[2], k.CardGap, 999)
			local _, total = IndexLayout.grid(cardsW, case[1], k.Cols, h, k.CardGap)
			t.truthy(h >= 48 and total + 2 * k.Pad <= 166.001)
		end
		t.truthy(k.PreviewSide + k.Line + 28 <= 166 - k.ActionH - 4)
		t.truthy(k.Detail - 2 * (k.Edge + k.Arrow + 2) >= k.PreviewSide)
		t.truthy(IndexLayout.cardHeight(400, 2, k.CardGap, k.SkinMaxH) == k.SkinMaxH)
	end)

	t.test("OBJECTS > INVENTORY: grade rolável e cartão inteiro, do 640x360 ao PC", function()
		local look, K = WindConfig.Inventory, WindConfig.Compact
		local function check(areaW: number, areaH: number): number
			local full = math.min(1, (areaW - 16) / 990, (areaH - 16) / 540)
			local compact = full < K.Below
			local scale = if compact then math.min(K.Scale, (areaH - 12) / K.MinH) else full
			local w = if compact then math.min(990, (areaW - 12) / scale) else 990
			local h = if compact then math.min(540, (areaH - 12) / scale) else 540
			-- mesmas bordas de WindClient.applyLayout
			local listW = w - (if compact then 20 else 178) - 20
			local listH = h - (if compact then K.Header + 24 + K.Tabs + 4 else 110 + 66) - 10
			local gridW = listW - look.DetailW - look.Gap
			local cells = IndexLayout.scrollTiles(gridW, #WindConfig.Objects, look.Tiles)
			local last = cells[#cells]
			t.truthy(cells[1].W >= look.Tiles.Tile and cells[1].H <= listH and last.X + last.W <= gridW)
			-- cartão: o texto do efeito tem 2 linhas de 14+ antes dos botões
			t.truthy(listH - look.SubY - look.ButtonH - 2 * look.Pad >= 34)
			return cells[1].W * scale
		end
		t.truthy(check(854, 394 - 58) >= 44)
		t.truthy(check(1366, 768 - 58) >= 44)
		check(1920, 1080 - 58)
		check(844 - 94, 390 - 58 - 21)
		check(667, 375 - 58)
		check(640, 360 - 58)
	end)

	t.test("OBJECTS > CRATES: chances inteiras acima do BUY, com e sem a dica", function()
		local K, cards = WindConfig.Compact, WindConfig.CrateCard
		local function check(areaW: number, areaH: number, coach: boolean)
			local compact = math.min(1, (areaW - 16) / 990, (areaH - 16) / 540) < K.Below
			local scale = UiLayout.objectsScale(areaW, areaH, K)
			local w = if compact then math.min(990, (areaW - 12) / scale) else 990
			local h = if compact then math.min(540, (areaH - 12) / scale) else 540
			-- mesmas bordas de WindClient.applyLayout
			local beside = compact and w - 20 - K.CoachX - 12 >= K.CoachMinW
			local line = if coach and not beside then (if compact then K.CoachH else 34) + 4 else 0
			local cardH = h - (if compact then K.Header + 24 + K.Tabs + 4 else 110 + 66) - line - 10
			local r = UiLayout.crateCard(cardH, compact, cards, K.BuyH)
			local m: any = if compact then cards.Compact else cards.Wide
			t.truthy(r.ChipY + m.ChipH + 8 <= r.BuyY + 0.001)
			t.truthy(r.OddsY + m.OddsH <= r.ChipY)
			t.truthy(m.NameY + m.NameH <= math.min(r.HeroY, r.OddsY))
			t.truthy(r.HeroH >= 90)
			if compact then
				t.truthy(r.HeroY + r.HeroH <= r.BuyY and m.HeroX + m.HeroW <= m.ChipX)
				t.truthy(m.ChipX + 2 * m.ChipStep + m.ChipW <= K.CardW)
			else
				t.truthy(r.HeroY + r.HeroH <= r.OddsY)
				t.truthy(2 * m.ChipStep + m.ChipW <= K.CardWide)
			end
		end
		for _, coach in { false, true } do
			check(1920, 1080 - 58, coach)
			check(1366, 768 - 58, coach)
			check(854, 394 - 58, coach)
			check(844 - 94, 390 - 58 - 21, coach)
			check(667, 375 - 58, coach)
			check(640, 360 - 58, coach)
			check(568, 320 - 58, coach)
			check(600, 320, coach) -- janela estreita e baixa: a dica vai para uma linha própria
			check(375, 667 - 58, coach) -- em pé
		end
	end)
end
