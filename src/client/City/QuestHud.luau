--!strict
-- Canto de cima à direita: os botões INVITE (abre Ui/InviteMenu e mostra o bônus de XP por amigo) e TOP (abre Ui/TopMenu).
-- As quests saíram daqui em 28/12: aparecem uma por vez no topo da tela (GoalStrip) e se coletam sozinhas.
-- O nome da ScreenGui ficou porque os vizinhos se posicionam por ela.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)

local Ui = script.Parent.Parent.Ui
local Hud = require(Ui.HudStyle)
local InviteMenu = require(Ui.InviteMenu)
local MenuFx = require(Ui.MenuFx)
local Style = require(Ui.Style)
local TopMenu = require(Ui.TopMenu)

local look = UiConfig.QuestHud
local cell = UiConfig.LowPoly
local localPlayer = Players.LocalPlayer

local QuestHud = {}

-- INVITE à esquerda do TOP. Só entra se o Roblox deixar este jogador convidar (varia por conta e aparelho).
local function addInvite(panel: Frame, top: GuiObject)
	local allowed = false
	for _ = 1, 3 do
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(localPlayer)
		end)
		if ok then
			allowed = can
			break
		end
		task.wait(5)
	end
	if not allowed then
		return
	end
	local button = Hud.button(panel, "rewards", 0, 0, cell.Cell, cell.Radius, function()
		MenuFx.later(InviteMenu.open)
	end)
	button.Name = "Invite"
	MenuFx.wire(button, Hud.shortcut(button, look.InviteIcon, "INVITE"), "INVITE", 7)
	panel.Size = UDim2.fromOffset(cell.GridStep + cell.Cell, cell.Cell)
	top.Position += UDim2.fromOffset(cell.GridStep, 0)

	local label = button:FindFirstChild("Text") :: TextLabel
	local function bonus() -- o bônus de agora: 0% sem amigo no servidor
		local now = ((localPlayer:GetAttribute("FriendXp") :: number?) or 1) - 1
		label.Text = `+{math.round(now * 100)}% XP`
	end
	localPlayer:GetAttributeChangedSignal("FriendXp"):Connect(bonus)
	bonus()
end

function QuestHud.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "QuestHud"
	gui.ClipToDeviceSafeArea = false -- celular: acompanha a barra de XP até a borda
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- abaixo da janela OBJECTS (WindClient, 2)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	local touch = UserInputService.TouchEnabled

	-- Panel: o tamanho dele é o que os vizinhos desviam
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.BackgroundTransparency = 1
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Size = UDim2.fromOffset(cell.Cell, cell.Cell)
	panel.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = panel

	local window = TopMenu.build()
	local icon = MonetizationConfig.Icons.Crown
	local button = Hud.button(panel, "top", 0, 0, cell.Cell, cell.Radius, function()
		MenuFx.later(window.Open)
	end)
	button.Name = "Top"
	MenuFx.mark(button, icon)
	MenuFx.wire(button, Hud.shortcut(button, icon, "TOP"), "TOP", 6)
	task.spawn(addInvite, panel, button)

	-- lugar: encostado na direita, embaixo do painel de XP se ele ocupar a faixa da direita
	local function place()
		-- mesma escala dos botões do menu da esquerda (MenuController)
		local menu = playerGui:FindFirstChild("MenuButtons")
		local grid = menu and menu:FindFirstChild("Grid")
		local menuScale = grid and grid:FindFirstChildOfClass("UIScale")
		fit.Scale = if menuScale then menuScale.Scale else Style.hudScale(gui)
		local origin = gui.AbsolutePosition
		local top = if touch then look.TouchTop else look.Top * Style.hudScale(gui)
		if touch and gui.AbsoluteSize.X > gui.AbsoluteSize.Y then -- deitado: na altura da barra de XP
			local hud = playerGui:FindFirstChild("TornadoHud")
			local bar = hud and hud:FindFirstChild("XpBar")
			if bar and bar:IsA("GuiObject") and bar.AbsoluteSize.X > 0 then
				top = bar.AbsolutePosition.Y - origin.Y
			end
		end
		local band = gui.AbsoluteSize.X - panel.Size.X.Offset * fit.Scale - 8
		for _, path in
			{ { "TornadoHud", "XpBar" }, { "MenuButtons", "Grid", "RewardsSlot" }, { "TornadoHud", "XpBar", "Evolve" } }
		do
			local screen = playerGui:FindFirstChild(path[1])
			local item = screen and screen:FindFirstChild(path[2])
			if item and path[3] then
				item = item:FindFirstChild(path[3])
			end
			if
				item
				and item:IsA("GuiObject")
				and screen
				and screen:IsA("ScreenGui")
				and screen.Enabled
				and item.Visible
				and item.AbsolutePosition.X + item.AbsoluteSize.X - origin.X > band
			then
				top = math.max(top, item.AbsolutePosition.Y + item.AbsoluteSize.Y - origin.Y + 8)
			end
		end
		panel.Position = UDim2.new(1, -(if touch then look.TouchRight else look.Right), 0, top)
	end

	local function refresh()
		-- esconde pelo Visible (não pelo Enabled: o Menu.focus liga/desliga as ScreenGuis); só depois do 1º rebirth
		panel.Visible = ((localPlayer:GetAttribute("Rebirths") :: number?) or 0) >= 1
			and localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= true
	end
	for _, name in { "Rebirths", RewardsConfig.TutorialFlag } do
		localPlayer:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
	Style.onResize(gui, place)
	task.spawn(function()
		while gui.Parent do
			place()
			task.wait(1)
		end
	end)
end

return QuestHud
