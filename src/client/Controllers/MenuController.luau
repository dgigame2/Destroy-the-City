--!strict
-- Menu da esquerda: SHOP largo em cima, grade 2x2 embaixo (OBJECTS | INDEX, SETTINGS | REWARDS; UiLayout.leftMenu).
-- OBJECTS vem do WindClient e REWARDS do RewardsController (casa RewardsSlot). Teclas de abrir e as janelas.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)

local Style = require(script.Parent.Parent.Ui.Style)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local Menu = require(script.Parent.Parent.Ui.Menu)
local ShopMenu = require(script.Parent.Parent.Ui.ShopMenu)
local IndexMenu = require(script.Parent.Parent.Ui.IndexMenu)
local SettingsMenu = require(script.Parent.Parent.Ui.SettingsMenu)
local Options = require(script.Parent.Parent.Options)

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
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- grade: origem em x=6/10 e y = centro da 1ª fileira (UiLayout.hudDock); casas em UiLayout.leftMenu
	local grid = Instance.new("Frame")
	grid.Name = "Grid" -- RewardsController põe o REWARDS na casa RewardsSlot
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.fromOffset(0, 0)
	grid.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = grid

	local windows = {
		Shop = ShopMenu.build(),
		Index = IndexMenu.build(),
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
	local function button(theme: string, icon: string, text: string, window: Menu.Window, order: number): TextButton
		local hit = Hud.button(grid, theme, 0, 0, lp.Cell, lp.Radius, function()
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
	local index = button("purple", icons.Index, "INDEX", windows.Index, 2)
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
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local screen = GuiService:GetInsetArea(Enum.ScreenInsets.None)
		local d = UiLayout.hudDock(area.X, area.Y, Style.hudScale(gui), touch, lp, -screen.Min.Y, screen.Height)
		scale.Scale = d.Scale
		grid.Position = UDim2.fromOffset(if touch then 6 else 10, d.Y)
		local m = UiLayout.leftMenu(d.Horizontal, lp, touch)
		for target, r in { [shop] = m.Shop, [index] = m.Index, [settings] = m.Settings } :: { [GuiObject]: any } do
			target.Position = UDim2.fromOffset(r.X + r.W / 2, r.Y + r.H / 2) -- botões com âncora no centro
		end
		slot.Position = UDim2.fromOffset(m.Rewards.X, m.Rewards.Y)
		shop.Size = UDim2.fromOffset(m.Shop.W, m.Shop.H) -- fileira do celular: SHOP com a altura de uma célula
		basket.Position = UDim2.fromOffset(sc.IconX, sc.IconY + (m.Shop.H - shopRect.H) / 2)
	end
	Style.onResize(gui, fit)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if Options.matches("Shop", input) then
			toggle(windows.Shop)
		elseif Options.matches("Index", input) then
			toggle(windows.Index)
		end
	end)
end

return MenuController
