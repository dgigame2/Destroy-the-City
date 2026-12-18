-- Checklist de UI do goat em APARELHOS REAIS (não só 4 resoluções):
-- celulares curtos e com entalhe, tablet e PCs. Para cada aparelho, a área da interface desconta a barra do
-- Roblox (TopbarInset) e as bordas seguras do aparelho (entalhe, cantos arredondados, barra de gestos).
-- Verifica: cabe na tela, nada encosta, botões do tamanho do polegar, textos cabem sem cortar e, no toque,
-- NENHUM botão na área do pulo.
-- Decisão do usuário (14/11/2026): atalhos ficam na coluna da esquerda (um pouco mais alta) e a barra de
-- botões embaixo no centro, igual em todos os aparelhos. Por isso a área do analógico não é exigida aqui.
-- Janelas (loja, roleta, recompensas, upgrades, CREATE PARTY) abrem no meio e escondem o HUD; o jogador
-- fica parado enquanto escolhe.
local UiLayout = require("../src/shared/Logic/UiLayout")
local UiConfig = require("../src/shared/Config/UiConfig")
local MapConfig = require("../src/shared/Config/MapConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local ElementConfig = require("../src/shared/Config/ElementConfig")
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

local function shifted(r, dx, dy)
	return { X0 = r.X0 + dx, Y0 = r.Y0 + dy, X1 = r.X1 + dx, Y1 = r.Y1 + dy }
end

-- Texto cabe num rótulo de largura/altura (px reais) sem ficar menor que MinTextSize?
local function textFits(text, labelW, labelH)
	local lines = 1
	return UiLayout.textWidth(text, UiConfig.MinTextSize) <= labelW and labelH >= UiConfig.MinTextSize * lines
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
	t.test("HUD low poly: os cinco atalhos ficam acima do analogico", function()
		for _, size in { { 568, 320 }, { 640, 360 }, { 667, 375 }, { 844, 390 }, { 390, 844 }, { 1024, 768 } } do
			local w, h = size[1], size[2]
			local d =
				UiLayout.hudDock(w, h - c.TopbarInset, math.max(c.Hud.MinScale, h / c.Hud.Ref) * 1.2, true, c.LowPoly)
			-- fileira única (retrato e celular curto) ou bloco 2x3 (tela deitada com altura): sempre acima do analógico
			local lowPoly = c.LowPoly
			local cols = if d.Horizontal then 5 else 2
			local menu = UiLayout.leftMenu(d.Horizontal, lowPoly)
			local blockW = menu.W * d.Scale
			local blockH = (if d.Horizontal then lowPoly.Cell else 2 * d.Step + lowPoly.Cell) * d.Scale
			t.truthy(cols == 5 or w >= h)
			t.truthy(blockW + 2 * lowPoly.MobileGap <= w + 0.01)
			-- o selo NEW (MenuTop acima do SHOP) também fica abaixo da carteira
			local blockTop = d.Y - (lowPoly.Cell / 2 + lowPoly.MenuTop) * d.Scale
			t.truthy(blockTop > d.WalletY + lowPoly.WalletRow * d.Wallet)
			t.truthy(d.Y - lowPoly.Cell * d.Scale / 2 + blockH + c.TopbarInset < h * 0.456)
		end
	end)

	t.test(
		"HUD celular curto: 5 atalhos com alvo >= 48 px, vão >= 8 px, fora das zonas do polegar e da carteira",
		function()
			local lp = c.LowPoly
			for _, size in { { 667, 375 }, { 844, 390 }, { 640, 360 }, { 932, 430 } } do
				local w, screenH = size[1], size[2]
				local h = screenH - c.TopbarInset
				local d = UiLayout.hudDock(w, h, math.max(c.Hud.MinScale, screenH / c.Hud.Ref), true, lp)
				t.truthy(d.Horizontal)
				local m = UiLayout.leftMenu(true, lp)
				local list = { m.Shop, m.Objects, m.Index, m.Settings, m.Rewards }
				local real = {}
				for _, r in list do
					table.insert(real, {
						X0 = 6 + r.X * d.Scale,
						Y0 = d.Y + r.Y * d.Scale + c.TopbarInset,
						X1 = 6 + (r.X + r.W) * d.Scale,
						Y1 = d.Y + (r.Y + r.H) * d.Scale + c.TopbarInset,
					})
				end
				for i, a in real do
					t.truthy(a.X1 - a.X0 >= 48 - 0.01 and a.Y1 - a.Y0 >= 48 - 0.01) -- alvo mínimo do HUD
					t.truthy(a.X0 >= 0 and a.X1 <= w) -- dentro da tela
					for j = i + 1, #real do
						t.truthy(not UiLayout.intersects(a, real[j], 8 - 0.01)) -- vão >= 8 px reais
					end
					for _, zone in UiLayout.touchZones(w, screenH, 0) do
						t.truthy(not UiLayout.intersects(a, zone)) -- analógico e pulo livres
					end
					-- abaixo da carteira (1ª fileira)
					t.truthy(a.Y0 > d.WalletY + c.TopbarInset + lp.WalletRow * d.Wallet)
				end
			end
		end
	)

	t.test("HUD usa área segura real e alvos de toque também na grade", function()
		local lp = c.LowPoly
		local phone = UiLayout.hudDock(750, 390 - 42 - 21, 0.5, true, lp, 42, 390)
		local row = UiLayout.leftMenu(phone.Horizontal, lp, true)
		t.truthy(phone.Horizontal and row.Rewards.X + row.Rewards.W <= 750 / phone.Scale)
		t.truthy(phone.Y + (row.Rewards.Y + row.Rewards.H) * phone.Scale + 42 < 390 * lp.StickTop)

		local tablet = UiLayout.hudDock(1133, 744 - 48 - 20, 0.5, true, lp, 48, 744)
		local grid = UiLayout.leftMenu(tablet.Horizontal, lp, true)
		t.truthy(not tablet.Horizontal and grid.Shop.H * tablet.Scale >= 48)
		t.truthy((grid.Index.X - grid.Objects.X - grid.Objects.W) * tablet.Scale >= 8)
		t.truthy((grid.Settings.Y - grid.Objects.Y - grid.Objects.H) * tablet.Scale >= 8)
		t.truthy(tablet.Y + (grid.Rewards.Y + grid.Rewards.H) * tablet.Scale + 48 < 744 * lp.StickTop)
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

	t.test("todos os botões têm >= 88 de altura/largura no layout de referência", function()
		for name, size in
			{
				IconButton = c.IconButton,
				UpgradesButton = c.UpgradesButton,
				LobbyButton = c.LobbyButton,
				Close = c.CloseButton,
				Tab = c.Tab,
				CardButton = { W = c.Card.W - 24, H = c.CardButton.H },
				Claim = c.ClaimButton,
				MapArrow = c.MapArrow,
				Difficulty = c.DifficultyButton,
				Step = c.StepButton,
				Back = c.BackButton,
				Create = c.CreateButton,
				Load = { W = c.SavedCard.W - 24, H = c.CardButton.H },
			}
		do
			if size.W < 88 or size.H < 88 then
				error(`{name} menor que 88: {size.W}x{size.H}`)
			end
		end
	end)

	t.test("celulares deitados usam 2 colunas de atalhos; tablet e PC usam 1", function()
		for _, device in DEVICES do
			local h = device.H - c.TopbarInset - device.B
			local layout = UiLayout.place(device.W - device.L - device.R, h, c, not device.Touch)
			local expected = if device.H <= 500 then 2 else 1
			if layout.IconColumns ~= expected then
				error(`{device.Name}: {layout.IconColumns} colunas`)
			end
		end
	end)

	for _, device in DEVICES do
		local top = c.TopbarInset
		local w, h = device.W - device.L - device.R, device.H - top - device.B
		local layout = UiLayout.place(w, h, c, not device.Touch)
		local s = layout.Scale
		local gap = c.Gap * s
		local name = device.Name

		local buttons = {}
		for _, r in layout.IconCells do
			table.insert(buttons, r)
		end
		local matchButtons = layout.MatchButtons
		local hud = { layout.Cash, layout.Gems, layout.Timer }

		t.test(`{name}: menor botão >= {c.MinTouch}px`, function()
			t.truthy(88 * s >= c.MinTouch)
		end)

		t.test(`{name}: HUD inteiro dentro da área segura (nada cortado)`, function()
			for label, r in
				{
					Cash = layout.Cash,
					Gems = layout.Gems,
					Icons = layout.Icons,
					MatchBar = layout.MatchBar,
					Toast = layout.Toast,
					Popup = layout.Popup,
					Victory = layout.Victory,
					Frenzy = layout.Frenzy,
					Celebration = layout.Celebration,
				}
			do
				if not inside(r, w, h) then
					error(`{label} sai da tela: {r.X0},{r.Y0} - {r.X1},{r.Y1} (área {w}x{h})`)
				end
			end
		end)

		t.test(`{name}: progresso da run em cima no centro (faixa da barra do Roblox), dentro da tela`, function()
			local r = layout.Timer
			t.truthy(r.Y0 >= -c.TopbarInset) -- não sai por cima da tela
			t.truthy(r.X0 >= 0 and r.X1 <= w)
			t.truthy(math.abs((r.X0 + r.X1) / 2 - w / 2) <= 1.5) -- centralizado (Precise Centering)
			-- longe dos botões do Roblox: logo, menu e chat ficam à esquerda da barra. MEDIDO no print do emulador
			-- de 14/11/2026: terminam a ~210 pontos da borda esquerda da tela (folga até 220).
			t.truthy(r.X0 + device.L >= 220)
		end)

		t.test(`{name}: nada encosta (HUD, atalhos e barra da run)`, function()
			for _, bar in { matchButtons } do
				local list = table.clone(hud)
				for _, r in buttons do
					table.insert(list, r)
				end
				for _, r in bar do
					table.insert(list, r)
				end
				for i = 1, #list do
					for j = i + 1, #list do
						-- a barra da run tem escala própria (MatchScale): o espaço entre UPGRADES e LOBBY segue ela
						local tolerance = c.Gap * math.min(s, layout.MatchScale) - 0.01
						if UiLayout.intersects(list[i], list[j], tolerance) then
							error(`elementos {i} e {j} encostam`)
						end
					end
				end
			end
		end)

		t.test(`{name}: hotbar dos elementos: canto direito, do tamanho do polegar, sem encostar em nada`, function()
			t.equal(#layout.Elements, #ElementConfig.List)
			local others = { layout.Cash, layout.Gems, layout.Timer, layout.MatchBar }
			for _, r in buttons do
				table.insert(others, r)
			end
			for _, r in matchButtons do
				table.insert(others, r)
			end
			for i, r in layout.Elements do
				t.truthy(inside(r, w, h))
				t.truthy(r.X0 >= w / 2) -- lado direito
				t.truthy(r.X1 - r.X0 >= c.MinTouch and r.Y1 - r.Y0 >= c.MinTouch)
				for _, o in others do
					if UiLayout.intersects(r, o, gap - 0.01) then
						error(`elemento {i} encosta em outro elemento`)
					end
				end
				for j, other in layout.Elements do
					if i ~= j and UiLayout.intersects(r, other, gap - 0.01) then
						error(`elementos {i} e {j} encostam`)
					end
				end
				-- ícone em cima (50%) e nome embaixo (34%), como os atalhos
				for _, d in ElementConfig.List do
					if not textFits(d.Short, (r.X1 - r.X0) - 6, (r.Y1 - r.Y0) * 0.34) then
						error(`nome "{d.Short}" não cabe no botão`)
					end
				end
			end
			-- em cima na ordem das teclas (1, 2, 3) e centralizada na altura
			for i = 2, #layout.Elements do
				t.truthy(layout.Elements[i].Y0 > layout.Elements[i - 1].Y1)
			end
			local first, last = layout.Elements[1], layout.ElementBars[#layout.ElementBars]
			t.truthy(math.abs((first.Y0 + last.Y1) / 2 - h / 2) <= 1.5 or first.Y0 <= c.Margin + 0.5)
			-- na tela inteira do toque: longe do analógico
			if device.Touch then
				local stick = UiLayout.touchZones(device.W, device.H, 8)[1]
				for _, r in layout.Elements do
					t.falsy(UiLayout.intersects(shifted(r, device.L, top), stick))
				end
			end
		end)

		t.test(`{name}: mini barra de nível embaixo de cada elemento: na tela, sem encostar, "LV 5" cabe`, function()
			t.equal(#layout.ElementBars, #layout.Elements)
			local others = { layout.Cash, layout.Gems, layout.Timer, layout.MatchBar }
			for _, r in buttons do
				table.insert(others, r)
			end
			for i, bar in layout.ElementBars do
				local button = layout.Elements[i]
				t.truthy(inside(bar, w, h))
				t.truthy(bar.Y0 >= button.Y1) -- embaixo do próprio botão
				t.truthy(math.abs(bar.X0 - button.X0) < 0.5 and math.abs(bar.X1 - button.X1) < 0.5)
				for _, o in others do
					if UiLayout.intersects(bar, o, 0) then
						error(`barra de nível {i} encosta em outro elemento`)
					end
				end
				for j, other in layout.Elements do
					if UiLayout.intersects(bar, other, 0) and i ~= j then
						error(`barra de nível {i} encosta no elemento {j}`)
					end
				end
				for j, other in layout.ElementBars do
					if i ~= j and UiLayout.intersects(bar, other, gap - 0.01) then
						error(`barras de nível {i} e {j} encostam`)
					end
				end
				local bw, bh = (bar.X1 - bar.X0) * 0.9, (bar.Y1 - bar.Y0) * 0.9
				t.truthy(textFits(`LV {ElementConfig.MaxLevel}`, bw, bh))
				t.truthy(textFits("MAX", bw, bh))
			end
		end)

		t.test(`{name}: janelas cabem na tela (com o ajuste automático)`, function()
			for _, size in { c.Window, c.UpgradeWindow, c.PartyWindow } do
				local scale = UiLayout.windowScale(w, h, size, c)
				t.truthy(size.W * scale <= w - 2 * c.Margin + 0.5)
				t.truthy(size.H * scale <= h - 2 * c.Margin + 0.5)
				-- e os botões das janelas continuam do tamanho do polegar
				if 88 * scale < c.MinTouch then
					error(`botões da janela ficam com {88 * scale}px`)
				end
			end
		end)

		t.test(`{name}: textos dos botões cabem sem cortar (fonte >= {c.MinTextSize}px)`, function()
			-- rótulo do Style.button: 86% da largura e 60% da altura; legenda dos atalhos: largura - 6 e 34%
			local function buttonFits(text, size)
				local ms = layout.MatchScale
				return textFits(text, size.W * ms * 0.86, size.H * ms * 0.6)
			end
			for text, size in
				{
					["⬆️ UPGRADES"] = c.UpgradesButton,
					["🏠 LOBBY"] = c.LobbyButton,
					["SURE?"] = c.LobbyButton,
				}
			do
				if not buttonFits(text, size) then
					error(`"{text}" não cabe no botão`)
				end
			end
			for _, caption in { "SHOP", "SPIN", "GIFT", "CLASS" } do
				if not textFits(caption, (c.IconButton.W - 6) * s, c.IconButton.H * 0.34 * s) then
					error(`legenda "{caption}" não cabe no atalho`)
				end
			end
			-- progresso da run no relógio (o nome do mapa fica na linha de baixo)
			if not textFits("100% EATEN", (c.Timer.W - 24) * layout.TimerScale, 38 * layout.TimerScale) then
				error("progresso não cabe no relógio")
			end
			for _, map in MapConfig do
				if
					not textFits(map.DisplayName, (c.Timer.W - 24) * layout.TimerScale, c.TextRow * layout.TimerScale)
				then
					error(`nome do mapa "{map.DisplayName}" não cabe no relógio`)
				end
			end
		end)

		t.test(`{name}: áreas da cidade: nome da área, FRENZY e comemoração cabem sem cortar`, function()
			-- nome da área no lugar do relógio (título de 38) e a linha "AREA 2 OF 5" (a barra mostra quanto falta)
			for _, plan in CityPlans do
				for _, zone in plan.Zones do
					if not textFits(zone.Name, (c.Timer.W - 24) * layout.TimerScale, 38 * layout.TimerScale) then
						error(`nome da área "{zone.Name}" não cabe`)
					end
					if
						not textFits(
							`NEXT: {zone.Name}  →`,
							layout.Celebration.X1 - layout.Celebration.X0 - 40 * s,
							40 * s
						)
					then
						error(`"NEXT: {zone.Name}" não cabe na comemoração`)
					end
					-- aviso ao encostar na barreira de uma área bloqueada
					if
						not textFits(
							`NEED TO CLEAN {zone.Name} FIRST`,
							layout.Toast.X1 - layout.Toast.X0,
							layout.Toast.Y1 - layout.Toast.Y0
						)
					then
						error(`aviso "NEED TO CLEAN {zone.Name} FIRST" não cabe`)
					end
				end
			end
			t.truthy(textFits("AREA 5/5 • 100%", (c.Timer.W - 24) * layout.TimerScale, c.TextRow * layout.TimerScale))
			-- avisos dos desastres
			local toastW, toastH = layout.Toast.X1 - layout.Toast.X0, layout.Toast.Y1 - layout.Toast.Y0
			if not textFits("TOO STRONG! DESTROY SMALLER THINGS FIRST", toastW, toastH) then
				error("aviso de construção forte demais não cabe")
			end
			for _, d in ElementConfig.List do
				if not textFits(`{d.Name} LV {ElementConfig.MaxLevel}!`, toastW, toastH) then
					error(`aviso de nível do "{d.Name}" não cabe`)
				end
			end
			local fr = layout.Frenzy
			t.truthy(textFits("⚡ FRENZY 20s", (fr.X1 - fr.X0) * 0.86, (fr.Y1 - fr.Y0) * 0.6))
			local cel = layout.Celebration
			local cs = (cel.X1 - cel.X0) / c.Celebration.W
			-- CONTINUE: na tela, do tamanho do polegar, sem encostar na barra da run nem no painel
			local cont = layout.Continue
			t.truthy(inside(cont, w, h))
			t.truthy(cont.Y1 - cont.Y0 >= c.MinTouch)
			t.falsy(UiLayout.intersects(cont, layout.MatchBar, 1))
			t.truthy(cont.Y0 >= cel.Y1)
			t.truthy(textFits("CONTINUE ▶", (cont.X1 - cont.X0) * 0.86, (cont.Y1 - cont.Y0) * 0.6))
			t.truthy(textFits("AREA CLEARED!", (cel.X1 - cel.X0) * 0.9, 80 * cs))
			for i, chip in layout.Chips do
				t.truthy(inside(chip, w, h))
				t.truthy(chip.X0 >= cel.X0 and chip.X1 <= cel.X1 and chip.Y0 >= cel.Y0 and chip.Y1 <= cel.Y1)
				for _, text in { "+999 💎", "+$9.999", "⚡ FRENZY 20s" } do
					t.truthy(textFits(text, (chip.X1 - chip.X0) * 0.9, (chip.Y1 - chip.Y0) * 0.6))
				end
				for j = i + 1, #layout.Chips do
					t.falsy(UiLayout.intersects(chip, layout.Chips[j], 1))
				end
			end
			-- o FRENZY fica logo abaixo do progresso, sem encostar nele
			t.truthy(layout.Frenzy.Y0 >= layout.Timer.Y1)
		end)

		t.test(`{name}: CREATE PARTY: textos cabem na escala da janela`, function()
			local ws = UiLayout.windowScale(w, h, c.PartyWindow, c)
			local p = UiLayout.partyWindow(c)
			local function fits(text, r, wFrac, hFrac)
				return textFits(text, (r.X1 - r.X0) * ws * wFrac, (r.Y1 - r.Y0) * ws * hFrac)
			end
			-- cartão do mapa: linha do capítulo (32) e nome (40), largura menos 24
			local cardW = p.MapCard.X1 - p.MapCard.X0 - 24
			for index, map in MapConfig do
				for _, text in { `{map.Icon} CHAPTER {index}`, `🔒 {map.RequiredWins} WINS NEEDED`, map.DisplayName } do
					if not textFits(text, cardW * ws, 32 * ws) then
						error(`"{text}" não cabe no cartão do mapa`)
					end
				end
			end
			-- dificuldade: nome em cima (44) e caveiras/cadeado embaixo (28), largura menos 12
			local dw = (c.DifficultyButton.W - 12) * ws
			for _, d in DifficultyConfig do
				t.truthy(textFits(d.Name, dw, 40 * ws))
				t.truthy(textFits(`🔒 {d.RequiredWins} WINS`, dw, c.TextRow * ws))
				t.truthy(textFits(string.rep("💀", d.Skulls), dw, c.TextRow * ws))
			end
			for text, r in { BACK = p.Back, CREATE = p.Create, ["-"] = p.Minus, ["+"] = p.Plus, ["4"] = p.Size } do
				t.truthy(fits(text, r, 0.86, 0.6))
			end
			t.truthy(fits("PARTY", p.SizeLabel, 1, 0.5))
			t.truthy(fits("SAVED RUNS", p.SavedTitle, 1, 1))
			-- card de run salva
			local card = p.SavedCard
			local longest = ""
			for _, map in MapConfig do
				local text = `{map.Icon} {map.DisplayName}`
				if utf8.len(text) :: number > utf8.len(longest) :: number then
					longest = text
				end
			end
			t.truthy(fits(longest, card.Title, 1, 1))
			t.truthy(fits("⏳ 6d 23h left", card.Expires, 1, 1))
			t.truthy(fits("🍔 99%", card.ProgressTag, 0.9, 1))
			for _, d in DifficultyConfig do
				t.truthy(fits(d.Name, card.DifficultyTag, 0.9, 1))
			end
			t.truthy(fits("LOAD GAME", card.Load, 0.86, 0.6))
		end)

		if device.Touch then
			t.test(`{name}: nenhum botão na área do pulo`, function()
				local zones = { UiLayout.touchZones(device.W, device.H, c.TouchPad)[2] }
				-- confere nas duas referências possíveis dos controles de toque (tela inteira e área abaixo da barra)
				local function check(r, label)
					for _, offset in { { device.L, top }, { device.L, 0 } } do
						local onScreen = shifted(r, offset[1], offset[2])
						for zi, zone in zones do
							if UiLayout.intersects(onScreen, zone) then
								error(`{label} fica na área do pulo ({zi})`)
							end
						end
					end
				end
				for i, r in buttons do
					check(r, `atalho {i}`)
				end
				for i, r in matchButtons do
					check(r, `botão da run {i}`)
				end
			end)
		end
	end

	t.test("janela: cabeçalho comporta o botão X; abas cabem na largura", function()
		t.truthy(c.CloseButton.H <= c.HeaderH)
		t.truthy(c.TabCount * c.Tab.W + (c.TabCount + 1) * c.Gap <= c.Window.W - c.Gap * 2)
	end)

	t.test("janela: área de cards comporta um card inteiro", function()
		local content = c.Window.H - c.HeaderH - c.Tab.H - 4 * c.Gap
		t.truthy(c.Card.H <= content)
		t.truthy(4 * c.Card.W + 5 * c.Gap <= c.Window.W)
	end)

	t.test("card: legenda acima do botão de preço (nada encosta dentro do card)", function()
		-- Screens.card: legenda de 138 a 178; botão começa em Card.H - 10 - CardButton.H
		t.truthy(178 + 4 <= c.Card.H - 10 - c.CardButton.H)
	end)

	t.test("upgrades: 4 cards numa fileira abaixo do cabeçalho", function()
		t.truthy(4 * c.Card.W + 5 * c.Gap <= c.UpgradeWindow.W)
		t.truthy(c.HeaderH + c.Gap + c.Card.H + c.Gap <= c.UpgradeWindow.H)
	end)

	t.test("CREATE PARTY: tudo dentro da janela, abaixo do cabeçalho, e nenhum botão encosta", function()
		local p = UiLayout.partyWindow(c)
		local W, H = c.PartyWindow.W, c.PartyWindow.H
		local buttons = { p.Prev, p.Next, p.Minus, p.Plus, p.Back, p.Create }
		for _, r in p.Difficulty do
			table.insert(buttons, r)
		end
		local all = table.clone(buttons)
		for _, r in { p.MapCard, p.SizeLabel, p.Size, p.SavedTitle, p.SavedList } do
			table.insert(all, r)
		end
		for i, r in all do
			if r.X0 < c.Gap or r.X1 > W - c.Gap or r.Y0 < c.HeaderH or r.Y1 > H - 8 then
				error(`elemento {i} sai da janela: {r.X0},{r.Y0} - {r.X1},{r.Y1}`)
			end
			for j = i + 1, #all do
				if UiLayout.intersects(r, all[j], c.Gap - 0.01) then
					error(`elementos {i} e {j} da CREATE PARTY encostam`)
				end
			end
		end
		-- a coluna das runs salvas comporta um card inteiro
		t.truthy(p.SavedList.X1 - p.SavedList.X0 >= c.SavedCard.W)
		t.truthy(p.SavedList.Y1 - p.SavedList.Y0 >= c.SavedCard.H)
	end)

	t.test("CREATE PARTY: card de run salva sem nada encostando e com linhas >= TextRow", function()
		local card = UiLayout.partyWindow(c).SavedCard
		local list = { card.Title, card.With, card.DifficultyTag, card.ProgressTag, card.Expires, card.Load }
		for i, r in list do
			t.truthy(r.X0 >= 0 and r.X1 <= c.SavedCard.W and r.Y0 >= 0 and r.Y1 <= c.SavedCard.H)
			t.truthy(r.Y1 - r.Y0 >= c.TextRow)
			for j = i + 1, #list do
				if UiLayout.intersects(r, list[j]) then
					error(`partes {i} e {j} do card encostam`)
				end
			end
		end
	end)

	t.test("recompensas: 7 dias numa fileira e o resgate abaixo", function()
		t.truthy(7 * c.DayTile.W + 8 * c.Gap <= c.Window.W)
		local content = c.Window.H - c.HeaderH
		t.truthy(c.Gap + c.DayTile.H + c.Gap * 2 + c.WeeklyPanel.H + c.Gap <= content)
		t.truthy(c.ClaimButton.W + c.WeeklyPanel.W + 3 * c.Gap * 2 <= c.Window.W)
	end)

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
