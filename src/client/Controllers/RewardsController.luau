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
local Rewards = require(Shared.Logic.Rewards)

local Feedback = require(script.Parent.Parent.Feedback)
local Menu = require(script.Parent.Parent.Ui.Menu)
local Options = require(script.Parent.Parent.Options)
local Style = require(script.Parent.Parent.Ui.Style)
local RewardsData = require(script.Parent.Parent.Ui.RewardsData)
local RewardsMenu = require(script.Parent.Parent.Ui.RewardsMenu)
local InterfaceController = require(script.Parent.InterfaceController)
local MenuController = require(script.Parent.MenuController)

local hud = RewardsConfig.Hud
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

	-- botão: ícone de presente (sem texto: a pílula embaixo leva a contagem)
	local S, P = hud.Size, hud.Pill
	local H = S + 6 + P
	local holder = Menu.frame(gui, 0, 0, S, H)
	holder.Name = "RewardsButton"
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Menu.button(holder, "purple", 0, 0, S, S, 22, function()
		if window.IsOpen() then
			window.Close()
		else
			window.Open()
		end
	end)
	button.Name = "Rewards"
	Menu.icon(button, MonetizationConfig.Icons.Gift, S / 2, S / 2, 84)
	local dot = Menu.block(holder, "red", S - 30, -6, 36, 36, 18)
	dot.Name = "Dot"
	dot.ZIndex = 4
	Menu.label(dot, 18, 18, "!", 18)
	local dotPop = Instance.new("UIScale")
	dotPop.Parent = dot
	local dotPulse = TweenService:Create(
		dotPop,
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.18 }
	)
	local pill = Menu.block(holder, "dark", 4, S + 6, S - 8, P, P / 2)
	local pillText = Menu.label(pill, (S - 8) / 2, P / 2, "", 20)

	-- lugar: ao lado direito do painel de XP (ou embaixo dele, se faltar espaço)
	local panel: GuiObject? = nil
	local function place()
		local k = math.clamp(S * Style.hudScale(gui), hud.MinPx, hud.MaxPx) / S
		scale.Scale = k
		local origin, area = gui.AbsolutePosition, gui.AbsoluteSize
		local right, top, bottom = area.X / 2, hud.Gap, hud.Gap
		if panel then
			right = panel.AbsolutePosition.X + panel.AbsoluteSize.X - origin.X
			top = panel.AbsolutePosition.Y - origin.Y
			bottom = top + panel.AbsoluteSize.Y
		end
		local x, y = Rewards.hudPlace(right, top, bottom, S * k, area.X, hud.Gap)
		holder.Position = UDim2.fromOffset(x, y)
	end
	Style.onResize(gui, place)
	task.spawn(function()
		local tornadoHud = playerGui:WaitForChild("TornadoHud", 30)
		local found = tornadoHud and tornadoHud:WaitForChild("XpBar", 30)
		if found and found:IsA("GuiObject") then
			panel = found
			found:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
			found:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		end
		place()
	end)
	place()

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

	-- bolinha + contagem; a janela aberta atualiza junto
	local pulsing = false
	local function refresh()
		local s = RewardsData.snapshot()
		dot.Visible = s.Prize
		if s.Prize ~= pulsing then
			pulsing = s.Prize
			if pulsing and not GuiService.ReducedMotionEnabled then
				dotPulse:Play()
			else
				dotPulse:Cancel()
				dotPop.Scale = 1
			end
		end
		local ready = false
		for _, gift in s.Gifts do
			ready = ready or gift.State == "ready"
		end
		pillText.Text = if ready then "OPEN!" elseif s.Next then Rewards.clock(s.Next.Left) else "DONE"
		pill.Visible = s.Ready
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
