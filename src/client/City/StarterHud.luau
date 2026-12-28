--!strict
-- Atalho do Starter Pack embaixo das DAILY GOALS: icone e titulo estaveis, com preco ou previa.
-- Embaixo dele, no mesmo estilo, o proximo degrau do FOREVER XP (2x, 3x, 5x...): comprou, mostra o seguinte.
-- PC: faixas, num lugar livre achado por varredura. Celular: botoes quadrados embaixo de QUESTS e TOP.

local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Prices = require(Shared.Logic.Prices)
local UiLayout = require(Shared.Logic.UiLayout)

local Menu = require(script.Parent.Parent.Ui.Menu)
local PurchaseFx = require(script.Parent.Parent.Ui.PurchaseFx)
local Motion = require(script.Parent.Parent.Ui.Motion)
local PackBanner = require(script.Parent.Parent.Ui.PackBanner)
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
	-- celular: quadrados embaixo de QUESTS e TOP (escolha do usuário 26/12)
	local touch = UserInputService.TouchEnabled
	local newOffer = if touch then PackBanner.square else PackBanner.new
	local BW, BH, PAD = PackBanner.BW, PackBanner.BH, PackBanner.PAD
	local ROW, GAP = PackBanner.H, 32 -- GAP: a contagem do STARTER fica nele
	local holder = Menu.frame(gui, 0, 0, PackBanner.W, ROW + GAP)
	holder.Name = "StarterButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local starter = newOffer(
		holder,
		"StarterPack",
		"blue",
		icons.StarterPack,
		if touch then "STARTER" else "STARTER\nPACK",
		available,
		function()
			if window.IsOpen() then
				window.Close()
			else
				window.Open()
			end
		end
	)
	local starterRow, starterPrice = starter.Row, starter.Price
	StarterCard.bindPrice(starterPrice, available, "")

	-- próximo degrau do FOREVER XP que dá para comprar (nil = já tem todos ou sem produto)
	local forever: any = nil
	local foreverPack = newOffer(holder, "ForeverXp", "orange", icons.Xp, "", true, function()
		if forever then
			MarketplaceService:PromptProductPurchase(localPlayer, forever.ProductId)
		end
	end)
	local foreverRow, foreverTag, foreverPrice = foreverPack.Row, foreverPack.Title, foreverPack.Price
	local function syncForever()
		local step = MonetizationConfig.Forever[(tonumber(perks().Forever) or 0) + 1]
		local item = step and product(step.Key)
		forever = if item and item.ProductId ~= 0 then item else nil
		if step and forever then
			foreverTag.Text = if touch then `{step.Mult}x XP` else `{step.Mult}x XP\nFOREVER`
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
		if touch then -- lado a lado, nas colunas de QUESTS e TOP; uma só fica na direita
			local two = starterRow.Visible and foreverRow.Visible
			foreverRow.Position = UDim2.fromOffset(if two then UiConfig.LowPoly.GridStep else 0, 0)
			holder.Size =
				UDim2.fromOffset(PackBanner.Square + (if two then UiConfig.LowPoly.GridStep else 0), PackBanner.SquareH)
			return
		end
		foreverRow.Position = UDim2.fromOffset(0, if starterOn then ROW + GAP else 0)
		local rows = (if starterRow.Visible then 1 else 0) + (if foreverRow.Visible then 1 else 0)
		holder.Size = UDim2.fromOffset(holder.Size.X.Offset, math.max(rows, 1) * (ROW + GAP))
	end

	-- lugar: procura por varredura (não por conta fixa) o ponto livre mais perto de "embaixo das DAILY GOALS, encostado
	-- na direita". Evita tudo que o HUD mostra (UiConfig.LevelUp.Avoid), o EVOLVE (mesmo escondido) e o SKIP LVL.
	-- Tenta a escala cheia e vai encolhendo até MinScale; sem vão, fica no ponto-alvo.
	local function blocked(): { UiLayout.Rect }
		local rects = {}
		local names = table.clone(UiConfig.LevelUp.Avoid) :: { string }
		table.insert(names, "SprintHud")
		for _, name in names do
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
		local spot = UiLayout.rect(0, 0, w, h)
		for y = math.min(origin.Y, target.Y), origin.Y + size.Y - h, look.Step do
			for x = origin.X, origin.X + size.X - w, look.Step do
				-- perf: a nota vem antes; só confere colisão onde o ponto ainda pode ganhar do melhor
				local score = (Vector2.new(x, y) - target).Magnitude
				if score >= bestScore then
					continue
				end
				spot.X0, spot.Y0, spot.X1, spot.Y1 = x, y, x + w, y + h
				local free = true
				for _, other in rects do
					if UiLayout.intersects(spot, other, look.Gap) then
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

	-- celular: colado embaixo de QUESTS e TOP, na mesma escala e com a mesma borda direita
	local function placeSquares()
		local quest = playerGui:FindFirstChild("QuestHud")
		local panel = quest and quest:FindFirstChild("Panel")
		if not (panel and panel:IsA("GuiObject")) or panel.AbsoluteSize.X <= 0 then
			return
		end
		local at, area = panel.AbsolutePosition - gui.AbsolutePosition, panel.AbsoluteSize
		scale.Scale = area.X / panel.Size.X.Offset
		holder.AnchorPoint = Vector2.new(1, 0)
		holder.Position = UDim2.fromOffset(at.X + area.X, at.Y + area.Y + look.TouchGap)
	end

	local function place()
		if touch then
			placeSquares()
			return
		end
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
		-- encostado na direita, logo abaixo das metas (QUESTS), se elas estiverem na tela
		local quest = playerGui:FindFirstChild("QuestHud")
		quest = quest and quest:FindFirstChild("Panel")
		if quest and quest:IsA("GuiObject") and quest.Visible then
			target = Vector2.new(
				origin.X + size.X - look.Gap,
				math.max(target.Y, quest.AbsolutePosition.Y + quest.AbsoluteSize.Y + 4)
			)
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
		-- PC: a escala vem do painel de XP (atributo publicado pelo SKIP LVL)
		local skip = playerGui:FindFirstChild("TornadoHud")
		skip = skip and skip:FindFirstChild("SkipEvolveBox")
		if skip and skip:IsA("GuiObject") then
			local reference = skip:GetAttribute("StarterReferenceScale")
			if type(reference) == "number" then
				ideal = reference * skipBack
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
		if touch then -- celular: só segue QUESTS e TOP, sem varredura
			local panel = playerGui:WaitForChild("QuestHud"):WaitForChild("Panel")
			panel:GetPropertyChangedSignal("AbsolutePosition"):Connect(mark)
			panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(mark)
			mark()
			return
		end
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
		if window.IsOpen() then
			if hidden or expired then
				window.Close()
			elseif owned() then
				task.spawn(function() -- comprou: a animação toca nesta janela antes de fechar
					task.wait(0.5)
					while PurchaseFx.busy() do
						task.wait(0.1)
					end
					if owned() then
						window.Close()
					end
				end)
			end
		end
	end
	localPlayer:GetAttributeChangedSignal("Perks"):Connect(sync)
	localPlayer:GetAttributeChangedSignal(RewardsConfig.TutorialFlag):Connect(sync)
	sync()

	-- 15 min na tela (só conta visível); nos últimos 30 s aparece a contagem embaixo do botão (celular: no lugar do nome)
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
			local ending = starterOn and left <= look.TimerSeconds
			timer.Visible = ending and not touch
			timer.Text = string.format("0:%02d", math.max(left, 0))
			if touch and ending then
				starter.Title.Text = timer.Text
			end
			if left <= 0 then
				expired = true
				sync()
			end
		end
	end)
end

return StarterHud
