--!strict
-- Botão REWARDS no HUD (ao lado direito do painel de XP): bolinha vermelha quando há prêmio e contagem do próximo
-- presente embaixo. Abre a janela REWARDS sozinha 1x por DIA (dia UTC da retenção), guardado nas opções salvas
-- (Settings.RewardsDay): sem remote novo e sem mexer no save da retenção. Some durante o tutorial (atributo
-- RewardsConfig.TutorialFlag). Aviso do ESC: ao abrir o menu do Roblox pede "salvar agora"; ao fechar mostra
-- "YOUR LEVEL IS SAVED!" (só se o servidor confirmou) e a oferta de "fique no jogo".
-- O menu do Roblox cobre a tela inteira, por isso o aviso aparece quando ele fecha.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)

local Feedback = require(script.Parent.Parent.Feedback)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local Menu = require(script.Parent.Parent.Ui.Menu)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local Options = require(script.Parent.Parent.Options)
local Style = require(script.Parent.Parent.Ui.Style)
local RewardsData = require(script.Parent.Parent.Ui.RewardsData)
local RewardsMenu = require(script.Parent.Parent.Ui.RewardsMenu)
local InterfaceController = require(script.Parent.InterfaceController)
local MenuController = require(script.Parent.MenuController)

local GREEN = Color3.fromRGB(150, 255, 120)
local NOTICE_W, NOTICE_H = 460, 200

local RewardsController = {}

local localPlayer = Players.LocalPlayer

local function inTutorial(): boolean
	return localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
end

-- Aviso pós-ESC (centro da tela, longe do analógico e do pulo). Devolve show(saved).
local function buildNotice(gui: ScreenGui): (boolean) -> ()
	local root = Instance.new("Frame")
	root.Name = "EscNotice"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.45)
	root.Size = UDim2.fromOffset(NOTICE_W, NOTICE_H)
	root.Visible = false
	root.ZIndex = 5
	root.Parent = gui
	local fit = Instance.new("UIScale") -- tamanho da tela
	fit.Parent = root
	local body = Menu.frame(root, 0, 0, NOTICE_W, NOTICE_H)
	local pop = Instance.new("UIScale") -- pop de entrada/saída (filho: nunca dois UIScale no mesmo objeto)
	pop.Parent = body
	Menu.block(body, "navy", 0, 0, NOTICE_W, NOTICE_H, 22, true)
	local title = Menu.label(body, NOTICE_W / 2, 44, "", 20, "c", GREEN)
	local action = Menu.button(body, "green", 70, 96, NOTICE_W - 140, 80, 16)
	local actionText = Menu.label(action, (NOTICE_W - 140) / 2, 40, "", 16)

	local serial = 0
	local stayMode = false
	local function hide(id: number)
		if id ~= serial or not root.Visible then
			return
		end
		serial += 1
		local mine = serial
		local out =
			TweenService:Create(pop, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
		out.Completed:Connect(function()
			if mine == serial then
				root.Visible = false
			end
		end)
		out:Play()
	end
	action.Activated:Connect(function()
		local id = serial
		if stayMode then
			stayMode = false
			task.spawn(function()
				local ok, info = RewardsData.stay()
				if ok then
					Feedback.play("Reward", { NoNumber = true })
					InterfaceController.toast(info)
				elseif type(info) == "number" then
					InterfaceController.toast(`BONUS AGAIN IN {Rewards.clock(info)}`)
				end
			end)
		end
		hide(id)
	end)

	return function(saved: boolean)
		local s = RewardsData.snapshot()
		stayMode = s.Ready and s.StayLeft <= 0 and s.StayPrize ~= ""
		if not saved and not stayMode then
			return
		end
		title.Text = if saved then "YOUR LEVEL IS SAVED!" else "STAY AND GET A BONUS!"
		actionText.Text = if stayMode then `KEEP PLAYING  {s.StayPrize}` else "OK"
		fit.Scale = math.max(Style.hudScale(gui) * 1.1, 0.62) -- botão >= ~50 px no celular curto
		serial += 1
		local mine = serial
		root.Visible = true
		if GuiService.ReducedMotionEnabled then
			pop.Scale = 1
		else
			pop.Scale = 0.85
			TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		Feedback.play("Reward", { NoNumber = true })
		task.delay(RewardsConfig.EscSeconds, hide, mine)
	end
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

	-- botão: mesmo tamanho e estilo dos outros da grade (ícone + nome)
	local holder = Menu.frame(gui, 0, 0, 96, 96)
	holder.Name = "RewardsButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Hud.button(holder, "orange", 0, 0, UiConfig.LowPoly.Cell, UiConfig.LowPoly.Radius, function()
		if window.IsOpen() then
			window.Close()
		else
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

	-- abre sozinha 1x por dia (mostra o dia do login), quando os dados chegam e fora do tutorial. Espera as opções
	-- salvas chegarem: gravar antes disso apagaria as opções do jogador com os padrões.
	task.delay(RewardsConfig.AutoOpenDelay, function()
		for _ = 1, 30 do
			if RewardsData.snapshot().Ready and type(localPlayer:GetAttribute("Settings")) == "string" then
				break
			end
			task.wait(0.5)
		end
		local today = RewardsData.today()
		if today == nil or type(localPlayer:GetAttribute("Settings")) ~= "string" or inTutorial() then
			return
		end
		if Options.get().RewardsDay ~= today then
			Options.set("RewardsDay", today)
			window.Open()
		end
	end)

	-- ESC: salva ao abrir; ao fechar mostra o aviso (só "salvo" se o servidor confirmou)
	local showNotice = buildNotice(gui)
	local saving: thread? = nil
	local saved = false
	GuiService.MenuOpened:Connect(function()
		saved = false
		saving = task.spawn(function()
			saved = RewardsData.save()
			saving = nil
		end)
	end)
	GuiService.MenuClosed:Connect(function()
		if inTutorial() then
			return
		end
		task.spawn(function()
			for _ = 1, 20 do -- espera o save terminar (até ~5 s)
				if saving == nil or coroutine.status(saving) == "dead" then
					break
				end
				task.wait(0.25)
			end
			showNotice(saved)
		end)
	end)
end

return RewardsController
