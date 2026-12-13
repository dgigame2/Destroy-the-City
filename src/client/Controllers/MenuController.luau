--!strict
-- Botões SHOP / INDEX / SETTINGS (ao lado do OBJECTS), teclas de abrir e a criação das janelas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)

local Style = require(script.Parent.Parent.Ui.Style)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Menu = require(script.Parent.Parent.Ui.Menu)
local ShopMenu = require(script.Parent.Parent.Ui.ShopMenu)
local IndexMenu = require(script.Parent.Parent.Ui.IndexMenu)
local SettingsMenu = require(script.Parent.Parent.Ui.SettingsMenu)
local Options = require(script.Parent.Parent.Options)

local icons = MonetizationConfig.Icons
local localPlayer = Players.LocalPlayer

local MenuController = {}

local built: { [string]: Menu.Window } = {}

-- Abre uma janela pelo nome ("Shop", "Index", "Settings"); usado por outras telas (vitrine do Starter na REWARDS).
function MenuController.open(name: string)
	local window = built[name]
	if window then
		window.Open()
	end
end

function MenuController.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuButtons"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- grade 2x2 com o botão OBJECTS (WindClient) na primeira casa: ele fica em x=10, y=42% (centro), 96 px
	local grid = Instance.new("Frame")
	grid.Name = "Grid" -- RewardsController põe o REWARDS na 3ª casa
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.new(0, if UserInputService.TouchEnabled then 6 else 10, 0.42, 0) -- alinhado ao OBJECTS (WindClient)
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

	local function button(
		x: number,
		y: number,
		theme: string,
		icon: string,
		text: string,
		window: Menu.Window
	): TextButton
		local hit = Hud.button(grid, theme, x, y - 48, UiConfig.LowPoly.Cell, UiConfig.LowPoly.Radius, function()
			toggle(window)
		end)
		hit.Name = text
		Motion.accent(Hud.shortcut(hit, icon, text), if icon == icons.Settings then UiConfig.Motion.GearTurn else nil)
		return hit
	end
	local step = UiConfig.LowPoly.GridStep
	local shop = button(step, 0, "orange", icons.Basket, "SHOP", windows.Shop)
	local index = button(0, step, "purple", icons.Index, "INDEX", windows.Index)
	local settings = button(step, step, "cyan", icons.Settings, "SETTINGS", windows.Settings)
	local slot = Instance.new("Frame") -- 3ª linha, coluna esquerda: lugar do REWARDS (RewardsController)
	slot.Name = "RewardsSlot"
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.fromOffset(96, 96)
	slot.Parent = grid

	-- selo "!" (Menu.badge) só no SHOP: tem oferta que o jogador não tem (ShopMenu.offers)
	local function badges()
		Menu.badge(shop, if ShopMenu.offers() > 0 then 1 else 0)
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
		local d = UiLayout.hudDock(
			gui.AbsoluteSize.X,
			gui.AbsoluteSize.Y,
			Style.hudScale(gui),
			UserInputService.TouchEnabled,
			UiConfig.LowPoly
		)
		scale.Scale = d.Scale
		grid.Position = UDim2.fromOffset(grid.Position.X.Offset, d.Y)
		shop.Position = UDim2.fromOffset(step + 48, 0)
		index.Position = UDim2.fromOffset(48 + (if d.Horizontal then 2 * step else 0), if d.Horizontal then 0 else step)
		settings.Position = index.Position + UDim2.fromOffset(step, 0)
		slot.Position = if d.Horizontal then UDim2.fromOffset(4 * step, -48) else UDim2.fromOffset(0, 2 * step - 48)
	end
	Style.onResize(gui, fit)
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
