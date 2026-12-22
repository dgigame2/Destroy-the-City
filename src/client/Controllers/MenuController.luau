--!strict
-- Menu da esquerda: SHOP largo em cima, grade 2x2 embaixo (OBJECTS | INDEX, SETTINGS | REWARDS; UiLayout.leftMenu).
-- OBJECTS vem do WindClient e REWARDS do RewardsController (casa RewardsSlot). Teclas de abrir e as janelas.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local TutorialConfig = require(Shared.Config.TutorialConfig)

local Style = require(script.Parent.Parent.Ui.Style)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local Menu = require(script.Parent.Parent.Ui.Menu)
local ShopMenu = require(script.Parent.Parent.Ui.ShopMenu)
local IndexMenu = require(script.Parent.Parent.Ui.IndexMenu)
local SettingsMenu = require(script.Parent.Parent.Ui.SettingsMenu)
local Options = require(script.Parent.Parent.Options)
local PaintballOffer = require(script.Parent.Parent.Ui.PaintballOffer)

local icons = MonetizationConfig.Icons
local localPlayer = Players.LocalPlayer

local MenuController = {}

local built: { [string]: Menu.Window } = {}
local indexHit: GuiObject? = nil

-- Abre uma janela pelo nome ("Shop", "Index", "Settings"); usado por outras telas (vitrine do Starter na REWARDS).
function MenuController.open(name: string)
	local window = built[name]
	if window then
		window.Open()
	end
end

-- Selo do INDEX (bolinha sem texto). Ainda não há regra de "algo novo no INDEX": quem tiver o sinal chama isto.
function MenuController.indexNew(on: boolean)
	if indexHit then
		MenuFx.badge(indexHit, "dot", if on then 1 else 0)
	end
end

function MenuController.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuButtons"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	gui.Parent = playerGui

	-- grade: origem em x=6/10 e y = centro da 1ª fileira (UiLayout.hudDock); casas em UiLayout.leftMenu
	local grid = Instance.new("Frame")
	grid.Name = "Grid" -- RewardsController põe o REWARDS na casa RewardsSlot
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.fromOffset(0, 0)
	grid.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = grid

	local openBundle: (string) -> ()
	local openFree: (string?) -> ()
	local index: TextButton
	local indexWindow, manageSkin = IndexMenu.build(function(bundleKey)
		openBundle(bundleKey)
	end, function(formName)
		openFree(formName)
	end)
	local _, openReward = PaintballOffer.build(function()
		manageSkin("Paintball", not index.Visible)
	end)
	openFree = openReward
	local freeSkin, setFreeSkinRoom = PaintballOffer.shortcut(gui, function()
		openFree(nil)
	end)
	local freeScale = Instance.new("UIScale")
	freeScale.Parent = freeSkin
	local diameter = PaintballOffer.Diameter
	local shopWindow, open = ShopMenu.build(manageSkin)
	openBundle = open
	local windows = {
		Shop = shopWindow,
		Index = indexWindow,
		Settings = SettingsMenu.build(),
	}
	built = windows
	local function toggle(window: Menu.Window)
		if window.IsOpen() then
			window.Close()
		else
			window.Open()
		end
	end
	-- clique no botão: abre com atraso (burst visível); atalho de teclado continua instantâneo
	local function clickToggle(window: Menu.Window)
		if window.IsOpen() then
			window.Close()
		else
			MenuFx.later(window.Open)
		end
	end

	local lp = UiConfig.LowPoly
	local function button(
		theme: string,
		icon: string,
		text: string,
		window: Menu.Window,
		order: number,
		activate: (() -> ())?
	): TextButton
		local hit = Hud.button(grid, theme, 0, 0, lp.Cell, lp.Radius, activate or function()
			clickToggle(window)
		end)
		hit.Name = text
		MenuFx.mark(hit, icon)
		MenuFx.wire(hit, Hud.shortcut(hit, icon, text), text, order)
		return hit
	end
	-- SHOP largo: cesta grande à esquerda (passa um pouco da borda) e "SHOP" levemente à direita do centro
	local sc = UiConfig.LeftMenu.Shop
	local shopRect = UiLayout.leftMenu(false, lp).Shop
	local shop = Hud.button(grid, "red", 0, 0, lp.Cell, lp.Radius, function()
		clickToggle(windows.Shop)
	end)
	shop.Name = "SHOP"
	shop.Size = UDim2.fromOffset(shopRect.W, shopRect.H)
	-- placa e texto "SHOP" vêm prontos da prévia (shop_slab.png e shop_text.png, 12 px de folga em volta)
	local base = shop:FindFirstChild("Base") :: GuiObject?
	if base then
		base.Visible = false
	end
	local slab = Instance.new("ImageLabel")
	slab.Name = "Slab"
	slab.BackgroundTransparency = 1
	slab.Image = icons.ShopSlab
	slab.Position = UDim2.fromOffset(-sc.Pad, -sc.Pad)
	slab.Size = UDim2.new(1, 2 * sc.Pad, 1, 2 * sc.Pad)
	slab.ZIndex = 1
	slab.Parent = shop
	local basket = Menu.icon(shop, icons.Basket, sc.IconX, sc.IconY, sc.Icon)
	basket.Name = "Icon"
	basket.Rotation = sc.Tilt
	basket.ZIndex = 6
	local word = slab:Clone() -- texto pronto, mesma moldura da placa, por cima da cesta
	word.Name = "Word"
	word.Image = icons.ShopText
	word.ZIndex = 7
	word.Parent = shop
	MenuFx.wire(shop, basket, "SHOP", 0)
	index = button("purple", icons.Index, "INDEX", windows.Index, 2)
	-- Usa a célula que o tutorial esconde; não acrescenta outro espaço no dock.
	local early: TextButton
	early = button("purple", icons.Skin, "SKINS", windows.Index, 2, function()
		if early.Visible and gui.Enabled and not GuiService.MenuIsOpen then
			manageSkin(nil, true)
		end
	end)
	local function updateEarly()
		local focus = playerGui:FindFirstChild("TutorialFocus")
		local focused = focus ~= nil and focus:IsA("ScreenGui") and focus.Enabled
		local level = tonumber(localPlayer:GetAttribute("TornadoLevel")) or math.huge
		local candidate = not index.Visible
			and gui.Enabled
			and not focused
			and not GuiService.MenuIsOpen
			and localPlayer:GetAttribute("InMatch") == true
			and level < TutorialConfig.RevealLevel
		local raw = if candidate then localPlayer:GetAttribute("Perks") else nil
		local owned = false
		if type(raw) == "string" then
			local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
			if ok and type(data) == "table" then
				owned = type(data.FreeSkins) == "table" and data.FreeSkins.Paintball == true
				if type(data.Bundles) == "table" then
					for _, bundle in MonetizationConfig.Bundles do
						owned = owned or data.Bundles[bundle.Key] == true
					end
				end
			end
		end
		early.Visible = candidate and (owned or localPlayer:GetAttribute(PaintballOffer.OwnedAttribute) == true)
	end
	local function watchFocus(child: Instance)
		if child:IsA("ScreenGui") and child.Name == "TutorialFocus" then
			child:GetPropertyChangedSignal("Enabled"):Connect(updateEarly)
			updateEarly()
		end
	end
	playerGui.ChildAdded:Connect(watchFocus)
	playerGui.ChildRemoved:Connect(function(child)
		if child.Name == "TutorialFocus" then
			updateEarly()
		end
	end)
	local currentFocus = playerGui:FindFirstChild("TutorialFocus")
	if currentFocus then
		watchFocus(currentFocus)
	end
	index:GetPropertyChangedSignal("Visible"):Connect(updateEarly)
	gui:GetPropertyChangedSignal("Enabled"):Connect(updateEarly)
	GuiService:GetPropertyChangedSignal("MenuIsOpen"):Connect(updateEarly)
	for _, attribute in { "TornadoLevel", "InMatch", "Perks", PaintballOffer.OwnedAttribute } do
		localPlayer:GetAttributeChangedSignal(attribute):Connect(updateEarly)
	end
	updateEarly()
	local settings = button("gray", icons.Gear, "SETTINGS", windows.Settings, 3)
	indexHit = index
	local slot = Instance.new("Frame") -- casa do REWARDS (RewardsController)
	slot.Name = "RewardsSlot"
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.fromOffset(lp.Cell, lp.Cell)
	slot.Parent = grid

	-- selo NEW no SHOP: tem oferta que o jogador não tem (ShopMenu.offers)
	local function badges()
		MenuFx.badge(shop, "new", ShopMenu.offers())
	end
	for _, name in { "Perks", "Passes" } do
		localPlayer:GetAttributeChangedSignal(name):Connect(badges)
	end
	task.spawn(function() -- cópias restantes dos pacotes chegam do servidor depois: reconfere de tempos em tempos
		while true do
			badges()
			task.wait(5)
		end
	end)

	local function fit()
		local area = gui.AbsoluteSize
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local touch = UserInputService.TouchEnabled
		local screen = GuiService:GetInsetArea(Enum.ScreenInsets.None)
		local d = UiLayout.hudDock(area.X, area.Y, Style.hudScale(gui), touch, lp, -screen.Min.Y, screen.Height)
		local owned, seconds = PaintballOffer.state()
		local dockY, freeY, dockScale, badgeScale =
			PaintballOffer.desktopDock(area.Y, d, lp, not touch and (owned or seconds ~= nil))
		scale.Scale = dockScale
		grid.Position = UDim2.fromOffset(if touch then 6 else 10, dockY)
		if not touch then
			freeScale.Scale = math.max(0.1, badgeScale)
			local half = diameter * badgeScale / 2
			freeSkin.Position = UDim2.fromOffset(14 + half, freeY + half)
			setFreeSkinRoom(owned or seconds ~= nil)
		end
		local m = UiLayout.leftMenu(d.Horizontal, lp, touch, d.Compact)
		for target, r in { [shop] = m.Shop, [index] = m.Index, [settings] = m.Settings } :: { [GuiObject]: any } do
			target.Position = UDim2.fromOffset(r.X + r.W / 2, r.Y + r.H / 2) -- botões com âncora no centro
		end
		early.Position = index.Position
		slot.Position = UDim2.fromOffset(m.Rewards.X, m.Rewards.Y)
		shop.Size = UDim2.fromOffset(m.Shop.W, m.Shop.H)
		basket.Position = UDim2.fromOffset(sc.IconX, sc.IconY + (m.Shop.H - shopRect.H) / 2)
	end
	local function placeMobileReward()
		if not UserInputService.TouchEnabled or not gui.Enabled then
			return
		end
		local area, origin = gui.AbsoluteSize, gui.AbsolutePosition
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local blocked: { UiLayout.Rect } = {}
		local function avoid(surfaceName: string, childName: string)
			local surface = playerGui:FindFirstChild(surfaceName)
			local box = surface and surface:FindFirstChild(childName, true)
			if
				surface
				and surface:IsA("ScreenGui")
				and surface.Enabled
				and box
				and box:IsA("GuiObject")
				and box.Visible
			then
				local where, size = box.AbsolutePosition - origin, box.AbsoluteSize
				if size.X > 0 and size.Y > 0 then
					table.insert(blocked, UiLayout.rect(where.X, where.Y, size.X, size.Y))
				end
			end
		end
		avoid("StarterHud", "StarterButton")
		avoid("QuestHud", "Panel")
		avoid("BuffHud", "Offer") -- a Column tem altura 0: o bloco que ocupa lugar é a oferta
		avoid("TornadoHud", "SkipEvolveBox")
		avoid("TornadoHud", "XpBar")
		avoid("PvpHud", "Keys")
		avoid("WindObjects", "Currencies")
		local limit = math.min(area.Y * 0.56, area.Y - 100)
		local leftEdge = math.max(4, area.X * 0.48)
		local preferred = math.clamp(math.min(area.X, area.Y) / 650, 0.52, 0.72)
		for _, k in { preferred, math.min(preferred, 0.48), 0.40 } do
			local size = diameter * k
			local right = area.X - size - 8
			for y = 7, limit - size, 6 do
				for left = right, leftEdge, -8 do
					local candidate = UiLayout.rect(left, y, size, size)
					local clear = true
					for _, other in blocked do
						if UiLayout.intersects(candidate, other, 6) then
							clear = false
							break
						end
					end
					if clear then
						freeScale.Scale = k
						freeSkin.Position = UDim2.fromOffset(left + size / 2, y + size / 2)
						setFreeSkinRoom(true)
						return
					end
				end
			end
		end
		-- Never replace a different HUD control on a completely blocked safe area.
		setFreeSkinRoom(false)
	end
	freeSkin:GetPropertyChangedSignal("Visible"):Connect(function()
		fit()
		placeMobileReward()
	end)
	gui:GetPropertyChangedSignal("Enabled"):Connect(placeMobileReward)
	Style.onResize(gui, placeMobileReward)
	task.spawn(function()
		while gui.Parent do
			placeMobileReward()
			task.wait(0.4)
		end
	end)
	Style.onResize(gui, fit)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if Options.matches("Shop", input) and (shop.Visible or windows.Shop.IsOpen()) then -- escondido = tutorial
			toggle(windows.Shop)
		elseif Options.matches("Index", input) then
			if windows.Index.IsOpen() then
				windows.Index.Close()
			elseif index.Visible then
				windows.Index.Open()
			elseif early.Visible and gui.Enabled and not GuiService.MenuIsOpen then
				manageSkin(nil, true)
			end
		end
	end)
end

return MenuController
