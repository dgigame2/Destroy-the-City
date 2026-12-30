--!strict
-- Padrão visual "Depth Stack" do goat: sombra azulada, gradiente, elevação (lift) e contorno uniforme.
-- Estrutura das referências de UI: janelas claras com cabeçalho colorido e X vermelho, cards por raridade
-- com listras diagonais, etiquetas de preço verdes, atalhos-ícone.
-- Cores: paleta "Diorama" (Config/PaletteConfig), tirada dos mapas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PaletteConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.PaletteConfig)
local config = ReplicatedStorage:WaitForChild("Shared").Config
local ShopPalette = require(config.ShopPalette)
local WindowPalette = require(config.WindowPalette)
local UiPalette = require(config.UiPalette)
local IconConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.IconConfig)
local UiConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.UiConfig)

local WindConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.WindConfig)
local UiLayout = require(ReplicatedStorage:WaitForChild("Shared").Logic.UiLayout)

local Motion = require(script.Parent.Motion)
local Options = require(script.Parent.Parent.Options)

local Style = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
Style.rgb = rgb

Style.Font = (Enum.Font :: any)[PaletteConfig.Font] :: Enum.Font
Style.TextStroke = rgb(PaletteConfig.Ink)
Style.Shadow = rgb(PaletteConfig.Shadow)
Style.Robux = utf8.char(0xE002) -- ícone de Robux das fontes do Roblox

-- cores de texto/barras prontas (Style.Colors.Gold etc.)
Style.Colors = {} :: { [string]: Color3 }
for name, c in PaletteConfig.Text do
	Style.Colors[name] = rgb(c)
end

export type Theme = { Top: Color3, Bottom: Color3, Outline: Color3 }

local function theme(name: string): Theme
	local t = PaletteConfig.Themes[name]
	assert(t, "tema inexistente no PaletteConfig: " .. name)
	return { Top = rgb(t.Top), Bottom = rgb(t.Bottom), Outline = rgb(t.Outline) }
end

-- Nomes usados pelas telas -> tema da paleta Diorama.
Style.Themes = {
	Blue = theme("Sky"),
	LightBlue = theme("Sea"),
	Green = theme("Grass"),
	Yellow = theme("Sand"),
	Red = theme("Roof"),
	Purple = theme("Violet"),
	Pink = theme("Blossom"),
	Orange = theme("Sunset"),
	Gray = theme("Stone"),
	Paper = theme("Paper"),
	Night = theme("Night"),
	-- raridades
	Common = theme("Stone"),
	Rare = theme("Sky"),
	Epic = theme("Violet"),
	Legendary = theme("Sand"),
}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

-- Painel com profundidade. Retorna (holder, face): posicione/dimensione o holder; conteúdo vai na face.
function Style.panel(name: string, t: Theme, radius: number?): (Frame, Frame)
	local r = radius or 18
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1

	-- 1. Shadow
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.Position = UDim2.fromOffset(0, 6)
	shadow.BackgroundColor3 = Style.Shadow
	shadow.BackgroundTransparency = PaletteConfig.ShadowTransparency
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 1
	corner(shadow, r)
	shadow.Parent = holder

	-- 2. Gradient
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	corner(face, r)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(t.Top, t.Bottom)
	gradient.Parent = face

	-- studs, como no resto da UI
	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Image = WindConfig.Art.Stud
	studs.ImageTransparency = 0.8
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(32, 32)
	studs.Size = UDim2.fromScale(1, 1)
	studs.ZIndex = 2
	corner(studs, r)
	studs.Parent = face

	-- 4. Outline
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = t.Outline
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = face
	face.Parent = holder

	-- 3. Lift
	local lift = Instance.new("Frame")
	lift.Name = "Lift"
	lift.AnchorPoint = Vector2.new(0.5, 0)
	lift.Position = UDim2.new(0.5, 0, 0, 5)
	lift.Size = UDim2.new(1, -12, 0.3, 0)
	lift.BackgroundColor3 = Color3.new(1, 1, 1)
	lift.BackgroundTransparency = PaletteConfig.Lift
	lift.BorderSizePixel = 0
	lift.ZIndex = 3
	corner(lift, math.max(r - 6, 4))
	lift.Parent = face

	return holder, face
end

-- Listras diagonais suaves dentro de uma face (cards por raridade, referência "store").
function Style.stripes(face: Frame)
	local clip = Instance.new("Frame")
	clip.Name = "Stripes"
	clip.BackgroundTransparency = 1
	clip.Size = UDim2.fromScale(1, 1)
	clip.ClipsDescendants = true
	clip.ZIndex = 2
	corner(clip, 16)
	for i = -6, 14 do
		local stripe = Instance.new("Frame")
		stripe.BackgroundColor3 = Color3.new(1, 1, 1)
		stripe.BackgroundTransparency = 0.87
		stripe.BorderSizePixel = 0
		stripe.AnchorPoint = Vector2.new(0.5, 0.5)
		stripe.Position = UDim2.fromScale(i * 0.12, 0.5)
		stripe.Size = UDim2.new(0, 14, 2.5, 0)
		stripe.Rotation = 30
		stripe.ZIndex = 2
		stripe.Parent = clip
	end
	clip.Parent = face
end

-- ===== visual "studs" (desenho aprovado): contorno preto, lábio 3D, borda em degradê e studs discretos.
-- Só com Frames, para o UIScale acompanhar.
type Skin = {
	Top: Color3,
	Bottom: Color3,
	EdgeTop: Color3,
	EdgeBottom: Color3,
	Lip: Color3,
	Radius: number,
	Glint: boolean,
	Keep: boolean, -- botão verde de compra: fica com studs até nas janelas flat
}

local function hex(code: string): Color3
	return Color3.fromHex(code)
end

-- topo, base, borda em cima, borda embaixo, lábio
local THEMES: { [string]: { string } } = {
	shopBuy = ShopPalette.Buy,
	shopBlocked = ShopPalette.Blocked,
	shopPanel = ShopPalette.Panel,
	shopData = ShopPalette.Surface,
	shopHeader = ShopPalette.Header,
	shopNav = ShopPalette.Active,
	shopShell = WindowPalette.Neutral,
	shopCandy = ShopPalette.Candy,
	shopGalaxy = ShopPalette.Galaxy,
	shopCandyTile = ShopPalette.CandyTile,
	shopGalaxyTile = ShopPalette.GalaxyTile,
	shopCandyAction = ShopPalette.CandyAction,
	shopGalaxyAction = ShopPalette.GalaxyAction,
	shopStarter = ShopPalette.Starter,
	shopStarterTile = ShopPalette.StarterTile,
	shopStrip = ShopPalette.Strip,
	shopStripTile = ShopPalette.StripTile,
	shopButton = ShopPalette.Button,
	rewardPanel = ShopPalette.RewardPanel,
	rewardData = ShopPalette.RewardData,
	shopOwned = ShopPalette.Owned,
	offerOrange = ShopPalette.Offer.Orange,
	offerSteel = ShopPalette.Offer.Steel,
	offerMagenta = ShopPalette.Offer.Magenta,
	offerViolet = ShopPalette.Offer.Violet,
	offerCyan = ShopPalette.Offer.Cyan,
	offerGold = ShopPalette.Offer.Gold,
	windowIndex = WindowPalette.Index,
	windowIndexTile = WindowPalette.IndexTile,
	windowObjects = WindowPalette.Objects,
	windowObjectsTile = WindowPalette.ObjectsTile,
	windowSettings = WindowPalette.Settings,
	windowSettingsTile = WindowPalette.SettingsTile,
	windowFreeSkin = WindowPalette.FreeSkin,
	windowFreeSkinTile = WindowPalette.FreeSkinTile,
	windowRewards = WindowPalette.Rewards,
	windowRewardsTile = WindowPalette.RewardsTile,
	windowRewardsDay = WindowPalette.RewardsDay,
	windowRewardsDone = WindowPalette.RewardsDone,
	windowRewardsBig = WindowPalette.RewardsBig,
	-- janela TOP 10: ciano de navegação, ouro, prata e bronze
	topBlue = { "72D5FF", "2B9FDC", "DCF6FF", "1C7FB8", "0B3A58" },
	topFirst = { "FFD35C", "E39A00", "FFF0B8", "B87600", "6B4200" },
	topSecond = { "C9D3E6", "8E9BB5", "F6F9FF", "74819B", "414A5E" },
	topThird = { "EDA06A", "B9642C", "FFD9BC", "934A1B", "552808" },
	freeReward = UiPalette.FreeReward,
	orange = { "FFD36E", "E08F16", "FFF3CC", "B8740C", "5A3600" },
	gold = { "FFC23A", "D9760A", "FFF3CC", "FFD36E", "5A3600" },
	navy = { "25508A", "17335C", "7FB0EA", "2A568F", "0A1730" },
	cyan = { "72D5FF", "2B9FDC", "DCF6FF", "1C7FB8", "0B3A58" },
	red = { "B8405A", "681E31", "FFC3C7", "7D2439", "330C16" },
	pink = { "FF9CCB", "F65AA6", "FFE7C8", "D8438A", "6B1A45" }, -- raridade Mythic
	ready = { "79D770", "3DB131", "C9F5C2", "349529", "0F4A14" }, -- REBIRTH: verde da barra de XP cheia
	green = { "82DFCC", "3F9F89", "D8FFF4", "2F8371", "12423A" },
	purple = { "8F5CE6", "4A287B", "D6BDFF", "5A32A0", "1F0D3D" },
	gray = { "4E607A", "3A485D", "8398B6", "2F3C50", "1A2330" },
	slate = { "4A5A80", "2D3A5C", "8296C2", "26314F", "0C1222" }, -- SPRINT desligado
	dark = { "0D1A31", "142848", "1F3D6B", "1F3D6B", "08111F" },
}

-- radius < 0 = pílula/círculo
local function skinOf(themeName: string, radius: number, glint: boolean?): Skin
	local t = THEMES[themeName]
	assert(t, "tema inexistente: " .. themeName)
	return {
		Top = hex(t[1]),
		Bottom = hex(t[2]),
		EdgeTop = hex(t[3]),
		EdgeBottom = hex(t[4]),
		Lip = hex(t[5]),
		Radius = radius,
		Glint = glint ~= false,
		Keep = themeName == "shopBuy",
	}
end

-- chave = id da arte antiga
local skins: { [string]: Skin } = {}
do
	local hudArt, art = UiConfig.HudArt, WindConfig.Art
	skins[hudArt.Panel] = skinOf("navy", 56, false)
	skins[hudArt.XpTrack] = skinOf("dark", -1, false)
	skins[hudArt.XpFill] = skinOf("cyan", -1)
	skins[hudArt.Evolve] = skinOf("ready", 22, false)
	skins[hudArt.KeyR] = skinOf("gold", 12, false)
	skins[hudArt.Key] = skinOf("navy", 12, false)
	skins[hudArt.Blast] = skinOf("cyan", -1)
	skins[hudArt.Window] = skinOf("navy", 26)
	skins[hudArt.WindowTitle] = skinOf("orange", 16)
	skins[hudArt.WindowClose] = skinOf("red", 14)
	skins[art.Row] = skinOf("windowObjectsTile", 16)
	skins[art.Buy] = skinOf("orange", 14)
	skins[art.RobuxBuy] = skinOf("shopBuy", 14)
	skins[art.Equip] = skinOf("cyan", 14) -- verde e so de compra com Robux
	skins[art.Unequip] = skinOf("red", 14)
	skins[art.Locked] = skinOf("gray", 14)
	skins[art.Other] = skinOf("gray", 14)
	skins[art.ButtonBase] = skinOf("cyan", 22)
	skins[art.SlotEmpty] = skinOf("gray", 16)
	skins[art.SlotOn] = skinOf("orange", 16)
end

local function layer(parent: GuiObject, name: string, radius: UDim, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = z
	local round = Instance.new("UICorner")
	round.CornerRadius = radius
	round.Parent = frame
	frame.Parent = parent
	return frame
end

local function vertical(parent: GuiObject, top: Color3, bottom: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Parent = parent
end

-- Studs discretos repetidos, recortados pelos cantos.
function Style.studs(parent: GuiObject, radius: UDim, z: number): ImageLabel
	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Image = UiConfig.Icons.StudTile
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(28, 28)
	studs.Size = UDim2.fromScale(1, 1)
	studs.ZIndex = z
	local round = Instance.new("UICorner")
	round.CornerRadius = radius
	round.Parent = studs
	studs.Parent = parent
	return studs
end

-- Faixa escura de profundidade embaixo do bloco (px). A face de cima ocupa o resto: centralize ícone e texto
-- na face, não no retângulo todo (Menu.mid).
Style.Depth = 5

-- camadas aninhadas: nas telas com ZIndexBehavior Global, filho do mesmo ZIndex desenha por cima do pai
local function draw(target: GuiObject, s: Skin): Frame
	local z = target.ZIndex
	local pill = s.Radius < 0
	local function round(inset: number): UDim
		return if pill then UDim.new(0.5, 0) else UDim.new(0, math.max(s.Radius - inset, 2))
	end
	local root = layer(target, "Skin", round(0), Color3.new(0, 0, 0), z)
	local lip = layer(root, "Lip", round(4), s.Lip, z)
	lip.Position = UDim2.fromOffset(4, 4)
	lip.Size = UDim2.new(1, -8, 1, -8)
	local edge = layer(lip, "Edge", round(4), Color3.new(1, 1, 1), z)
	edge.Size = UDim2.new(1, 0, 1, -Style.Depth)
	vertical(edge, s.EdgeTop, s.EdgeBottom)
	local face = layer(edge, "Face", round(7), Color3.new(1, 1, 1), z)
	face.Position = UDim2.fromOffset(3, 3)
	face.Size = UDim2.new(1, -6, 1, -6)
	vertical(face, s.Top, s.Bottom)
	face:SetAttribute("KeepStuds", s.Keep) -- antes dos studs: Style.flat olha na hora em que eles entram
	local studs = Style.studs(face, round(7), z)
	if s.Glint then
		-- dois brilhos diagonais retos
		local glint = layer(studs, "Glint", round(7), Color3.new(1, 1, 1), z)
		local bands = Instance.new("UIGradient")
		bands.Rotation = 20
		local keys = {}
		for _, k in
			{
				{ 0, 1 },
				{ 0.11, 1 },
				{ 0.115, 0.72 },
				{ 0.17, 0.72 },
				{ 0.175, 1 },
				{ 0.78, 1 },
				{ 0.785, 0.72 },
				{ 0.87, 0.72 },
				{ 0.875, 1 },
				{ 1, 1 },
			}
		do
			table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
		end
		bands.Transparency = NumberSequence.new(keys)
		bands.Parent = glint
	end
	return root
end

-- Janelas e pop-ups (25/12): estilo flat do pop-up de oferta. Some com studs, faixas diagonais paradas (Glint é filho
-- dos studs) e listras de tudo que está ou entrar em `root`; cores, bordas, animações e ícones não mudam.
-- O HUD não chama isto: continua com studs.
local FLAT_HIDES = { Studs = true, Drift = true, Stripes = true }
function Style.flat(root: Instance)
	local function hide(d: Instance)
		local parent = d.Parent -- pode já ter saído da árvore (sinal adiado)
		if FLAT_HIDES[d.Name] and d:IsA("GuiObject") and not (parent and parent:GetAttribute("KeepStuds")) then
			d.Visible = false
		end
	end
	for _, d in root:GetDescendants() do
		hide(d)
	end
	root.DescendantAdded:Connect(hide)
end

-- Pinta um Frame qualquer com o bloco (o conteúdo vai com ZIndex maior).
local function semanticCaption(label: TextLabel, color: string, outlineHidden: boolean)
	label.TextColor3 = hex(color)
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Transparency = if outlineHidden then 1 else 0
	end
end

function Style.shopCaption(label: TextLabel, buyable: boolean)
	-- comprável = preço em Robux: branco com contorno preto, nunca tinta escura
	semanticCaption(label, if buyable then "FFFFFF" else ShopPalette.Text, false)
end

function Style.ownedCaption(label: TextLabel)
	semanticCaption(label, ShopPalette.OwnedInk, false)
end

function Style.freeRewardCaption(label: TextLabel)
	semanticCaption(label, UiPalette.BuyInk, true)
end

function Style.paint(target: GuiObject, themeName: string, radius: number?, glint: boolean?)
	target.BackgroundTransparency = 1
	draw(target, skinOf(themeName, radius or 16, glint))
end

function Style.block(
	name: string,
	themeName: string,
	size: UDim2,
	zIndex: number,
	radius: number?,
	glint: boolean?
): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.ZIndex = zIndex
	Style.paint(frame, themeName, radius, glint)
	return frame
end

-- Troca a imagem antiga pelo bloco com studs; acompanha mudança de Image (estado do botão) e de ZIndex.
function Style.skin(target: ImageLabel | ImageButton)
	local current: Frame? = nil
	local applied: Skin? = nil
	local function refresh()
		local s = skins[target.Image]
		if s == applied then
			return
		end
		if current then
			current:Destroy()
			current = nil
		end
		applied = s
		target.ImageTransparency = if s then 1 else 0
		if s then
			current = draw(target, s)
		end
	end
	target:GetPropertyChangedSignal("Image"):Connect(refresh)
	target:GetPropertyChangedSignal("ZIndex"):Connect(function()
		applied = nil
		refresh()
	end)
	refresh()
end

-- Enfeites do botão REBIRTH: tornado apagado no meio e as setas à direita. Retorna as setas.
function Style.rebirthDecor(button: GuiObject, height: number): ImageLabel
	local clip = Instance.new("Frame")
	clip.Name = "Watermark"
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Position = UDim2.fromOffset(7, 7)
	clip.Size = UDim2.new(1, -14, 1, -19)
	clip.ZIndex = button.ZIndex
	local tornado =
		Style.art("Tornado", UiConfig.FormIcons.Tornado, UDim2.fromOffset(height * 1.3, height * 1.3), button.ZIndex)
	tornado.AnchorPoint = Vector2.new(0.5, 0.5)
	tornado.Position = UDim2.fromScale(0.5, 0.5)
	tornado.ImageTransparency = 0.55
	tornado.Parent = clip
	clip.Parent = button
	local arrows = Style.art("Arrows", UiConfig.Icons.Rebirth, UDim2.fromOffset(height, height), button.ZIndex + 2)
	arrows.AnchorPoint = Vector2.new(0.5, 0.5)
	arrows.Position = UDim2.new(1, -height * 0.62, 0.46, 0)
	arrows.Parent = button
	return arrows
end

-- Texto branco com contorno escuro.
function Style.label(name: string, text: string, textSize: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) -- fonte única
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = textSize == nil
	if textSize then
		label.TextSize = textSize
	end
	label.ZIndex = 5
	local stroke = Instance.new("UIStroke")
	stroke.Color = Style.TextStroke
	stroke.Thickness = if (textSize or 40) >= 36 then 3 else 2
	stroke.Parent = label
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 12 -- regra do guia; conta em px de TELA, sem o UIScale: com 14 o texto estourava em janela reduzida
	limit.MaxTextSize = 96
	limit.Parent = label
	return label
end

-- Teto do texto com TextScaled, em px de desenho. O Roblox conta o teto em px de tela: sem multiplicar pela escala
-- da janela, em tela grande a janela crescia e o texto não. Em tela pequena o teto não encolhe (a caixa já limita).
function Style.capText(label: TextLabel, max: number, min: number?)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	limit.MinTextSize = min or limit.MinTextSize
	local function update()
		local k = 1
		local node: Instance? = label
		while node and node:IsA("GuiObject") do
			local scale = node:FindFirstChildOfClass("UIScale")
			k *= if scale then scale.Scale else 1
			node = node.Parent
		end
		limit.MaxTextSize = max * math.max(k, 1)
	end
	update()
	limit.Parent = label
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
end

-- Imagem da arte do HUD (UiConfig.HudArt), esticada no tamanho dado.
function Style.art(name: string, id: string, size: UDim2, zIndex: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Image = id
	image.Size = size
	image.ZIndex = zIndex
	Style.skin(image)
	return image
end

-- Escala do HUD do mockup (UiConfig.Hud) para o tamanho da ScreenGui.
function Style.hudScale(gui: ScreenGui): number
	local hud = UiConfig.Hud
	local size = gui.AbsoluteSize
	local height = size.Y + UiConfig.TopbarInset
	local big = UiLayout.bigScreen(height, UiConfig.LowPoly.BigScreen)
	local wanted = math.clamp(height / hud.Ref * big, hud.MinScale, hud.MaxScale)
	local chosen = 0.8 + 0.4 * Options.get().UiSize / 100 -- UI SIZE do Settings (50 = normal)
	return math.max(math.min(wanted * chosen, (size.X - 24) / hud.W), 0.1)
end

-- hudScale já com o corte geral (UiConfig.Shrink); `floor` = menor escala em que a peça ainda é legível/tocável.
function Style.compact(value: number, floor: number?): number
	return UiLayout.shrink(value, UiConfig.Shrink.General, floor)
end

-- Idem, para as peças fixas da partida (menores que avisos e janelas).
function Style.hud(value: number, floor: number?): number
	return UiLayout.shrink(value, UiConfig.Shrink.Hud, floor)
end

-- Chama `resize` quando a tela ou o UI SIZE mudam.
function Style.onResize(gui: ScreenGui, resize: () -> ())
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	Options.onChanged(resize)
end

-- Texto do HUD do mockup: posição do CENTRO em px do mockup (ou da ponta, com alinhamento).
function Style.hudText(parent: GuiObject, name: string, x: number, y: number, w: number, size: number, stroke: number)
	local label = Style.heavy(name, "", size)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, size)
	label.ZIndex = 9
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Thickness = stroke
		outline.Color = Color3.fromRGB(8, 14, 30)
	end
	label.Parent = parent
	return label
end

-- Texto da UI nova: Montserrat grossa, branca, com contorno preto.
function Style.heavy(name: string, text: string, textSize: number): TextLabel
	local label = Style.label(name, text, textSize)
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Thickness = 3
	end
	return label
end

-- Botão com a arte do usuário. Retorna (botão, texto).
function Style.artButton(
	name: string,
	id: string,
	text: string,
	size: UDim2,
	textSize: number
): (ImageButton, TextLabel)
	local button = Instance.new("ImageButton")
	button.Name = name
	button.BackgroundTransparency = 1
	button.Image = id
	button.Size = size
	button.ZIndex = 6
	local label = Style.heavy("Text", text, textSize)
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 7
	label.Parent = button
	Style.skin(button)
	Motion.button(button)
	return button, label
end

-- Ícone: imagem do IconConfig quando o emoji tem uma (contorno Ink já desenhado no PNG),
-- senão o próprio emoji como texto.
function Style.glyph(name: string, glyph: string): GuiObject
	local id = IconConfig[glyph]
	if not id then
		return Style.label(name, glyph)
	end
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Image = id
	image.ScaleType = Enum.ScaleType.Fit
	image.ZIndex = 5
	return image
end

local buttonImages = {
	[Style.Themes.Green] = "rbxassetid://98626308365499",
	[Style.Themes.Blue] = "rbxassetid://131038031623354",
	[Style.Themes.LightBlue] = "rbxassetid://131038031623354",
	[Style.Themes.Yellow] = "rbxassetid://72475537859118",
	[Style.Themes.Orange] = "rbxassetid://108170756686733",
	[Style.Themes.Red] = "rbxassetid://104446201018102",
}

local function skin(face: Frame, image: string, center: Rect, scale: number): ImageLabel
	local art = Instance.new("ImageLabel")
	art.Name = "Skin"
	art.BackgroundTransparency = 1
	art.Image = image
	art.Size = UDim2.fromScale(1, 1)
	art.ScaleType = Enum.ScaleType.Slice
	art.SliceCenter = center
	art.SliceScale = scale
	art.ZIndex = 3
	art.Parent = face
	return art
end

local function buttonSkin(face: Frame, t: Theme)
	local art = face:FindFirstChild("Skin") :: ImageLabel?
	local id = buttonImages[t]
	if id and not art then
		art = skin(face, id, Rect.new(110, 45, 460, 145), 0.24)
	end
	if art then
		art.Visible = id ~= nil
		if id then
			art.Image = id
		end
	end
	face.BackgroundTransparency = if id then 1 else 0
	local stroke = face:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Enabled = id == nil
	end
	local lift = face:FindFirstChild("Lift") :: Frame
	lift.Visible = id == nil
	local shadow = (face.Parent :: Frame):FindFirstChild("Shadow") :: Frame
	shadow.Visible = id == nil
end

-- Botão com profundidade. Retorna (holder, área de clique, face).
function Style.button(name: string, t: Theme, text: string): (Frame, TextButton, Frame)
	local holder, face = Style.panel(name, t, 14)
	face:SetAttribute("ButtonSkin", true)
	buttonSkin(face, t)
	local label = Style.label("Text", text)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.86, 0.6)
	label.Parent = face

	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 8
	hit.Parent = holder

	hit.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, 4)
	end)
	local function release()
		face.Position = UDim2.fromOffset(0, 0)
	end
	hit.MouseButton1Up:Connect(release)
	hit.MouseLeave:Connect(release)
	return holder, hit, face
end

-- Troca as cores de um painel/botão já criado (ex.: botão desativado fica cinza).
function Style.recolor(face: Frame, t: Theme)
	if face:GetAttribute("ButtonSkin") then
		buttonSkin(face, t)
	end
	local gradient = face:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = ColorSequence.new(t.Top, t.Bottom)
	end
	local stroke = face:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = t.Outline
	end
end

-- Faixa de grama em blocos (duas cores alternadas) na base de um cabeçalho: o "chão" da ilha dos mapas.
-- Fica dentro da face (não ocupa espaço do conteúdo) e afastada dos cantos arredondados.
function Style.grassLip(face: Frame)
	local lip = PaletteConfig.GrassLip
	local strip = Instance.new("Frame")
	strip.Name = "GrassLip"
	strip.BackgroundTransparency = 1
	strip.AnchorPoint = Vector2.new(0.5, 1)
	strip.Position = UDim2.fromScale(0.5, 1)
	strip.Size = UDim2.new(1, -28, 0, lip.Height)
	strip.ZIndex = 3
	local light, dark = rgb(lip.Light), rgb(lip.Dark)
	for i = 0, lip.Blocks - 1 do
		local block = Instance.new("Frame")
		block.BorderSizePixel = 0
		block.BackgroundColor3 = if i % 2 == 0 then light else dark
		block.Position = UDim2.fromScale(i / lip.Blocks, 0)
		block.Size = UDim2.fromScale(1 / lip.Blocks, 1)
		block.ZIndex = 3
		block.Parent = strip
	end
	strip.Parent = face
end

-- Janela: corpo claro + faixa de cabeçalho colorida com título à esquerda e X vermelho à direita.
-- Retorna (holder, corpo para o conteúdo, botão X, título).
function Style.window(
	name: string,
	_headerTheme: Theme,
	title: string,
	width: number,
	height: number,
	headerH: number,
	closeSize: number
): (Frame, Frame, TextButton, TextLabel)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(width, height)
	local body = Instance.new("Frame")
	body.Name = "Face"
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = holder
	local art = skin(body, "rbxassetid://90045679366297", Rect.new(188, 190, 936, 696), headerH / 190)
	art.ZIndex = 0
	local headerFace = Instance.new("Frame")
	headerFace.Name = "Header"
	headerFace.BackgroundTransparency = 1
	headerFace.Size = UDim2.new(1, 0, 0, headerH)
	headerFace.ZIndex = 4
	headerFace.Parent = body
	local titleLabel = Style.label("Title", title)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.AnchorPoint = Vector2.new(0, 0.5)
	titleLabel.Position = UDim2.new(0, headerH, 0.5, 0)
	titleLabel.Size = UDim2.fromScale(0.6, 0.6)
	titleLabel.Parent = headerFace
	local closeHolder, closeHit = Style.button("Close", Style.Themes.Red, "X")
	closeHolder.AnchorPoint = Vector2.new(1, 0.5)
	closeHolder.Position = UDim2.new(1, -2, 0.5, -2)
	closeHolder.Size = UDim2.fromOffset(closeSize, closeSize)
	closeHolder.Parent = headerFace
	return holder, body, closeHit, titleLabel
end

return Style
