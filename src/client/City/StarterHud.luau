--!strict
-- Atalho do Starter Pack embaixo das DAILY GOALS: icone e titulo estaveis, com preco ou previa.
-- Embaixo dele, no mesmo estilo, o proximo degrau do FOREVER XP (2x, 3x, 5x...): comprou, mostra o seguinte.
-- A area de toque e a busca de espaco sao as mesmas durante o jogo.

local MarketplaceService = game:GetService("MarketplaceService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Prices = require(Shared.Logic.Prices)
local UiLayout = require(Shared.Logic.UiLayout)

local Menu = require(script.Parent.Parent.Ui.Menu)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local HudFx = require(script.Parent.Parent.Ui.HudFx)
local Style = require(script.Parent.Parent.Ui.Style)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local look = UiConfig.StarterHud
local icons = MonetizationConfig.Icons
local PW = 536
local SWAY = 3 -- px
local LOOK = 1 -- s entre conferidas
local StarterCard = require(script.Parent.Parent.Ui.StarterCard)

local StarterHud = {}

-- Retângulo (espaço AbsolutePosition) de tudo que está visível dentro de `object`; nil = nada visível.
local function visibleBox(object: Instance, skip: Instance, box: UiLayout.Rect?): UiLayout.Rect?
	if not object:IsA("GuiObject") then -- perf: UICorner, UIStroke e afins não têm nada desenhado dentro
		return box
	end
	-- o EVOLVE entra à parte em blocked(), sem a batida (senão o lugar seria recalculado a cada pulso)
	if object == skip or object.Name == "Evolve" or not object.Visible then
		return box
	end
	local s = object.AbsoluteSize
	if s.X > 0 and s.Y > 0 then
		local p = object.AbsolutePosition
		if box then -- perf: cresce a mesma caixa em vez de criar uma tabela por descendente
			box.X0, box.Y0 = math.min(box.X0, p.X), math.min(box.Y0, p.Y)
			box.X1, box.Y1 = math.max(box.X1, p.X + s.X), math.max(box.Y1, p.Y + s.Y)
		else
			box = UiLayout.rect(p.X, p.Y, s.X, s.Y)
		end
	end
	for _, child in object:GetChildren() do
		box = visibleBox(child, skip, box)
	end
	return box
end

local localPlayer = Players.LocalPlayer

local function perks(): any
	local text = localPlayer:GetAttribute("Perks")
	if type(text) ~= "string" then
		return {}
	end
	local ok, value = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return if ok and type(value) == "table" then value else {}
end

local function owned(): boolean
	return perks().Starter == true
end

local function product(key: string?): any
	local wanted = key or MonetizationConfig.Starter.Key
	for _, item in ProductConfig do
		if item.Key == wanted then
			return item
		end
	end
	return nil
end

local function buy()
	local item = product()
	if item and item.ProductId ~= 0 then
		MarketplaceService:PromptProductPurchase(localPlayer, item.ProductId)
	else
		InterfaceController.toast("COMING SOON")
	end
end

function StarterHud.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarterHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- abaixo da janela OBJECTS (WindClient, 2)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local offer = product()
	local available = offer ~= nil and offer.ProductId ~= 0
	local window = Menu.window(
		"STARTER PACK",
		icons.StarterPack,
		{ { Name = "PACK", Icon = icons.StarterPack, Height = 392 } },
		760,
		516 -- 392 do cartão + cabeçalho: sem sobra embaixo, a janela fica maior no celular
	)
	local pane = window.Panes[1]
	window.OnOpen = function()
		Menu.clear(pane)
		local item = product()
		local have = owned()
		local onSale = not have and item ~= nil and item.ProductId ~= 0
		StarterCard.draw(pane, have, onSale, function(card)
			local theme = if onSale then "shopBuy" elseif have then "shopOwned" else "shopBlocked"
			local button = Menu.button(card, theme, PW / 2 - 120, 312, 240, 50, 11, if onSale then buy else nil)
			local caption = if have then "OWNED" elseif onSale then "" else "COMING SOON"
			local label = Menu.label(button, 120, Menu.mid(50), caption, 17)
			Menu.fitText(label, 230)
			label.TextScaled = true
			Style.shopCaption(label, onSale)
			if have then
				Style.ownedCaption(label)
			elseif onSale then
				StarterCard.bindPrice(label, true, "BUY  ")
			end
			return button
		end)
	end

	-- faixa deitada, no estilo da FREE SKIN: ícone grande saindo pela esquerda, nome à direita e preço no selo do canto
	local BW, BH, PAD = 256, 96, 40 -- PAD = sobra para o ícone passar da borda
	local ROW, GAP = 20 + BH, 32 -- 20 em cima: selo do preço; GAP: a contagem do STARTER fica nele
	local holder = Menu.frame(gui, 0, 0, BW + PAD + 12, ROW + GAP) -- 12 à direita: selo do preço
	holder.Name = "StarterButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local function banner(name: string, theme: string, image: string, text: string, onSale: boolean, click: () -> ())
		local row = Menu.frame(holder, 0, 0, BW + PAD + 12, ROW)
		row.Name = name
		-- o ícone e o selo passam da borda do botão: esta área, atrás dele, faz essas sobras clicarem também
		local around = Instance.new("TextButton")
		around.Name = "Around"
		around.Text = ""
		around.BackgroundTransparency = 1
		around.Size = UDim2.fromScale(1, 1)
		around.ZIndex = 1
		around.Activated:Connect(click)
		around.Parent = row
		local button = Hud.button(row, theme, 0, 0, BH, UiConfig.LowPoly.Radius, click)
		button.Name = "Banner"
		button.ZIndex = 6
		button.Size = UDim2.fromOffset(BW, BH)
		button.Position = UDim2.fromOffset(PAD + BW / 2, 20 + BH / 2)
		MenuFx.mark(button, image)
		HudFx.sheen(button, UiConfig.LowPoly.Radius, 5)
		local icon = Menu.icon(button, image, 22, BH / 2 - 4, 128)
		icon.Rotation = -8
		icon.ZIndex = 8
		HudFx.enter(icon)
		HudFx.idle(icon)
		local tag = Style.heavy("Title", text, 28)
		tag.TextWrapped = false
		tag.LineHeight = 0.9
		tag.Position = UDim2.fromOffset(90, 26)
		tag.Size = UDim2.fromOffset(BW - 98, 60)
		tag.ZIndex = 11
		tag.Parent = button
		local pill =
			Hud.block(button, "Price", if onSale then "robux" else "offerBlocked", BW - 92, -18, 104, 42, -1, 12)
		local price = Menu.label(pill, 52, 20, "", 26)
		Menu.fitText(price, 90)
		price.TextScaled = true
		price.ZIndex = 13
		return row, tag, price
	end
	local starterRow, _, starterPrice = banner(
		"StarterPack",
		"blue",
		icons.StarterPack,
		"STARTER\nPACK",
		available,
		function()
			if window.IsOpen() then
				window.Close()
			else
				window.Open()
			end
		end
	)
	StarterCard.bindPrice(starterPrice, available, "")

	-- próximo degrau do FOREVER XP que dá para comprar (nil = já tem todos ou sem produto)
	local forever: any = nil
	local foreverRow, foreverTag, foreverPrice = banner("ForeverXp", "orange", icons.Xp, "", true, function()
		if forever then
			MarketplaceService:PromptProductPurchase(localPlayer, forever.ProductId)
		end
	end)
	local function syncForever()
		local step = MonetizationConfig.Forever[(tonumber(perks().Forever) or 0) + 1]
		local item = step and product(step.Key)
		forever = if item and item.ProductId ~= 0 then item else nil
		if step and forever then
			foreverTag.Text = `{step.Mult}x XP\nFOREVER`
			local quote = ReplicatedStorage:GetAttribute(Prices.attr(step.Key))
			foreverPrice.Text = `{Style.Robux} {Prices.label(quote, forever.PriceLabel)}`
		end
	end
	ReplicatedStorage.AttributeChanged:Connect(function(name)
		if forever and name == Prices.attr(forever.Key) then
			syncForever()
		end
	end)
	-- empilha as faixas visíveis; `both` = false: só a primeira (tela sem espaço para as duas)
	local starterOn = false
	local function stack(both: boolean)
		starterRow.Visible = starterOn
		foreverRow.Visible = forever ~= nil and (both or not starterOn)
		foreverRow.Position = UDim2.fromOffset(0, if starterOn then ROW + GAP else 0)
		local rows = (if starterRow.Visible then 1 else 0) + (if foreverRow.Visible then 1 else 0)
		holder.Size = UDim2.fromOffset(holder.Size.X.Offset, math.max(rows, 1) * (ROW + GAP))
	end

	local SKIP_REF = look.W + 12 -- largura do selo redondo antigo: a escala continua a mesma do SKIP LVL
	-- lugar: procura por varredura (não por conta fixa) o ponto livre mais perto de "embaixo das DAILY GOALS, encostado
	-- na direita". Evita tudo que o HUD mostra (UiConfig.LevelUp.Avoid), o EVOLVE (mesmo escondido), o SKIP LVL e, no
	-- toque, o analógico e o pulo. Tenta a escala cheia e vai encolhendo até MinScale; sem vão, fica no ponto-alvo.
	local function blocked(): { UiLayout.Rect }
		local rects = {}
		for _, name in UiConfig.LevelUp.Avoid do
			local other = playerGui:FindFirstChild(name)
			if other and other ~= gui and other:IsA("ScreenGui") and other.Enabled then
				for _, child in other:GetChildren() do
					local box = visibleBox(child, gui, nil)
					if box then
						table.insert(rects, box)
					end
				end
			end
		end
		local hud = playerGui:FindFirstChild("TornadoHud")
		local evolve = hud and hud:FindFirstChild("Evolve", true)
		if evolve and evolve:IsA("GuiObject") and evolve.AbsoluteSize.X > 0 then
			local at, area = HudFx.rest(evolve)
			table.insert(rects, UiLayout.rect(at.X, at.Y, area.X, area.Y))
		end
		if UserInputService.TouchEnabled then
			local view = (Workspace.CurrentCamera :: Camera).ViewportSize
			local inset = GuiService:GetGuiInset()
			-- só o analógico (zona 1): o jogo não tem botão de pulo, o canto é do SKILL/PULL (que são obstáculos do PvpHud)
			for _, zone in { UiLayout.touchZones(view.X, view.Y, UiConfig.TouchPad)[1] } do
				table.insert(
					rects,
					{ X0 = zone.X0 - inset.X, Y0 = zone.Y0 - inset.Y, X1 = zone.X1 - inset.X, Y1 = zone.Y1 - inset.Y }
				)
			end
		end
		return rects
	end

	local function search(
		rects: { UiLayout.Rect },
		center: UiLayout.Rect,
		w: number,
		h: number,
		target: Vector2,
		size: Vector2,
		origin: Vector2
	)
		local best, bestScore = nil, math.huge
		local touch = UserInputService.TouchEnabled
		local step = if touch then look.Step / 2 else look.Step -- celular: vão apertado, passo fino
		local gap = if touch then 4 else look.Gap
		local spot = UiLayout.rect(0, 0, w, h)
		for y = origin.Y, origin.Y + size.Y - h, step do
			for x = origin.X, origin.X + size.X - w, step do
				-- perf: a nota vem antes; só confere colisão onde o ponto ainda pode ganhar do melhor
				local score = (Vector2.new(x, y) - target).Magnitude
				if score >= bestScore then
					continue
				end
				spot.X0, spot.Y0, spot.X1, spot.Y1 = x, y, x + w, y + h
				local free = true
				for _, other in rects do
					if UiLayout.intersects(spot, other, gap) then
						free = false
						break
					end
				end
				if free then
					if UiLayout.intersects(spot, center) then
						score += 10000 -- só entra no meio (onde fica o tornado) se não houver outro lugar
					end
					if score < bestScore then
						best, bestScore = Vector2.new(x, y), score
					end
				end
			end
		end
		return best
	end

	local function place()
		local origin, size = gui.AbsolutePosition, gui.AbsoluteSize
		local rects = blocked()
		-- ponto-alvo: embaixo da coluna do BuffHud (última meta/ficha visível), encostado na direita
		local target = Vector2.new(origin.X + size.X - look.Gap, origin.Y + look.Gap)
		local buff = playerGui:FindFirstChild("BuffHud")
		local column = buff and buff:FindFirstChild("Column")
		local bottom = origin.Y + look.Gap
		if column and column:IsA("GuiObject") then
			bottom = column.AbsolutePosition.Y
			for _, child in column:GetChildren() do
				if child:IsA("GuiObject") and child.Visible then
					bottom = math.max(bottom, child.AbsolutePosition.Y + child.AbsoluteSize.Y)
				end
			end
			target = Vector2.new(column.AbsolutePosition.X + column.AbsoluteSize.X, bottom + look.Gap)
		end
		-- celular: encostado na direita, logo abaixo das metas (QUESTS), se elas estiverem na tela
		local quest = playerGui:FindFirstChild("QuestHud")
		quest = quest and quest:FindFirstChild("Panel")
		if quest and quest:IsA("GuiObject") and quest.Visible then
			target = Vector2.new(
				origin.X + size.X - look.Gap,
				math.max(target.Y, quest.AbsolutePosition.Y + quest.AbsoluteSize.Y + 4)
			)
		end
		if UserInputService.TouchEnabled then
			target = Vector2.new(target.X, math.max(origin.Y, target.Y - look.TouchRaise))
		end
		local c = look.Center -- caixa do meio da tela (onde fica o tornado), em fração da tela
		local center = UiLayout.rect(
			origin.X + size.X * c[1],
			origin.Y + size.Y * c[2],
			size.X * (c[3] - c[1]),
			size.Y * (c[4] - c[2])
		)
		stack(true)
		local base = Vector2.new(holder.Size.X.Offset, holder.Size.Y.Offset)
		local ideal =
			Style.compact(math.clamp(Style.hudScale(gui) * look.Grow, look.MinScale, look.MaxScale), look.MinScale)
		local floor = look.MinScale
		-- o STARTER segue o SKIP, mas com o corte geral (20%), não o do SKIP (30%)
		local skipBack = UiConfig.Shrink.General / UiConfig.Shrink.Shop
		-- mesmo tamanho do botão SKIP LVL (celular e PC) (a caixa dele tem a mesma largura de desenho que a nossa)
		local skip = playerGui:FindFirstChild("TornadoHud")
		skip = skip and skip:FindFirstChild("SkipEvolveBox")
		if skip and skip:IsA("GuiObject") then
			local reference = skip:GetAttribute("StarterReferenceScale")
			if UserInputService.TouchEnabled and skip.AbsoluteSize.X > 0 then
				ideal = skip.AbsoluteSize.X / SKIP_REF * skipBack
				floor = ideal
			elseif type(reference) == "number" then
				ideal = reference * skip.Size.X.Offset / SKIP_REF * skipBack
				floor = ideal
			end
		end
		local k = ideal
		local spot
		while true do
			local w, h = base.X * k, base.Y * k
			spot = search(rects, center, w, h, target - Vector2.new(w, 0), size, origin)
			if spot then
				break
			elseif k > floor then
				k = math.max(k - 0.05, floor)
			elseif starterRow.Visible and foreverRow.Visible then -- as duas não cabem: fica só o STARTER
				stack(false)
				base = Vector2.new(holder.Size.X.Offset, holder.Size.Y.Offset)
				k = ideal
			else
				break
			end
		end
		scale.Scale = k
		if not spot then -- sem vão livre: fica no ponto-alvo (melhor visível do que sumir; reportar ao usuário)
			spot = Vector2.new(
				math.clamp(target.X - base.X * k, origin.X, math.max(origin.X, origin.X + size.X - base.X * k)),
				math.clamp(target.Y, origin.Y, math.max(origin.Y, origin.Y + size.Y - base.Y * k))
			)
		end
		-- muda de lugar deslizando (Motion.glide); tela de outro tamanho/origem: salta direto
		Motion.glide(
			holder,
			UDim2.fromOffset(spot.X - origin.X, spot.Y - origin.Y),
			`{size.X}x{size.Y}@{origin.X},{origin.Y}`
		)
	end

	-- recalcula no máximo 4x por segundo (a varredura não é de graça) e só quando algo do HUD mudou
	local dirty = true
	local function mark()
		dirty = true
	end
	Style.onResize(gui, mark)
	task.spawn(function()
		while gui.Parent do
			if dirty and holder.Visible then -- escondido: não procura lugar (sync marca ao voltar)
				dirty = false
				place()
			end
			task.wait(0.25)
		end
	end)
	-- o HUD muda (metas, fichas, EVOLVE, SKIP): confere o conjunto a cada LOOK segundos. Ícone balançando (até SWAY px)
	-- não conta como mudança: a varredura do lugar é cara.
	task.spawn(function()
		local last: { UiLayout.Rect } = {}
		while gui.Parent do
			if holder.Visible and gui.Enabled then -- janela aberta: a tela está escondida
				local now = blocked()
				local same = #now == #last
				for i, rect in now do
					local old = last[i]
					same = same
						and math.abs(rect.X0 - old.X0) <= SWAY
						and math.abs(rect.Y0 - old.Y0) <= SWAY
						and math.abs(rect.X1 - old.X1) <= SWAY
						and math.abs(rect.Y1 - old.Y1) <= SWAY
				end
				if not same then
					last = now
					mark()
				end
			end
			task.wait(LOOK)
		end
	end)

	local expired = false
	local function sync()
		starterOn = not (expired or owned())
		syncForever()
		stack(true)
		local hidden = localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
		holder.Visible = not hidden and (starterOn or forever ~= nil) -- Visible, não Enabled: o Menu.focus liga/desliga a ScreenGui (senão o botão volta com a janela aberta)
		mark()
		if (hidden or not starterOn) and window.IsOpen() then
			window.Close()
		end
	end
	localPlayer:GetAttributeChangedSignal("Perks"):Connect(sync)
	localPlayer:GetAttributeChangedSignal(RewardsConfig.TutorialFlag):Connect(sync)
	sync()

	-- 15 min na tela (só conta visível); nos últimos 30 s aparece a contagem embaixo do botão
	local timer = Style.heavy("Title", "", 22)
	timer.Name = "Timer"
	timer.Size = UDim2.fromOffset(BW, 26)
	timer.Position = UDim2.fromOffset(PAD, 20 + BH + 4)
	timer.ZIndex = 11
	timer.Visible = false
	timer.Parent = starterRow
	task.spawn(function()
		local shown, last = 0, os.clock()
		while gui.Parent and not expired do
			task.wait(0.25)
			local now = os.clock()
			if holder.Visible and starterOn then
				shown += now - last
			end
			last = now
			local left = math.ceil(look.Seconds - shown)
			timer.Visible = starterOn and left <= look.TimerSeconds
			timer.Text = string.format("0:%02d", math.max(left, 0))
			if left <= 0 then
				expired = true
				sync()
			end
		end
	end)
end

return StarterHud
