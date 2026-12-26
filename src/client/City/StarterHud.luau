--!strict
-- Atalho do Starter Pack embaixo das DAILY GOALS: icone e titulo estaveis, com preco ou previa.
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
local OfferPalette = require(Shared.Config.OfferPalette)
local ProductConfig = require(Shared.Config.ProductConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)

local Menu = require(script.Parent.Parent.Ui.Menu)
local Motion = require(script.Parent.Parent.Ui.Motion)
local HudFx = require(script.Parent.Parent.Ui.HudFx)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local OfferMedallion = require(script.Parent.Parent.Ui.OfferMedallion)
local Style = require(script.Parent.Parent.Ui.Style)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local look = UiConfig.StarterHud
local icons = MonetizationConfig.Icons
local PW = 536
local StarterCard = require(script.Parent.Parent.Ui.StarterCard)

local StarterHud = {}

-- Retângulo (espaço AbsolutePosition) de tudo que está visível dentro de `object`; nil = nada visível.
local function visibleBox(object: Instance, skip: Instance, box: UiLayout.Rect?): UiLayout.Rect?
	-- o EVOLVE entra à parte em blocked(), sem a batida (senão o lugar seria recalculado a cada pulso)
	if object == skip or object.Name == "Evolve" or (object:IsA("GuiObject") and not object.Visible) then
		return box
	end
	if object:IsA("GuiObject") and object.AbsoluteSize.X > 0 and object.AbsoluteSize.Y > 0 then
		local p, s = object.AbsolutePosition, object.AbsoluteSize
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

local function owned(): boolean
	local text = localPlayer:GetAttribute("Perks")
	if type(text) ~= "string" then
		return false
	end
	local ok, perks = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return ok and type(perks) == "table" and perks.Starter == true
end

local function product(): any
	for _, item in ProductConfig do
		if item.Key == MonetizationConfig.Starter.Key then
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

	-- Conserva o mesmo disco clicavel e a mesma caixa usada pela busca de espaco.
	local W, H, TOP = look.W, look.H, look.Top
	local holder = Menu.frame(gui, 0, 0, W + 12, H + 32 + TOP)
	holder.Name = "StarterButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Hud.button(holder, "starterMedal", 6, TOP + 6, W, -1, function()
		if window.IsOpen() then
			window.Close()
		else
			window.Open()
		end
	end)
	button.Name = "StarterPack"
	button.ZIndex = 6
	OfferMedallion.mount(button, holder, gui, W, OfferPalette.Starter.Medal)
	local iconSize = 92
	local icon = Menu.icon(button, icons.StarterPack, W / 2, H * 0.54, iconSize)
	icon.ZIndex = 8
	local priceTag = Hud.price(button, 124, H - 28, "", available)
	StarterCard.bindPrice(priceTag, available, "")
	local nameplate = Hud.block(button, "Nameplate", "starterTitle", 4, -15, W - 8, 49, 12, 9)
	local tag = Style.heavy("Title", "STARTER\nPACK", 25)
	tag.TextColor3 = Color3.fromHex(OfferPalette.Starter.TitleInk)
	tag.TextWrapped = false
	tag.LineHeight = 0.87
	tag.Size = UDim2.new(1, -8, 1, 0)
	tag.Position = UDim2.fromOffset(4, 0)
	tag.ZIndex = 11
	tag.Parent = nameplate
	OfferMedallion.move(icon, tag, nameplate)

	-- lugar: procura por varredura (não por conta fixa) o ponto livre mais perto de "embaixo das DAILY GOALS, encostado
	-- na direita". Evita tudo que o HUD mostra (UiConfig.LevelUp.Avoid), o EVOLVE (mesmo escondido), o SKIP EVOLVE e, no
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
		local base = Vector2.new(holder.Size.X.Offset, holder.Size.Y.Offset)
		local ideal =
			Style.compact(math.clamp(Style.hudScale(gui) * look.Grow, look.MinScale, look.MaxScale), look.MinScale)
		local floor = look.MinScale
		-- o STARTER segue o SKIP, mas com o corte geral (20%), não o do SKIP (30%)
		local skipBack = UiConfig.Shrink.General / UiConfig.Shrink.Shop
		-- mesmo tamanho do botão SKIP EVOLVE (celular e PC) (a caixa dele tem a mesma largura de desenho que a nossa)
		local skip = playerGui:FindFirstChild("TornadoHud")
		skip = skip and skip:FindFirstChild("SkipEvolveBox")
		if skip and skip:IsA("GuiObject") then
			local reference = skip:GetAttribute("StarterReferenceScale")
			if UserInputService.TouchEnabled and skip.AbsoluteSize.X > 0 then
				ideal = skip.AbsoluteSize.X / base.X * skipBack
				floor = ideal
			elseif type(reference) == "number" then
				ideal = reference * skip.Size.X.Offset / base.X * skipBack
				floor = ideal
			end
		end
		local k = ideal
		local spot
		while true do
			local w, h = base.X * k, base.Y * k
			spot = search(rects, center, w, h, target - Vector2.new(w, 0), size, origin)
			if spot or k <= floor then
				break
			end
			k = math.max(k - 0.05, floor)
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
	-- o HUD muda (metas, fichas, EVOLVE, SKIP): confere o conjunto a cada meio segundo, barato (só compara a assinatura)
	task.spawn(function()
		local last = ""
		while gui.Parent do
			local parts = {}
			for _, rect in if holder.Visible then blocked() else {} do
				table.insert(
					parts,
					`{math.floor(rect.X0)},{math.floor(rect.Y0)},{math.floor(rect.X1)},{math.floor(rect.Y1)}`
				)
			end
			local signature = table.concat(parts, ";")
			if signature ~= last then
				last = signature
				mark()
			end
			task.wait(0.5)
		end
	end)

	local expired = false
	local function sync()
		local hidden = expired or owned() or localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
		holder.Visible = not hidden -- Visible, não Enabled: o Menu.focus liga/desliga a ScreenGui (senão o botão volta com a janela aberta)
		mark()
		if hidden and window.IsOpen() then
			window.Close()
		end
	end
	localPlayer:GetAttributeChangedSignal("Perks"):Connect(sync)
	localPlayer:GetAttributeChangedSignal(RewardsConfig.TutorialFlag):Connect(sync)
	sync()

	-- 15 min na tela (só conta visível); nos últimos 30 s aparece a contagem embaixo do botão
	local timer = Style.heavy("Title", "", 22)
	timer.Name = "Timer"
	timer.Size = UDim2.fromOffset(W, 26)
	timer.Position = UDim2.fromOffset(6, TOP + H + 6)
	timer.ZIndex = 11
	timer.Visible = false
	timer.Parent = holder
	task.spawn(function()
		local shown, last = 0, os.clock()
		while gui.Parent and not expired do
			task.wait(0.25)
			local now = os.clock()
			if holder.Visible then
				shown += now - last
			end
			last = now
			local left = math.ceil(look.Seconds - shown)
			timer.Visible = left <= look.TimerSeconds
			timer.Text = string.format("0:%02d", math.max(left, 0))
			if left <= 0 then
				expired = true
				sync()
			end
		end
	end)
end

return StarterHud
