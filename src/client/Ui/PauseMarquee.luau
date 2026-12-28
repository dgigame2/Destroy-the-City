--!strict
-- Faixas do menu do Roblox (ESC): duas tiras com texto rolando que deslizam para dentro quando o jogador abre o menu
-- (a hora em que pensa em sair). Só promete o que o jogo faz. Não captura toque.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config.RewardsConfig).Marquee
local Style = require(script.Parent.Style)

local PauseMarquee = {}

-- gui.Enabled é do chamador (o tutorial desliga). Devolve a ScreenGui.
function PauseMarquee.new(playerGui: Instance): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "PauseMarquee"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = Config.DisplayOrder
	gui.Parent = playerGui

	local strips: { { Frame: Frame, Row: Frame, Top: boolean, Unit: number, Height: number } } = {}
	for _, top in { true, false } do
		local frame = Instance.new("Frame")
		frame.Name = if top then "Top" else "Bottom"
		frame.BackgroundColor3 = Color3.fromRGB(Config.Color[1], Config.Color[2], Config.Color[3])
		frame.BorderSizePixel = 0
		frame.ClipsDescendants = true
		frame.Visible = false
		frame.AnchorPoint = Vector2.new(0, if top then 0 else 1)
		frame.Parent = gui
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Parent = frame
		table.insert(strips, {
			Frame = frame,
			Row = row,
			Top = top,
			Unit = 0,
			Height = 0,
		})
	end

	local function build()
		local look: any = if Players.LocalPlayer:GetAttribute("SprintOffer") == true then Config.Sprint else Config
		local view = gui.AbsoluteSize
		local height = math.clamp(math.floor(view.Y * Config.Height), Config.MinPx, Config.MaxPx)
		for _, strip in strips do
			local unit = height * look.Unit
			strip.Unit, strip.Height = unit, height
			strip.Frame.Size = UDim2.new(1, 0, 0, height)
			strip.Frame.BackgroundColor3 = Color3.fromRGB(look.Color[1], look.Color[2], look.Color[3])
			strip.Row:ClearAllChildren()
			strip.Row.Size = UDim2.fromOffset(unit, height)
			for i = 0, math.ceil(view.X / unit) + 1 do
				local icon = Instance.new("ImageLabel")
				icon.BackgroundTransparency = 1
				icon.Image = look.Icon
				icon.Size = UDim2.fromOffset(height * 0.8, height * 0.8)
				icon.Position = UDim2.fromOffset(i * unit, height * 0.1)
				icon.Parent = strip.Row
				local label = Style.heavy("Text", if strip.Top then look.TopText else look.BottomText, 40)
				label.RichText = true
				label.TextScaled = true
				label.Position = UDim2.fromOffset(i * unit + height, height * 0.14)
				label.Size = UDim2.fromOffset(unit - height * 1.4, height * 0.72)
				label.Parent = strip.Row
			end
		end
	end

	local open, elapsed = false, 0
	local scroll: RBXScriptConnection? = nil

	local function slide(shown: boolean)
		open = shown
		local seconds = if GuiService.ReducedMotionEnabled then 0 else Config.SlideSeconds
		for _, strip in strips do
			local y = if strip.Top then 0 else 1
			local away = if strip.Top then -strip.Height else strip.Height
			if shown then
				strip.Frame.Position = UDim2.new(0, 0, y, away)
				strip.Frame.Visible = true
			end
			local tween = TweenService:Create(
				strip.Frame,
				TweenInfo.new(
					seconds,
					Enum.EasingStyle.Back,
					if shown then Enum.EasingDirection.Out else Enum.EasingDirection.In
				),
				{ Position = UDim2.new(0, 0, y, if shown then 0 else away) }
			)
			if not shown then
				tween.Completed:Once(function()
					if not open then
						strip.Frame.Visible = false
						if scroll then
							scroll:Disconnect()
							scroll = nil
						end
					end
				end)
			end
			tween:Play()
		end
	end

	GuiService.MenuOpened:Connect(function()
		build()
		slide(true)
		if scroll == nil and not GuiService.ReducedMotionEnabled then
			scroll = RunService.RenderStepped:Connect(function(dt)
				elapsed += dt
				for _, strip in strips do
					local offset = (elapsed * Config.Speed * strip.Height) % strip.Unit
					-- a de cima anda para a esquerda, a de baixo para a direita
					strip.Row.Position = UDim2.fromOffset(if strip.Top then -offset else offset - strip.Unit, 0)
				end
			end)
		end
	end)
	GuiService.MenuClosed:Connect(function()
		slide(false)
	end)

	return gui
end

return PauseMarquee
