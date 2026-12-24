--!strict
-- Tela de carregamento: mapa visto de cima desfocado e em movimento, título, barra e CLICK TO SKIP.
-- Fica no ReplicatedFirst (aparece antes do resto do jogo chegar), por isso não usa nada de Shared.
-- Conversa com o City/CityClient por atributos do jogador: LoadProgress (0..1) e CanSkip vêm de lá; aqui sai
-- SkipLoading; Entered = o jogador já pode andar, a tela some.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- arte: tools/loading (logo.py e textures.py)
local IMAGES = {
	Map = "rbxassetid://133875595785178",
	Logo = "rbxassetid://140399071084628",
	Cloud = "rbxassetid://123690606953432",
	Stripes = "rbxassetid://76019632258569",
}
local MAP_ASPECT = 1463 / 764
local LOGO_ASPECT = 1457 / 632
local NAVY, BLUE = Color3.fromRGB(12, 18, 48), Color3.fromRGB(38, 74, 168)
local YELLOW, ORANGE = Color3.fromRGB(255, 226, 72), Color3.fromRGB(255, 128, 20)
local LOOP = 16 -- segundos de uma volta do passeio pelo mapa
local GIVE_UP = 90 -- o jogo não respondeu: sai da frente de qualquer jeito
local FADE = 0.4
-- começo das etapas do CityClient sem progresso no meio: a barra anda devagar até perto da próxima enquanto espera
local STAGES = { 0.35, 0.4, 0.6 } -- o 1º alto: baixando o jogo a barra continua andando (antes parava em 4%)

local player = Players.LocalPlayer

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class)
	for key, value in props do
		(item :: any)[key] = value
	end
	item.Parent = parent
	return item
end

local function image(name: string, id: string, z: number, parent: Instance): ImageLabel
	return make("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Image = id,
		ZIndex = z,
	}, parent)
end

local gui = make("ScreenGui", {
	Name = "LoadingScreen",
	DisplayOrder = 1000,
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.None,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, -- Global deixa as listras vazarem do CanvasGroup
})
-- botão na tela toda: segura os cliques (nada de PULL por trás) e pula quando já dá
local root = make("TextButton", {
	Name = "Root",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(74, 128, 92), -- até a foto do mapa chegar
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	ClipsDescendants = true,
}, gui)

local map = image("Map", IMAGES.Map, 1, root)
map.AnchorPoint = Vector2.new(0.5, 0.5)

type Cloud = { Label: ImageLabel, Start: number, Y: number, W: number }
local clouds: { Cloud } = {}
for i, c in { { 0.62, 0.02, 0.45 }, { 0.46, 0.4, 0.62 }, { 0.76, 0.86, 0.55 }, { 0.38, 0.2, 0.6 } } do
	local label = image("Cloud", IMAGES.Cloud, 2, root)
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.ImageTransparency = c[3]
	label.Size = UDim2.fromScale(c[1], c[1])
	table.insert(clouds, { Label = label, Start = i * 0.27, Y = c[2], W = c[1] })
end

type Wind = { Frame: Frame, Start: number, Y: number, W: number, Laps: number }
local winds: { Wind } = {}
local random = Random.new(7)
for _ = 1, 9 do
	local width = random:NextNumber(0.16, 0.34)
	local frame = make("Frame", {
		Name = "Wind",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Rotation = random:NextNumber(-3, 3),
		Size = UDim2.new(width, 0, 0.004, 1),
		ZIndex = 3,
	}, root)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, frame)
	table.insert(winds, {
		Frame = frame,
		Start = random:NextNumber(),
		Y = random:NextNumber(0.05, 0.95),
		W = width,
		Laps = random:NextInteger(2, 4),
	})
end

-- escurece as bordas para o título e a barra saltarem
local function shade(rotation: number, first: number, last: number)
	local frame = make("Frame", {
		Name = "Shade",
		BackgroundColor3 = NAVY,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
	}, root)
	make("UIGradient", {
		Rotation = rotation,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, first),
			NumberSequenceKeypoint.new(0.3, 1),
			NumberSequenceKeypoint.new(0.7, 1),
			NumberSequenceKeypoint.new(1, last),
		}),
	}, frame)
end
shade(90, 0.7, 0.35)
shade(0, 0.65, 0.65)

local logo = image("Logo", IMAGES.Logo, 6, root)
logo.AnchorPoint = Vector2.new(0.5, 0.5)
logo.ScaleType = Enum.ScaleType.Fit

local function text(name: string, z: number, parent: Instance): TextLabel
	return make("TextLabel", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy),
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		ZIndex = z,
	}, parent)
end

local function round(item: Instance)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, item)
end

local bar = make("Frame", {
	Name = "Bar",
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(14, 22, 58),
	BorderSizePixel = 0,
	ZIndex = 6,
}, root)
round(bar)
local barInner = make("UIStroke", { Color = BLUE }, bar)
local barBack = make("Frame", {
	Name = "BarBack",
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = NAVY,
	BorderSizePixel = 0,
	ZIndex = 5,
}, root)
round(barBack)
local fill = make("CanvasGroup", { -- CanvasGroup: o canto redondo recorta as listras
	Name = "Fill",
	BackgroundTransparency = 1,
	ZIndex = 7,
}, bar)
round(fill)
local paint = make("Frame", {
	Name = "Paint",
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 7,
}, fill)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(YELLOW, ORANGE) }, paint)
local stripes = image("Stripes", IMAGES.Stripes, 8, fill)
stripes.ScaleType = Enum.ScaleType.Tile

local caption = text("Caption", 6, root)
local captionStroke = make("UIStroke", { Color = NAVY }, caption)

local skip = make("Frame", {
	Name = "Skip",
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(20, 32, 84),
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 6,
}, root)
round(skip)
local skipStroke = make("UIStroke", { Color = Color3.new(1, 1, 1) }, skip)
local skipScale = make("UIScale", {}, skip)
local skipText = text("Label", 7, skip)
skipText.Position = UDim2.fromScale(0.5, 0.5)
skipText.Size = UDim2.fromScale(1, 1)
skipText.TextColor3 = YELLOW

local barHeight, tile = 1, 1
local function layout()
	local size = root.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local u = size.Y / 720 -- medidas da arte: tela de 720 de altura
	local logoHeight = math.min(size.Y * 0.56, size.X * 0.92 / LOGO_ASPECT)
	logo.Size = UDim2.fromOffset(logoHeight * LOGO_ASPECT, logoHeight)
	barHeight = math.round(34 * u)
	local width = math.round(math.min(size.X * 0.5, 640 * u))
	local pad = math.max(2, math.round(4 * u))
	local y = math.round(size.Y * 0.885 + barHeight / 2)
	bar.Size = UDim2.fromOffset(width, barHeight)
	bar.Position = UDim2.new(0.5, 0, 0, y)
	barInner.Thickness = pad
	barBack.Size = UDim2.fromOffset(width + pad * 4, barHeight + pad * 4)
	barBack.Position = bar.Position
	tile = barHeight * 2
	stripes.TileSize = UDim2.fromOffset(tile, barHeight)
	stripes.Size = UDim2.fromOffset(width + tile, barHeight)
	caption.Size = UDim2.fromOffset(width, 30 * u)
	caption.Position = UDim2.new(0.5, 0, 0, size.Y * 0.843)
	caption.TextSize = math.max(12, 24 * u)
	captionStroke.Thickness = math.max(1.5, 3 * u)
	skip.Position = UDim2.fromScale(0.5, 0.752)
	skipText.TextSize = math.max(14, 27 * u)
	skip.Size = UDim2.fromOffset(skipText.TextSize * 13.8, math.max(26, 50 * u))
	skipStroke.Thickness = math.max(1.5, 3 * u)
end

local function label()
	local input = UserInputService.PreferredInput
	skipText.Text = if input == Enum.PreferredInput.Touch
		then "TAP ANYWHERE TO SKIP"
		elseif input == Enum.PreferredInput.Gamepad then "PRESS A TO SKIP"
		else "CLICK ANYWHERE TO SKIP"
end

root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(label)
label()
gui.Parent = player:WaitForChild("PlayerGui")
layout()
ReplicatedFirst:RemoveDefaultLoadingScreen()
task.spawn(function()
	ContentProvider:PreloadAsync({ logo, map })
end)

local started = os.clock()
local shown = 0
local warned = false
local function draw(dt: number)
	local size = root.AbsoluteSize
	local t = os.clock() - started
	local k = t / LOOP * 2 * math.pi
	-- a foto cobre a tela com sobra; a sobra é o quanto ela passeia
	local zoom = 1.34 + 0.07 * math.sin(k)
	local width = math.max(size.X, size.Y * MAP_ASPECT) * zoom
	local height = width / MAP_ASPECT
	map.Size = UDim2.fromOffset(width, height)
	map.Position = UDim2.new(
		0.5,
		-(width - size.X) / 2 * 0.9 * math.sin(k),
		0.5,
		-(height - size.Y) / 2 * (0.55 * math.cos(k) + 0.3)
	)
	for _, c in clouds do
		c.Label.Position = UDim2.fromScale((c.Start + t / LOOP) % 1 * (1 + c.W) - c.W, c.Y)
	end
	for _, w in winds do
		w.Frame.Position = UDim2.fromScale((w.Start + w.Laps * t / LOOP) % 1 * (1 + w.W) - w.W, w.Y)
	end
	logo.Position = UDim2.new(0.5, 0, 0.41, size.Y / 120 * math.sin(t * 1.3))

	local real = (player:GetAttribute("LoadProgress") :: number?) or 0
	if real == 0 and t > 20 and not warned then
		warned = true
		warn("[Loading] 20 s sem a cidade começar. IsLoaded:", game:IsLoaded())
	end
	local limit = real
	for _, stage in STAGES do
		if stage > real then
			limit = real + (stage - real) * 0.9
			break
		end
	end
	if shown < real then
		shown = math.min(real, shown + math.max((real - shown) * 6, 0.05) * dt)
	else
		shown += math.max(0, limit - shown) * 0.12 * dt
	end
	fill.Size = UDim2.new(shown, math.round(barHeight * (1 - shown)), 1, 0)
	stripes.Position = UDim2.fromOffset((t * tile * 1.3) % tile - tile, 0)
	caption.Text = `LOADING... {math.floor(shown * 100 + 0.5)}%`
	skipScale.Scale = 1 + 0.035 * math.sin(t * 5)
	skip.Visible = player:GetAttribute("CanSkip") == true
end
local drawing = RunService.RenderStepped:Connect(draw)

local function trySkip()
	if player:GetAttribute("CanSkip") == true then
		player:SetAttribute("SkipLoading", true)
	end
end
local keys = UserInputService.InputBegan:Connect(function(input)
	local key, kind = input.KeyCode, input.UserInputType
	if
		kind == Enum.UserInputType.MouseButton1 -- em qualquer parte da tela
		or kind == Enum.UserInputType.Touch
		or key == Enum.KeyCode.ButtonA
		or key == Enum.KeyCode.Return
		or key == Enum.KeyCode.Space
	then
		trySkip()
	end
end)

while player:GetAttribute("Entered") ~= true and os.clock() - started < GIVE_UP do
	task.wait()
end

-- some: o jogador já está solto, então os cliques passam para o jogo na hora
keys:Disconnect()
root.Active = false
root.Interactable = false
local info = TweenInfo.new(FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function fade(item: Instance, property: string)
	if (item :: any)[property] < 1 then
		TweenService:Create(item, info, { [property] = 1 }):Play()
	end
end
fade(root, "BackgroundTransparency")
for _, item in root:GetDescendants() do
	if item:IsA("CanvasGroup") then
		fade(item, "GroupTransparency")
	elseif item:IsA("GuiObject") then
		fade(item, "BackgroundTransparency")
		if item:IsA("ImageLabel") then
			fade(item, "ImageTransparency")
		elseif item:IsA("TextLabel") then
			fade(item, "TextTransparency")
		end
	elseif item:IsA("UIStroke") then
		fade(item, "Transparency")
	end
end
task.wait(FADE)
drawing:Disconnect()
gui:Destroy()
-- Sinal local somente DEPOIS do fade e da remoção da tela, não quando o personagem é liberado.
player:SetAttribute("LoadingScreenFinished", true)
