--!strict
-- Barra de vida em cima do que está apanhando perto do seu tornado (a vida vem do CityClient; aqui só desenha).
-- Objeto que cai no primeiro golpe não mostra barra. Construção acima da sua forma fica laranja e diz o nível dela.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MatchCity = require(Shared.Logic.MatchCity)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)

local CityClient = require(script.Parent.CityClient)
local Style = require(script.Parent.Parent.Ui.Style)

local TargetBars = {}

type Bar = { Id: number, Until: number, Part: BasePart, Fill: Frame, Label: TextLabel, Gui: BillboardGui }

local localPlayer = Players.LocalPlayer
local tcfg = TornadoConfig :: Tornado.Config
local C = UiConfig.TargetBar
local bars: { Bar } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function build(folder: Folder): Bar
	local part = Instance.new("Part")
	part.Name = "TargetBar"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Parent = folder

	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(C.Width, C.Height + C.Text)
	gui.Enabled = false
	gui.Parent = part

	local label = Style.label("Text", "", C.Text)
	label.Size = UDim2.new(1, 0, 0, C.Text)
	label.Parent = gui

	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(0, C.Text)
	back.Size = UDim2.new(1, 0, 0, C.Height)
	back.BackgroundColor3 = rgb(C.Back)
	back.BorderSizePixel = 0
	back.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = back
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.new(0, 0, 0)
	outline.Thickness = 3
	outline.Parent = back

	local fill = Instance.new("Frame")
	fill.Position = UDim2.fromOffset(2, 2)
	fill.BorderSizePixel = 0
	fill.Parent = back
	corner:Clone().Parent = fill

	return { Id = 0, Until = 0, Part = part, Fill = fill, Label = label, Gui = gui }
end

local function short(n: number): string
	return if n >= 1000 then string.format("%.1fK", n / 1000) else tostring(math.ceil(n))
end

-- A barra que já é deste alvo, uma livre ou a que vai sumir primeiro.
local function barFor(id: number): Bar
	local oldest = bars[1]
	for _, bar in bars do
		if bar.Id == id then
			return bar
		end
		if bar.Until < oldest.Until then
			oldest = bar
		end
	end
	return oldest
end

local function hide(bar: Bar)
	bar.Id, bar.Until = 0, 0
	bar.Gui.Enabled = false
end

local function onDamaged(id: number, info: MatchCity.Info, groundY: number, hp: number)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	local radius = Tornado.radius(tcfg, level)
	local b, p = info.Box, root.Position
	local near = Vector2.new(math.clamp(p.X, b[1], b[3]) - p.X, math.clamp(p.Z, b[2], b[4]) - p.Z).Magnitude
	if near > radius * C.Reach + C.ReachExtra then
		return
	end
	local bar = barFor(id)
	bar.Id, bar.Until = id, os.clock() + C.Seconds
	-- prédio alto: a barra fica na altura do tornado, não no telhado
	local y = groundY + math.min(info.Height, radius * C.MaxHeight) + C.Above
	bar.Part.Position = Vector3.new((b[1] + b[3]) / 2, y, (b[2] + b[4]) / 2)
	local ratio = math.clamp(hp / info.MaxHp, 0, 1)
	bar.Fill.Size = UDim2.new(ratio, -4 * ratio, 1, -4)
	local classStrong = info.Class > Tornado.form(tcfg, level)
	local lowLevel = level < info.MinLevel
	local strong = classStrong or lowLevel
	bar.Fill.BackgroundColor3 = rgb(if strong then C.Strong else C.Fill)
	local text = `{short(hp)}/{short(info.MaxHp)}`
	if strong then
		local need = if classStrong then tcfg.Forms[info.Class].From else 0
		text ..= `  LVL {math.max(need, info.MinLevel)}`
	end
	bar.Label.Text = text
	bar.Gui.Enabled = true
end

function TargetBars.init()
	local folder = Instance.new("Folder")
	folder.Name = "TargetBars"
	folder.Parent = Workspace
	for i = 1, C.Max do
		bars[i] = build(folder)
	end
	CityClient.onDamaged(onDamaged)
	CityClient.onDestroyed(function(id: number)
		for _, bar in bars do
			if bar.Id == id then
				hide(bar)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			for _, bar in bars do
				if bar.Id ~= 0 and os.clock() > bar.Until then
					hide(bar)
				end
			end
		end
	end)
end

return TargetBars
