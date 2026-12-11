--!strict
-- Botão do STARTER PACK embaixo das DAILY GOALS (estilo do SKIP EVOLVE: arco-íris, rótulo, ícone animado e pílula do preço).
-- Clicar abre a janela com tudo que vem no pack, o preço e o botão de comprar ("SOON" enquanto o produto não tem
-- Id). Some depois de comprado (perks.Starter) e durante o tutorial (RewardsConfig.TutorialFlag).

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
local UiLayout = require(Shared.Logic.UiLayout)

local Menu = require(script.Parent.Parent.Ui.Menu)
local Style = require(script.Parent.Parent.Ui.Style)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local QualityTier = require(script.Parent.QualityTier)

local look = UiConfig.StarterHud
local icons = MonetizationConfig.Icons
local PW = 536
local LIGHT = Color3.fromRGB(228, 244, 255)

local StarterHud = {}

-- Retângulo (espaço AbsolutePosition) de tudo que está visível dentro de `object`; nil = nada visível.
local function visibleBox(object: Instance, skip: Instance, box: UiLayout.Rect?): UiLayout.Rect?
	if object == skip or (object:IsA("GuiObject") and not object.Visible) then
		return box
	end
	if object:IsA("GuiObject") and object.AbsoluteSize.X > 0 and object.AbsoluteSize.Y > 0 then
		local p, s = object.AbsolutePosition, object.AbsoluteSize
		box = if box
			then {
				X0 = math.min(box.X0, p.X),
				Y0 = math.min(box.Y0, p.Y),
				X1 = math.max(box.X1, p.X + s.X),
				Y1 = math.max(box.Y1, p.Y + s.Y),
			}
			else UiLayout.rect(p.X, p.Y, s.X, s.Y)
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

	local pack = MonetizationConfig.Starter
	local window =
		Menu.window("STARTER PACK", icons.Barrel, { { Name = "PACK", Icon = icons.Barrel, Height = 392 } }, 760, 584)
	local pane = window.Panes[1]
	window.OnOpen = function()
		Menu.clear(pane)
		local card = Menu.block(pane, "orange", 6, 6, PW, 372, 20, true)
		Menu.label(card, PW / 2, 32, "STARTER PACK", 30)
		local tag = Menu.block(card, "red", PW / 2 - 75, 54, 150, 30, 9)
		Menu.label(tag, 75, 14, "ONE TIME ONLY", 12)
		local items = {
			{ icons.Scrap, "15,000", "SCRAP" },
			{ icons.Gear, tostring(pack.Gears), "GEARS" },
			{ icons.Barrel, `BARREL {pack.Stars}★`, "OBJECT" },
			{ icons.Lock, `+{pack.Slots} SLOT`, "OBJECTS" },
			{ icons.Xp, `{pack.BoostMult}x XP`, `{pack.BoostSeconds // 60} MIN` },
			{ icons.Crown, `"{pack.Label}"`, "NAME TAG" },
		}
		for k, item in items do
			local box = Menu.block(card, "navy", 24 + ((k - 1) % 3) * 168, 98 + ((k - 1) // 3) * 106, 156, 98, 14)
			Menu.icon(box, item[1], 78, 34, 56)
			Menu.label(box, 78, 68, item[2], 14)
			Menu.label(box, 78, 84, item[3], 10, "c", LIGHT)
		end
		local item = product()
		local onSale = item ~= nil and item.ProductId ~= 0
		local button = Menu.button(card, if onSale then "green" else "gray", PW / 2 - 120, 312, 240, 50, 11, buy)
		Menu.label(button, 120, 23, if onSale then `{Style.Robux} {pack.Price}` else "SOON", 17)
	end

	-- botão no estilo do SKIP EVOLVE: arco-íris, rótulo amarelo em cima, ícone que balança e pílula com o preço
	local W, H = look.W, look.H
	local holder = Menu.frame(gui, 0, 0, W + 12, H + 12)
	holder.Name = "StarterButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local outline = Instance.new("Frame")
	outline.Name = "StarterOutline"
	outline.AnchorPoint = Vector2.new(0.5, 0.5)
	outline.Position = UDim2.fromOffset(6 + W / 2, 6 + H / 2)
	outline.Size = UDim2.fromOffset(W + 12, H + 12)
	outline.BackgroundColor3 = Color3.new(0, 0, 0)
	outline.BorderSizePixel = 0
	outline.ZIndex = 1
	local outlineRound = Instance.new("UICorner")
	outlineRound.CornerRadius = UDim.new(0, 22)
	outlineRound.Parent = outline
	outline.Parent = holder
	local button = Menu.button(holder, "orange", 6, 6, W, H, 18, function()
		if window.IsOpen() then
			window.Close()
		else
			window.Open()
		end
	end)
	button.Name = "StarterPack"
	button.ZIndex = 6
	local shine = Style.rainbow(button)
	-- rótulo em 2 linhas no alto; embaixo o barril à esquerda e o preço numa pílula escura à direita
	local tag = Menu.label(button, W / 2, 25, "STARTER\nPACK", 12, nil, Color3.fromRGB(255, 214, 74))
	tag.ZIndex = 9
	local icon = Menu.icon(button, icons.Barrel, 30, H - 28, 40)
	icon.ZIndex = 8
	local pill = Menu.block(button, "dark", 54, H - 42, W - 62, 30, -1)
	pill.ZIndex = 8
	local price = Menu.label(pill, (W - 62) / 2, 15, `{Style.Robux}{pack.Price}`, 12)
	price.ZIndex = 9
	-- animação (mesmo custo do SKIP: 1 laço leve só com o botão visível). Tier Low: sem balanço, arco-íris parado.
	task.spawn(function()
		local t = 0
		while button.Parent do
			local low = QualityTier.current().Name == "Low"
			t += task.wait(if low then 1 / 15 else 1 / 30)
			if gui.Enabled then
				local beat = math.sin(t * 4)
				outline.Size = UDim2.fromOffset(W + 12 + beat * 4, H + 12 + beat * 4)
				if not low then
					shine.Offset = Vector2.new(math.sin(t * 1.5) * 0.25, 0)
					icon.Rotation = beat * 6
					tag.Rotation = math.sin(t * 2) * 3
				end
			end
		end
	end)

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
			table.insert(
				rects,
				UiLayout.rect(
					evolve.AbsolutePosition.X,
					evolve.AbsolutePosition.Y,
					evolve.AbsoluteSize.X,
					evolve.AbsoluteSize.Y
				)
			)
		end
		if UserInputService.TouchEnabled then
			local view = (Workspace.CurrentCamera :: Camera).ViewportSize
			local inset = GuiService:GetGuiInset()
			for _, zone in UiLayout.touchZones(view.X, view.Y, UiConfig.TouchPad) do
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
		local step = look.Step
		for y = origin.Y, origin.Y + size.Y - h, step do
			for x = origin.X, origin.X + size.X - w, step do
				local spot = UiLayout.rect(x, y, w, h)
				local free = true
				for _, other in rects do
					if UiLayout.intersects(spot, other, look.Gap) then
						free = false
						break
					end
				end
				if free then
					local score = (Vector2.new(x, y) - target).Magnitude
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
		local c = look.Center -- caixa do meio da tela (onde fica o tornado), em fração da tela
		local center = UiLayout.rect(
			origin.X + size.X * c[1],
			origin.Y + size.Y * c[2],
			size.X * (c[3] - c[1]),
			size.Y * (c[4] - c[2])
		)
		local base = Vector2.new(holder.Size.X.Offset, holder.Size.Y.Offset)
		local ideal = math.clamp(Style.hudScale(gui) * look.Grow, look.MinScale, look.MaxScale)
		local k = ideal
		local spot
		while true do
			local w, h = base.X * k, base.Y * k
			spot = search(rects, center, w, h, target - Vector2.new(w, 0), size, origin)
			if spot or k <= look.MinScale then
				break
			end
			k = math.max(k - 0.05, look.MinScale)
		end
		scale.Scale = k
		if not spot then -- sem vão livre: fica no ponto-alvo (melhor visível do que sumir; reportar ao usuário)
			spot = Vector2.new(math.clamp(target.X - base.X * k, origin.X, origin.X + size.X - base.X * k), target.Y)
		end
		holder.Position = UDim2.fromOffset(spot.X - origin.X, spot.Y - origin.Y)
	end

	-- recalcula no máximo 4x por segundo (a varredura não é de graça) e só quando algo do HUD mudou
	local dirty = true
	local function mark()
		dirty = true
	end
	Style.onResize(gui, mark)
	task.spawn(function()
		while gui.Parent do
			if dirty then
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
			for _, rect in blocked() do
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

	local function sync()
		local hidden = owned() or localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
		gui.Enabled = not hidden
		if hidden and window.IsOpen() then
			window.Close()
		end
	end
	localPlayer:GetAttributeChangedSignal("Perks"):Connect(sync)
	localPlayer:GetAttributeChangedSignal(RewardsConfig.TutorialFlag):Connect(sync)
	sync()
end

return StarterHud
