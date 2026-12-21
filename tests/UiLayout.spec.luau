-- Checklist de UI do goat em APARELHOS REAIS (não só 4 resoluções):
-- celulares curtos e com entalhe, tablet e PCs. Para cada aparelho, a área da interface desconta a barra do
-- Roblox (TopbarInset) e as bordas seguras do aparelho (entalhe, cantos arredondados, barra de gestos).
-- Verifica: cabe na tela, nada encosta, botões do tamanho do polegar e, no toque, analógico e pulo livres.
local UiLayout = require("../src/shared/Logic/UiLayout")
local UiConfig = require("../src/shared/Config/UiConfig")
local IndexLayout = require("../src/shared/Logic/IndexLayout")
local IndexConfig = require("../src/shared/Config/IndexConfig")
local WindConfig = require("../src/shared/Config/WindConfig")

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
	local c = UiConfig

	t.test("HUD low poly: grade e carteira separadas no PC", function()
		for _, size in { { 1684, 876 }, { 1374, 704 }, { 1024, 600 }, { 1920, 1022 } } do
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

	t.test("INDEX > OBJECTS: 72% catálogo / 28% detalhe, sem sobrepor, e celular estreito vira etapas", function()
		local ic = IndexConfig :: any
		local catalog, detail = IndexLayout.split(536, 400, ic)
		t.equal(catalog.W + ic.Gap + detail.W, 536) -- ocupa exatamente a largura útil
		t.truthy(math.abs(catalog.W / (536 - ic.Gap) - 0.72) < 0.01)
		t.truthy(not IndexLayout.intersects(catalog, detail))
		t.truthy(catalog.W > detail.W * 2.4)
		-- grade do catálogo: todas as células dentro da largura, sem cruzar, alvo de toque >= 44 px reais na menor escala
		local w = ic.Wide
		local cells, height = IndexLayout.grid(catalog.W - w.Scroll, #WindConfig.Objects, w.Columns, w.TileH, w.Gap)
		t.equal(#cells, #WindConfig.Objects)
		for i, a in cells do
			t.truthy(a.X >= 0 and a.X + a.W <= catalog.W - w.Scroll + 0.001)
			t.truthy(a.Y + a.H <= height + 0.001)
			for j = i + 1, #cells do
				t.truthy(not IndexLayout.intersects(a, cells[j]))
			end
		end
		t.truthy(cells[1].W * ic.MinScale >= ic.MinTarget * 0.5 and w.TileH * ic.MinScale >= ic.MinTarget)
		-- estreito: lista de uma coluna, linha e botão VOLTAR com 44+ px reais; texto de 25 (desenho) fica >= 12 reais
		local rows = IndexLayout.list(536 - ic.Narrow.Scroll, #WindConfig.Objects, ic.Narrow.RowH, ic.Narrow.Gap)
		t.truthy(ic.Narrow.RowH * ic.MinScale >= ic.MinTarget and ic.Narrow.BackH * ic.MinScale >= ic.MinTarget)
		t.truthy(25 * ic.MinScale >= ic.MinRealText)
		t.truthy(not IndexLayout.intersects(rows[1], rows[2]))
		t.truthy(IndexLayout.isNarrow(844, ic) and not IndexLayout.isNarrow(1366, ic))
		t.equal(IndexLayout.found({ "a", "b", "c" }, { a = {}, c = {} }), 2)
		t.equal(IndexLayout.found({ "a" }, nil), 0)
	end)
end
