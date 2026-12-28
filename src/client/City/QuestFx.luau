--!strict
-- Efeito de quest coletada: "+60" sobe, faíscas abrem e as moedas voam até a carteira. Peças criadas uma vez e
-- reaproveitadas, em px reais da tela (fora de qualquer UIScale). Medidas em UiConfig.QuestFx.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Ui = script.Parent.Parent.Ui
local Menu = require(Ui.Menu)
local Style = require(Ui.Style)

local C = UiConfig.QuestFx
-- ícone da moeda e linha da carteira (WindClient: Coin1 = Scrap, Coin2 = Gears) para onde ela voa
local COIN = { Scrap = WindConfig.Art.ScrapIcon, Gears = WindConfig.Art.GearIcon }
local WALLET_LINE = { Scrap = "Coin1", Gears = "Coin2" }

local QuestFx = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Devolve quem toca o efeito: burst(alvo, texto, moeda ou nil = prêmio que não vai para a carteira)
function QuestFx.new(): (GuiObject, string, string?) -> ()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "QuestFx"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	local fx = Menu.frame(gui, 0, 0, 0, 0)

	local rise = Style.heavy("Rise", "", C.Text)
	rise.TextColor3 = rgb(C.Prize)
	rise.AnchorPoint = Vector2.new(0.5, 0.5)
	rise.Size = UDim2.fromOffset(0, C.Text + 4)
	rise.AutomaticSize = Enum.AutomaticSize.X
	rise.ZIndex = 21
	rise.Visible = false
	rise.Parent = fx
	local stroke = rise:FindFirstChildOfClass("UIStroke")
	local sparks: { Frame } = {}
	for i = 1, C.Sparks do
		local spark = Instance.new("Frame")
		spark.BorderSizePixel = 0
		spark.BackgroundColor3 = rgb(if i % 2 == 0 then C.Done else C.Prize)
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Size = UDim2.fromOffset(C.SparkSize, C.SparkSize)
		spark.Rotation = 45
		spark.ZIndex = 20
		spark.Visible = false
		spark.Parent = fx
		sparks[i] = spark
	end
	local chips: { ImageLabel } = {}
	for i = 1, C.Chips do
		local chip = Menu.icon(fx, COIN.Scrap, 0, 0, C.ChipSize)
		chip.ZIndex = 21
		chip.ImageTransparency = 1
		chips[i] = chip
	end

	-- a carteira pode estar escondida (tela pequena, janela aberta): aí as moedas não voam
	local function walletIcon(currency: string): GuiObject?
		local screen = playerGui:FindFirstChild("WindObjects")
		local wallet = screen and screen:FindFirstChild("Currencies")
		local line = wallet and wallet:FindFirstChild(WALLET_LINE[currency])
		local icon = line and line:FindFirstChild("Icon")
		if
			screen
			and screen:IsA("ScreenGui")
			and screen.Enabled
			and line
			and line:IsA("GuiObject")
			and line.Visible
			and icon
			and icon:IsA("GuiObject")
		then
			return icon
		end
		return nil
	end

	local serial = 0
	return function(target: GuiObject, text: string, currency: string?)
		serial += 1
		local mine = serial
		local center = target.AbsolutePosition + target.AbsoluteSize / 2 - gui.AbsolutePosition
		local reduced = GuiService.ReducedMotionEnabled
		rise.Text = text
		rise.Position = UDim2.fromOffset(center.X, center.Y + target.AbsoluteSize.Y)
		rise.TextTransparency = 0
		if stroke then
			stroke.Transparency = 0
		end
		rise.Visible = true
		local out = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, C.Hold)
		local goal: { [string]: any } = { TextTransparency = 1 }
		if not reduced then
			goal.Position = UDim2.fromOffset(center.X, center.Y + target.AbsoluteSize.Y - C.Rise)
		end
		TweenService:Create(rise, out, goal):Play()
		if stroke then
			TweenService:Create(stroke, out, { Transparency = 1 }):Play()
		end
		task.delay(C.Hold + 0.72, function()
			if mine == serial then
				rise.Visible = false
			end
		end)
		if reduced then
			return
		end
		local reach = target.AbsoluteSize.X * 0.55
		for i, spark in sparks do
			local angle = (i / #sparks) * math.pi * 2
			spark.Position = UDim2.fromOffset(center.X, center.Y)
			spark.BackgroundTransparency = 0
			spark.Visible = true
			TweenService:Create(spark, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(
					center.X + math.cos(angle) * reach,
					center.Y + math.sin(angle) * reach * 0.4
				),
				BackgroundTransparency = 1,
			}):Play()
		end
		task.delay(0.52, function()
			if mine == serial then
				for _, spark in sparks do
					spark.Visible = false
				end
			end
		end)
		local icon = currency and walletIcon(currency)
		if not icon then
			return
		end
		local dest = icon.AbsolutePosition + icon.AbsoluteSize / 2 - gui.AbsolutePosition
		for i, chip in chips do
			chip.Image = (COIN :: any)[currency]
			chip.Position = UDim2.fromOffset(center.X, center.Y)
			chip.ImageTransparency = 0
			local info = TweenInfo.new(
				C.Flight,
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.InOut,
				0,
				false,
				(i - 1) * C.FlightStep
			)
			local tween = TweenService:Create(chip, info, { Position = UDim2.fromOffset(dest.X, dest.Y) })
			tween.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed then
					chip.ImageTransparency = 1
				end
			end)
			tween:Play()
		end
	end
end

return QuestFx
