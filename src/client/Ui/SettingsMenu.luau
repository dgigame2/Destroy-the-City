--!strict
-- Janela SETTINGS: teclas, gráficos, som e jogo. Só tem opção que muda algo de verdade (client/Options).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Settings = require(Shared.Logic.Settings)

local Menu = require(script.Parent.Menu)
local Options = require(script.Parent.Parent.Options)

local icons = MonetizationConfig.Icons
local PW = 536
local LIGHT = Color3.fromRGB(191, 230, 255)

local SettingsMenu = {}

local KEY_ROWS = {
	Skill = { "SKILL", icons.Damage },
	Blast = { "BLAST", icons.Blast },
	Rebirth = { "EVOLVE / REBIRTH", icons.Arrows },
	Objects = { "OBJECTS", icons.Chest },
	Shop = { "SHOP", icons.Gift },
	Index = { "INDEX", icons.Star },
}
local MOUSE = { MouseButton1 = "MOUSE 1", MouseButton2 = "MOUSE 2", MouseButton3 = "MOUSE 3" }

local function row(pane: ScrollingFrame, index: number, text: string, sub: string?): Frame
	local card = Menu.block(pane, "navy", 6, 6 + (index - 1) * 66, PW, 58, 14)
	Menu.label(card, 18, if sub then 18 else 27, text, 15, "l")
	if sub then
		Menu.label(card, 18, 39, sub, 10, "l", LIGHT)
	end
	return card
end

local function toggle(card: Frame, key: string)
	local button: TextButton
	local label: TextLabel
	local function refresh()
		local on = (Options.get() :: any)[key] == true
		Menu.repaint(button, if on then "green" else "gray", 18)
		label.Text = if on then "ON" else "OFF"
	end
	button = Menu.button(card, "gray", PW - 98, 10, 84, 38, 18, function()
		Options.set(key, not (Options.get() :: any)[key])
	end)
	label = Menu.label(button, 42, 17, "", 13)
	Options.onChanged(refresh)
	refresh()
end

local function slider(card: Frame, key: string)
	local W = 200
	local track = Instance.new("TextButton")
	track.Text = ""
	track.AutoButtonColor = false
	track.BackgroundTransparency = 1
	track.Position = UDim2.fromOffset(PW - 276, 16)
	track.Size = UDim2.fromOffset(W, 26)
	track.ZIndex = 2
	track.Parent = card
	Menu.block(track, "dark", 0, 0, W, 26, 12)
	local fill = Menu.block(track, "orange", 0, 0, W, 26, 12)
	local knob = Menu.block(track, "gold", 0, -3, 32, 32, -1)
	knob.AnchorPoint = Vector2.new(0.5, 0)
	knob.ZIndex = 3
	local value = Menu.label(card, PW - 60, 28, "", 13, "l")
	local function refresh()
		local v = (Options.get() :: any)[key] :: number
		fill.Size = UDim2.fromOffset(math.max(26, W * v / 100), 26)
		knob.Position = UDim2.fromOffset(16 + (W - 32) * v / 100, -3)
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
	local W = 68
	for k, name in Settings.Qualities do
		local x = PW - 12 - W * #Settings.Qualities + (k - 1) * W
		local button = Menu.button(card, "gray", x, 10, W - 5, 38, 11, function()
			Options.set("Quality", name)
		end)
		Menu.label(button, (W - 5) / 2, 17, (names :: any)[name], 11)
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
			Menu.repaint(button, if name == chosen then "orange" else "gray", 11)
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
		local card = Menu.block(pane, "navy", 6, 6 + (index - 1) * 62, PW, 54, 14)
		Menu.icon(card, info[2], 30, 25, 40)
		Menu.label(card, 62, 25, info[1], 15, "l")
		local button = Menu.button(card, "orange", PW - 160, 7, 146, 40, 11, function()
			capture(action)
		end)
		labels[action] = Menu.label(button, 73, 18, "", 12)
	end
	local reset = Menu.button(pane, "red", PW / 2 - 105, 386, 222, 44, 14, function()
		stop()
		Options.resetKeys()
	end)
	Menu.label(reset, 111, 20, "RESET KEYS", 15)
	Menu.label(pane, PW / 2, 448, "Click a key, then press the new one (Esc cancels)", 11, "c", LIGHT)
	Options.onChanged(refresh)
	refresh()
	pane:GetPropertyChangedSignal("Visible"):Connect(stop)
	local window = pane.Parent :: GuiObject
	window:GetPropertyChangedSignal("Visible"):Connect(stop)
end

function SettingsMenu.build(): Menu.Window
	local window = Menu.window("SETTINGS", "rbxassetid://136325606268517", {
		{ Name = "KEYBINDS", Icon = icons.Mouse, Height = 466 },
		{ Name = "GRAPHICS", Icon = icons.Star, Height = 340 },
		{ Name = "AUDIO", Icon = icons.Blast, Height = 280 },
		{ Name = "GAMEPLAY", Icon = UiConfig.FormIcons.Tornado, Height = 210 },
	}, 760, 524)
	keybinds(window.Panes[1])

	local graphics = window.Panes[2]
	quality(row(graphics, 1, "QUALITY", "Auto fits your device"))
	slider(row(graphics, 2, "EFFECTS", "Particles and debris"), "Effects")
	toggle(row(graphics, 3, "OTHER PLAYERS' EFFECTS"), "OtherFx")
	toggle(row(graphics, 4, "SHADOWS"), "Shadows")
	toggle(row(graphics, 5, "CAMERA SHAKE"), "Shake")

	local audio = window.Panes[3]
	slider(row(audio, 1, "MASTER VOLUME"), "Master")
	slider(row(audio, 2, "SOUND EFFECTS"), "Sfx")
	slider(row(audio, 3, "WIND SOUND", "Your tornado loop"), "Wind")
	toggle(row(audio, 4, "MUTE ALL"), "Muted")

	local gameplay = window.Panes[4]
	slider(row(gameplay, 1, "UI SIZE"), "UiSize")
	toggle(row(gameplay, 2, "DAMAGE NUMBERS"), "Numbers")
	-- name tags e avisos
	toggle(row(gameplay, 3, "NAME TAGS", "Bought tags over tornadoes"), "NameTags")
	toggle(row(gameplay, 4, "NOTIFICATIONS", "Drops, stars and gears"), "Notices")
	gameplay.CanvasSize = UDim2.fromOffset(0, 276)
	return window
end

return SettingsMenu
