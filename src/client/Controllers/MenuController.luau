--!strict
-- Botões SHOP / INDEX / SETTINGS (ao lado do OBJECTS), teclas de abrir e a criação das janelas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)

local Style = require(script.Parent.Parent.Ui.Style)
local Menu = require(script.Parent.Parent.Ui.Menu)
local ShopMenu = require(script.Parent.Parent.Ui.ShopMenu)
local IndexMenu = require(script.Parent.Parent.Ui.IndexMenu)
local SettingsMenu = require(script.Parent.Parent.Ui.SettingsMenu)
local Options = require(script.Parent.Parent.Options)

local icons = MonetizationConfig.Icons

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
		window: Menu.Window,
		size: number?
	)
		local hit = Menu.button(grid, theme, x, y - 48, 96, 96, 20, function()
			toggle(window)
		end)
		hit.Name = text
		Menu.icon(hit, icon, 48, 40, size or 66)
		Menu.label(hit, 48, 78, text, if #text > 5 then 12 else 15)
	end
	button(126, 0, "orange", icons.Basket, "SHOP", windows.Shop, 80)
	button(0, 126, "purple", icons.Star, "INDEX", windows.Index)
	button(126, 126, "cyan", icons.Gear, "SETTINGS", windows.Settings)

	local function fit()
		scale.Scale = math.max(Style.hudScale(gui), 42 / 96) -- botões de 96 px de design: nunca abaixo de ~42 px na tela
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
