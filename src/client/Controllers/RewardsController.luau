--!strict
-- Botão REWARDS no HUD (ao lado direito do painel de XP): bolinha vermelha quando há prêmio e contagem do próximo
-- presente embaixo. Abre a janela REWARDS sozinha 1x por DIA (dia UTC da retenção), só depois da primeira
-- destruição da sessão (atributo SessionDestroyed, do servidor), guardado nas opções salvas
-- (Settings.RewardsDay): sem remote novo e sem mexer no save da retenção. Some durante o tutorial (atributo
-- RewardsConfig.TutorialFlag). No menu do Roblox, salva o progresso sem mostrar confirmação.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)

local Hud = require(script.Parent.Parent.Ui.HudStyle)
local Menu = require(script.Parent.Parent.Ui.Menu)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local Options = require(script.Parent.Parent.Options)
local PauseMarquee = require(script.Parent.Parent.Ui.PauseMarquee)
local Style = require(script.Parent.Parent.Ui.Style)
local RewardsData = require(script.Parent.Parent.Ui.RewardsData)
local RewardsMenu = require(script.Parent.Parent.Ui.RewardsMenu)
local MenuController = require(script.Parent.MenuController)

local RewardsController = {}

local localPlayer = Players.LocalPlayer

local function inTutorial(): boolean
	return localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
end

function RewardsController.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "RewardsHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- abaixo da janela OBJECTS (WindClient, 2)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local built = RewardsMenu.build(function()
		MenuController.open("Shop")
	end)
	local window = built.Window

	-- Já viu a janela hoje? Marca o dia e devolve true só na primeira vez. Sem as opções salvas não grava: apagaria
	-- as opções do jogador com os padrões.
	local function markSeen(): boolean
		local today = RewardsData.today()
		if today == nil or type(localPlayer:GetAttribute("Settings")) ~= "string" then
			return false
		end
		if Options.get().RewardsDay == today then
			return false
		end
		Options.set("RewardsDay", today)
		return true
	end

	-- botão: mesmo tamanho e estilo dos outros da grade (ícone + nome)
	local holder = Menu.frame(gui, 0, 0, 96, 96)
	holder.Name = "RewardsButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Hud.button(holder, "orange", 0, 0, UiConfig.LowPoly.Cell, UiConfig.LowPoly.Radius, function()
		if window.IsOpen() then
			window.Close()
		else
			markSeen() -- abriu na mão: não abre sozinha de novo hoje
			MenuFx.later(window.Open)
		end
	end)
	button.Name = "Rewards"
	local gift = Hud.shortcut(button, MonetizationConfig.Icons.Rewards, "REWARDS")
	MenuFx.mark(button, MonetizationConfig.Icons.Rewards)
	MenuFx.wire(button, gift, "REWARDS", 4)

	-- lugar: a casa RewardsSlot da grade da esquerda (MenuController), embaixo do INDEX
	task.spawn(function()
		local menu = playerGui:WaitForChild("MenuButtons", 30)
		local grid = menu and menu:WaitForChild("Grid", 30)
		local slot = grid and grid:WaitForChild("RewardsSlot", 30)
		local fit = grid and grid:FindFirstChildOfClass("UIScale")
		if not (slot and slot:IsA("GuiObject") and fit) then
			return
		end
		local function place()
			scale.Scale = fit.Scale
			local at = slot.AbsolutePosition - gui.AbsolutePosition
			holder.Position = UDim2.fromOffset(at.X, at.Y)
		end
		slot:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
		fit:GetPropertyChangedSignal("Scale"):Connect(place)
		Style.onResize(gui, place)
		place()
	end)

	-- tutorial: tudo some e a janela fecha
	local function syncTutorial()
		local hidden = inTutorial()
		gui.Enabled = not hidden
		if hidden and window.IsOpen() then
			window.Close()
		end
	end
	localPlayer:GetAttributeChangedSignal(RewardsConfig.TutorialFlag):Connect(syncTutorial)
	syncTutorial()

	-- selo com o número de prêmios prontos e o presente dando pulinhos enquanto houver; a janela aberta atualiza junto
	local function refresh()
		local prizes = RewardsData.snapshot().PrizeCount
		MenuFx.badge(button, "count", prizes)
		MenuFx.nudge(gift, prizes > 0)
		built.Tick()
	end
	RewardsData.onChanged(refresh)
	task.spawn(function()
		while true do
			refresh()
			task.wait(1)
		end
	end)

	task.spawn(RewardsData.welcomeBack)

	-- abre sozinha 1x por dia (mostra o dia do login), quando os dados chegam e fora do tutorial. Quem volta joga
	-- primeiro: só depois da primeira destruição da sessão.
	task.spawn(function()
		if localPlayer:GetAttribute("SessionDestroyed") ~= true then
			localPlayer:GetAttributeChangedSignal("SessionDestroyed"):Wait()
		end
		task.wait(RewardsConfig.AutoOpenDelay)
		for _ = 1, 30 do
			if RewardsData.snapshot().Ready and type(localPlayer:GetAttribute("Settings")) == "string" then
				break
			end
			task.wait(0.5)
		end
		-- outra janela aberta (Menu.focus desliga este gui) ou morto: espera a vez
		while not inTutorial() and (not gui.Enabled or localPlayer:GetAttribute("Hp") == 0) do
			task.wait(0.5)
		end
		if not inTutorial() and markSeen() then
			window.Open()
		end
	end)

	-- ESC: faixas rolando (somem junto com o resto no tutorial)
	local marquee = PauseMarquee.new(playerGui)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		marquee.Enabled = gui.Enabled
	end)
	marquee.Enabled = gui.Enabled

	-- Abrir o menu continua salvando o progresso, sem aviso de confirmação.
	GuiService.MenuOpened:Connect(function()
		task.spawn(RewardsData.save)
	end)
end

return RewardsController
