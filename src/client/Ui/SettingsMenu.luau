--!strict
-- Janela SETTINGS: teclas, gráficos, som e jogo. Só tem opção que muda algo de verdade (client/Options).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Settings = require(Shared.Logic.Settings)

local Menu = require(script.Parent.Menu)
local WindowFx = require(script.Parent.WindowFx)
local Options = require(script.Parent.Parent.Options)

local icons = MonetizationConfig.Icons
local PW = 536
local LIGHT = Color3.fromHex("#F5F8FF")

local SettingsMenu = {}

local KEY_ROWS = {
	Skill = { "SKILL", icons.Damage },
	Blast = { "PULL", UiConfig.QuestHud.Icons.Pull },
	ObjectSkill = { "OBJECT SKILL", icons.Chest },
	Rebirth = { "EVOLVE / REBIRTH", icons.Arrows },
	Objects = { "OBJECTS", icons.Chest },
	Shop = { "SHOP", icons.Basket },
	Index = { "INDEX", icons.Index },
}
local MOUSE = { MouseButton1 = "MOUSE 1", MouseButton2 = "MOUSE 2", MouseButton3 = "MOUSE 3" }

local function row(pane: ScrollingFrame, index: number, text: string, sub: string?): Frame
	local card = Menu.block(pane, "windowSettingsTile", 6, 6 + (index - 1) * 76, PW, 68, 14)
	Menu.label(card, 18, if sub then 22 else 34, text, 16, "l")
	if sub then
		Menu.label(card, 18, 46, sub, 10.5, "l", LIGHT)
	end
	WindowFx.card(card, index)
	return card
end

-- allowed: nil = sempre pode; false agora = botão travado em OFF (ex.: SHADOWS no gráfico Low)
local function toggle(card: Frame, key: string, allowed: (() -> boolean)?)
	local button: TextButton
	local label: TextLabel
	local function refresh()
		local locked = allowed ~= nil and not allowed()
		local on = not locked and (Options.get() :: any)[key] == true
		Menu.repaint(button, if on then "green" else "gray", 18)
		label.Text = if on then "ON" else "OFF"
	end
	button = Menu.button(card, "gray", PW - 118, 9, 104, 50, 20, function()
		if allowed == nil or allowed() then
			Options.set(key, not (Options.get() :: any)[key])
		end
	end)
	label = Menu.label(button, 52, 22, "", 16)
	Options.onChanged(refresh)
	refresh()
end

local function slider(card: Frame, key: string)
	local W = 200
	local track = Instance.new("TextButton")
	track.Text = ""
	track.AutoButtonColor = false
	track.BackgroundTransparency = 1
	track.Position = UDim2.fromOffset(PW - 286, 19)
	track.Size = UDim2.fromOffset(W, 30)
	track.ZIndex = 2
	track.Parent = card
	Menu.block(track, "dark", 0, 0, W, 30, 14)
	local fill = Menu.block(track, "cyan", 0, 0, W, 30, 14)
	local knob = Menu.block(track, "cyan", 0, -5, 40, 40, -1)
	knob.AnchorPoint = Vector2.new(0.5, 0)
	knob.ZIndex = 3
	local value = Menu.label(card, PW - 70, 34, "", 15, "l")
	local function refresh()
		local v = (Options.get() :: any)[key] :: number
		fill.Size = UDim2.fromOffset(math.max(30, W * v / 100), 30)
		knob.Position = UDim2.fromOffset(20 + (W - 40) * v / 100, -5)
		value.Text = `{v}%`
	end
	local dragging = false
	local function drag(x: number)
		local part = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		Options.set(key, math.floor(part * 100 + 0.5))
	end
	track.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			drag(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			drag(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	Options.onChanged(refresh)
	refresh()
end

local function quality(card: Frame)
	local names = { Auto = "AUTO", Low = "LOW", Medium = "MED", High = "HIGH" }
	local buttons: { [string]: TextButton } = {}
	local W = 80
	for k, name in Settings.Qualities do
		local x = PW - 12 - W * #Settings.Qualities + (k - 1) * W
		local button = Menu.button(card, "gray", x - 10, 9, W - 6, 50, 12, function()
			Options.set("Quality", name)
		end)
		Menu.label(button, (W - 6) / 2, 22, (names :: any)[name], 14)
		buttons[name] = button
	end
	local shown = ""
	local function refresh()
		local chosen = Options.get().Quality
		if chosen == shown then
			return
		end
		shown = chosen
		for name, button in buttons do
			Menu.repaint(button, if name == chosen then "cyan" else "windowSettingsTile", 11)
		end
	end
	Options.onChanged(refresh)
	refresh()
end

local function keybinds(pane: ScrollingFrame)
	local waiting: RBXScriptConnection? = nil
	local labels: { [string]: TextLabel } = {}
	local function refresh()
		for action, label in labels do
			local key = Options.get().Keys[action]
			label.Text = (MOUSE :: any)[key] or string.upper(key)
		end
	end
	local function stop()
		if waiting then
			waiting:Disconnect()
			waiting = nil
		end
		-- solta depois: a mesma entrada que escolheu a tecla não dispara o atalho
		task.defer(function()
			Options.Capturing = false
		end)
		refresh()
	end
	local function capture(action: string)
		stop()
		labels[action].Text = "PRESS A KEY"
		task.defer(function()
			Options.Capturing = true
			waiting = UserInputService.InputBegan:Connect(function(input)
				local kind = input.UserInputType.Name
				if input.KeyCode == Enum.KeyCode.Escape then
					stop()
				elseif input.UserInputType == Enum.UserInputType.Keyboard then
					if Options.bind(action, input.KeyCode.Name) then
						stop()
					end
				elseif (MOUSE :: any)[kind] then
					Options.bind(action, kind)
					stop()
				end
			end)
		end)
	end
	for index, action in Settings.Actions do
		local info = (KEY_ROWS :: any)[action]
		local card = Menu.block(pane, "windowSettingsTile", 6, 6 + (index - 1) * 72, PW, 64, 14)
		Menu.icon(card, info[2], 32, 32, 46)
		WindowFx.card(card, index)
		Menu.label(card, 66, 32, info[1], 16, "l")
		local button = Menu.button(card, "gray", PW - 190, 7, 176, 50, 12, function()
			capture(action)
		end)
		labels[action] = Menu.label(button, 88, 22, "", 15)
	end
	local reset = Menu.button(pane, "red", PW / 2 - 120, 452, 252, 54, 14, function()
		stop()
		Options.resetKeys()
	end)
	Menu.label(reset, 126, 25, "RESET KEYS", 17)
	WindowFx.card(reset, 0)
	Menu.label(pane, PW / 2, 526, "Click a key, then press the new one (Esc cancels)", 11, "c", LIGHT)
	Options.onChanged(refresh)
	refresh()
	pane:GetPropertyChangedSignal("Visible"):Connect(stop)
	local window = pane.Parent :: GuiObject
	window:GetPropertyChangedSignal("Visible"):Connect(stop)
end

function SettingsMenu.build(): Menu.Window
	local window = Menu.window("SETTINGS", icons.Gear, {
		{ Name = "GRAPHICS", Icon = icons.SettingsGraphics, Height = 392 },
		{ Name = "AUDIO", Icon = icons.SettingsAudio, Height = 392 },
		{ Name = "GAMEPLAY", Icon = icons.SettingsGameplay, Height = 392 },
		{ Name = "KEYBINDS", Icon = icons.Mouse, Height = 552 },
	}, 760, 524, "cyan")
	Menu.firstView(window, 1, function(graphics)
		quality(row(graphics, 1, "QUALITY", "Auto fits your device"))
		slider(row(graphics, 2, "EFFECTS", "Particles and debris"), "Effects")
		toggle(row(graphics, 3, "OTHER PLAYERS' EFFECTS"), "OtherFx")
		toggle(row(graphics, 4, "SHADOWS", "Off on Low quality"), "Shadows", Options.shadowsAllowed)
		toggle(row(graphics, 5, "CAMERA SHAKE", "And device vibration"), "Shake")
	end)
	Menu.firstView(window, 2, function(audio)
		slider(row(audio, 1, "MASTER VOLUME"), "Master")
		slider(row(audio, 2, "SOUND EFFECTS"), "Sfx")
		slider(row(audio, 3, "WIND SOUND", "Your tornado loop"), "Wind")
		slider(row(audio, 4, "MUSIC"), "Music")
		toggle(row(audio, 5, "MUTE ALL"), "Muted")
	end)
	Menu.firstView(window, 3, function(gameplay)
		slider(row(gameplay, 1, "UI SIZE"), "UiSize")
		toggle(row(gameplay, 2, "DAMAGE NUMBERS"), "Numbers")
		-- name tags e avisos
		toggle(row(gameplay, 3, "NAME TAGS", "Bought tags over tornadoes"), "NameTags")
		toggle(row(gameplay, 4, "NOTIFICATIONS", "Drops, stars and gears"), "Notices")
		toggle(row(gameplay, 5, "AUTO EVOLVE", "Evolve when the XP bar is full"), "AutoEvolve")
	end)
	Menu.firstView(window, 4, keybinds)
	return window
end

return SettingsMenu
