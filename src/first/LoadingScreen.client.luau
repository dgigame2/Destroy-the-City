--!strict
-- Tela de carregamento: cidade nítida, tornado à direita puxando casas e vacas, título à esquerda, barra e CLICK TO SKIP.
-- Fica no ReplicatedFirst (aparece antes do resto do jogo chegar), por isso não usa nada de Shared.
-- Conversa com o City/CityClient por atributos do jogador: LoadProgress (0..1) e CanSkip vêm de lá; aqui sai
-- SkipLoading; Entered = o jogador já pode andar, a tela some.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- arte: assets/ui/loading (cenas em assets/thumbnails/review_2812/cenas.py) e tools/loading (logo.py e textures.py)
local IMAGES = {
	City = "rbxassetid://97286626413415",
	Tornado = "rbxassetid://129783196996727",
	House = "rbxassetid://132840710732588",
	House2 = "rbxassetid://81099477409390",
	Cow = "rbxassetid://132910275067144",
	Logo = "rbxassetid://140399071084628",
	Stripes = "rbxassetid://76019632258569",
}
local CITY_ASPECT = 1920 / 1080
local TORNADO_ASPECT = 893 / 881
local LOGO_ASPECT = 1457 / 632
local NAVY, BLUE = Color3.fromRGB(12, 18, 48), Color3.fromRGB(38, 74, 168)
local YELLOW, ORANGE = Color3.fromRGB(255, 226, 72), Color3.fromRGB(255, 128, 20)
local LOOP = 16 -- segundos de uma volta das linhas de vento
local FALL = 9 -- segundos que uma casa leva girando em volta do tornado até ser engolida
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
	BackgroundColor3 = Color3.fromRGB(62, 142, 240), -- até a foto da cidade chegar
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	ClipsDescendants = true,
}, gui)

local city = image("City", IMAGES.City, 1, root)
city.AnchorPoint = Vector2.new(0.5, 0.5)
local tornado = image("Tornado", IMAGES.Tornado, 5, root)
tornado.AnchorPoint = Vector2.new(0.5, 0.5)

-- o que o tornado puxa: tamanho em px com a tela de 720 de altura; Start = em que ponto da volta começa
type Piece = { Label: ImageLabel, Size: number, Start: number, Aspect: number }
local pieces: { Piece } = {}
for _, p in
	{
		{ "House", 150, 0, 388 / 400 },
		{ "House2", 150, 0.34, 400 / 378 },
		{ "Cow", 112, 0.67, 360 / 264 },
		{ "House", 96, 0.17, 388 / 400 },
		{ "House2", 92, 0.52, 400 / 378 },
		{ "Cow", 76, 0.85, 360 / 264 },
	} :: { { any } }
do
	local label = image(p[1], (IMAGES :: any)[p[1]], 4, root)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	table.insert(pieces, { Label = label, Size = p[2], Start = p[3], Aspect = p[4] })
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
		ZIndex = 7,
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
		ZIndex = 8,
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
shade(90, 1, 0.35)
shade(0, 0.7, 1)

local logo = image("Logo", IMAGES.Logo, 10, root)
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
	ZIndex = 10,
}, root)
round(bar)
local barInner = make("UIStroke", { Color = BLUE }, bar)
local barBack = make("Frame", {
	Name = "BarBack",
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = NAVY,
	BorderSizePixel = 0,
	ZIndex = 9,
}, root)
round(barBack)
local fill = make("CanvasGroup", { -- CanvasGroup: o canto redondo recorta as listras
	Name = "Fill",
	BackgroundTransparency = 1,
	ZIndex = 11,
}, bar)
round(fill)
local paint = make("Frame", {
	Name = "Paint",
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 11,
}, fill)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(YELLOW, ORANGE) }, paint)
local stripes = image("Stripes", IMAGES.Stripes, 12, fill)
stripes.ScaleType = Enum.ScaleType.Tile

local caption = text("Caption", 10, root)
local captionStroke = make("UIStroke", { Color = NAVY }, caption)

local skip = make("Frame", {
	Name = "Skip",
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(20, 32, 84),
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
}, root)
round(skip)
local skipStroke = make("UIStroke", { Color = Color3.new(1, 1, 1) }, skip)
local skipScale = make("UIScale", {}, skip)
local skipText = text("Label", 11, skip)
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
	local logoWidth = math.min(size.X * 0.46, size.Y * 0.98)
	logo.Size = UDim2.fromOffset(logoWidth, logoWidth / LOGO_ASPECT)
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
	ContentProvider:PreloadAsync({ logo, city, tornado })
end)

local started = os.clock()
local shown = 0
local warned = false
local function draw(dt: number)
	local size = root.AbsoluteSize
	local t = os.clock() - started
	local u = size.Y / 720
	-- a cidade cobre a tela com uma sobra pequena e passeia de lado
	local width = math.max(size.X, size.Y * CITY_ASPECT) * 1.06
	city.Size = UDim2.fromOffset(width, width / CITY_ASPECT)
	city.Position = UDim2.new(0.5, math.sin(t * 0.4) * size.X * 0.012, 0.5, 0)

	-- tornado balança em volta do pé (a imagem gira pelo meio: o meio anda para o pé ficar parado)
	local height = size.Y * 0.8
	local wide = height * TORNADO_ASPECT
	local x = size.X / 2 + math.min(size.X * 0.27, size.Y * 0.5)
	local sway = math.rad(2.2) * math.sin(t * 1.7)
	tornado.Size = UDim2.fromOffset(wide * (1 + 0.012 * math.sin(t * 5)), height)
	tornado.Rotation = math.deg(sway)
	tornado.Position = UDim2.fromOffset(
		x + math.sin(sway) * height * 0.46,
		size.Y * 0.04 + height * 0.5 + (1 - math.cos(sway)) * height * 0.46
	)

	for _, p in pieces do
		local q = (t / FALL + p.Start) % 1
		local rise = math.min(1, q / 0.85) -- sobe girando; no fim (eaten) cai na boca encolhendo
		local eaten = math.max(0, (q - 0.85) / 0.15)
		local angle = q * math.pi * 6 + p.Start * 9
		local radius = wide * (0.36 + 0.2 * math.min(1, q * 2)) * (1 - eaten)
		local depth = math.sin(angle)
		local side = p.Size * u * (1 + 0.22 * depth) * math.min(1, 0.3 + q * 6) * (1 - 0.85 * eaten)
		p.Label.Size = UDim2.fromOffset(side, side / p.Aspect)
		p.Label.Position = UDim2.fromOffset(
			x + math.cos(angle) * radius,
			size.Y * (0.74 - 0.56 * rise + 0.09 * eaten) + depth * radius * 0.2
		)
		p.Label.Rotation = (t * (if p.Start > 0.5 then 50 else -50) + p.Start * 360) % 360
		p.Label.ZIndex = if depth > 0 and eaten == 0 then 6 else 4 -- na frente ou atrás do tornado
		if root.Active then -- já saindo: quem manda na transparência é o fade
			p.Label.ImageTransparency = 1 - math.min(1, q * 14)
		end
	end
	for _, w in winds do
		w.Frame.Position = UDim2.fromScale((w.Start + w.Laps * t / LOOP) % 1 * (1 + w.W) - w.W, w.Y)
	end
	logo.Position = UDim2.new(0.04, logo.Size.X.Offset / 2, 0.35, size.Y / 120 * math.sin(t * 1.3))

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
