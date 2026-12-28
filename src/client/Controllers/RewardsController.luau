--!strict
-- Botão REWARDS no HUD: contador de prêmios. A janela só abre sozinha em dois casos: quando o tutorial
-- termina nesta sessão (depois do BASICS COMPLETE!) e, depois do carregamento completo, numa reentrada de quem já
-- concluiu o tutorial e tem recompensa diária a resgatar.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)

local Hud = require(script.Parent.Parent.Ui.HudStyle)
local Menu = require(script.Parent.Parent.Ui.Menu)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local PauseMarquee = require(script.Parent.Parent.Ui.PauseMarquee)
local Style = require(script.Parent.Parent.Ui.Style)
local RewardsData = require(script.Parent.Parent.Ui.RewardsData)
local RewardsMenu = require(script.Parent.Parent.Ui.RewardsMenu)
local RebirthGuide = require(script.Parent.Parent.City.RebirthGuide)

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

	local built = RewardsMenu.build()
	local window = built.Window

	-- Abrir na mão ou automaticamente encerra a tentativa desta sessão. Noutra reentrada, se ainda não resgatou,
	-- o DAILY pode aparecer outra vez; não gravamos um dia artificialmente como visto.
	local openedThisSession = false

	-- botão: mesmo tamanho e estilo dos outros da grade (ícone + nome)
	local holder = Menu.frame(gui, 0, 0, 96, 96)
	holder.Name = "RewardsButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Hud.button(holder, "rewards", 0, 0, UiConfig.LowPoly.Cell, UiConfig.LowPoly.Radius, function()
		if window.IsOpen() then
			window.Close()
		else
			openedThisSession = true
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
		MenuFx.beckon(button, gift, prizes, 0) -- contorno + balanço + selo maior; para ao abrir ou sem prêmio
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

	-- fim do tutorial nesta sessão: espera o BASICS COMPLETE! e a tela NEW TORNADO saírem e abre a janela, uma vez
	local learning = inTutorial()
	localPlayer:GetAttributeChangedSignal(RewardsConfig.TutorialFlag):Connect(function()
		if inTutorial() then
			learning = true
			return
		end
		if not learning then
			return
		end
		learning = false
		task.wait(TutorialConfig.CompleteSeconds)
		-- e os passos do nível 5 (equipar, skill, caixa, INDEX) também: um de cada vez. Limite para nunca ficar sem abrir
		local limit = os.clock() + TutorialConfig.After.RewardsWait
		while
			localPlayer:GetAttribute("LevelUpHold") == true
			or not gui.Enabled
			or GuiService.MenuIsOpen
			or (
				os.clock() < limit
				and (
					(localPlayer:GetAttribute("ObjectRank") or 0) == 0 -- ainda no nível 4: os passos nem começaram
					or os.clock() - RebirthGuide.lastStep < TutorialConfig.After.RewardsQuiet
				)
			)
		do
			task.wait(0.25)
		end
		if not window.IsOpen() then
			window.Open()
		end
	end)

	-- Espera a carga REAL e a remoção da tela (inclusive no CLICK TO SKIP), sem depender de destruir algo.
	-- O estado inicial da conta é do servidor; TutorialDone pode mudar nesta sessão mas a elegibilidade não.
	task.spawn(function()
		while localPlayer.Parent and not openedThisSession do
			local returning = localPlayer:GetAttribute("DailyAutoEligible")
			if returning == false then
				return
			end
			local snapshot = RewardsData.snapshot()
			if snapshot.Ready and not snapshot.Login.Claimable then
				return
			end
			local progress = localPlayer:GetAttribute("LoadProgress")
			local loaded = game:IsLoaded()
				and localPlayer:GetAttribute("Entered") == true
				and type(progress) == "number"
				and progress >= 1
			if
				Rewards.dailyAutoOpen({
					Returning = returning == true,
					Loaded = loaded,
					LoadingGone = localPlayer:GetAttribute("LoadingScreenFinished") == true
						and playerGui:FindFirstChild("LoadingScreen") == nil,
					Tutorial = localPlayer:GetAttribute("TutorialDone") ~= true
						or localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= false,
					Claimable = snapshot.Ready and snapshot.Login.Claimable,
					WindowAllowed = gui.Enabled and not window.IsOpen() and not GuiService.MenuIsOpen,
					AlreadyOpened = openedThisSession,
				})
			then
				openedThisSession = true
				window.Open()
				return
			end
			task.wait(0.25)
		end
	end)

	-- ESC: faixas rolando (somem junto com o resto no tutorial)
	local marquee = PauseMarquee.new(playerGui)
	local function syncMarquee() -- a do SPRINT grátis vale também no tutorial
		marquee.Enabled = gui.Enabled or localPlayer:GetAttribute("SprintOffer") == true
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(syncMarquee)
	localPlayer:GetAttributeChangedSignal("SprintOffer"):Connect(syncMarquee)
	syncMarquee()

	-- Abrir o menu continua salvando o progresso, sem aviso de confirmação.
	GuiService.MenuOpened:Connect(function()
		task.spawn(RewardsData.save)
	end)
end

return RewardsController
