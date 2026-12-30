--!strict
-- Peças das janelas Shop / Index / Settings (mockup aprovado em 01/12): janela marinho, cabeçalho laranja,
-- X vermelho, abas na esquerda e conteúdo rolável. Medidas em px do mockup; a janela inteira escala junto.
-- ZIndex: tela em modo Sibling; a pintura do bloco fica em 1 e tudo que vai em cima dele em 2.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Motion = require(script.Parent.Motion)
local ShopFx = require(script.Parent.ShopFx)
local Style = require(script.Parent.Style)
local WindowFx = require(script.Parent.WindowFx)
local Options = require(script.Parent.Parent.Options)
local Track = require(script.Parent.Parent.Track)
local UiConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.UiConfig)
local UiLayout = require(ReplicatedStorage.Shared.Logic.UiLayout)
local UiPalette = require(ReplicatedStorage:WaitForChild("Shared").Config.UiPalette)
local ShopPalette = require(ReplicatedStorage:WaitForChild("Shared").Config.ShopPalette)

local Menu = {}
local defaultText = Color3.fromHex(UiPalette.Text)

Menu.TabStep = 60 -- passo vertical das abas (botão de 52 + 8 de vão)

export type Window = {
	Root: GuiObject,
	Panes: { ScrollingFrame },
	Open: () -> (),
	Close: () -> (),
	IsOpen: () -> boolean,
	OnOpen: (() -> ())?,
	OnTab: ((number) -> ())?, -- janela "shared": as abas só rolam o painel único até a seção
	SelectTab: (number) -> (),
	SetTabsVisible: (boolean) -> (),
	ShowTab: (number, boolean) -> (), -- só no SHOP: some com uma aba e as outras ocupam o espaço
	Mark: (number) -> (), -- só pinta a aba ativa (sem trocar de painel)
	Header: GuiObject, -- cabeçalho (ícone + título)
	Tabs: { TextButton },
}

local gui: ScreenGui? = nil
local exclusive: { GuiObject } = {}

-- Monte cada aba uma vez, só quando ela e sua janela forem visíveis.
function Menu.firstView(window: Window, index: number, build: (ScrollingFrame) -> ())
	local pane = window.Panes[index]
	local rootWatch: RBXScriptConnection
	local paneWatch: RBXScriptConnection
	local function check()
		if window.Root.Visible and pane.Visible and rootWatch.Connected then
			rootWatch:Disconnect()
			paneWatch:Disconnect()
			build(pane)
		end
	end
	rootWatch = window.Root:GetPropertyChangedSignal("Visible"):Connect(check)
	paneWatch = pane:GetPropertyChangedSignal("Visible"):Connect(check)
	check()
end

-- Uma janela por vez: quando esta aparece, as outras registradas somem.
function Menu.exclusive(window: GuiObject)
	table.insert(exclusive, window)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Visible then
			for _, other in exclusive do
				if other ~= window then
					other.Visible = false
				end
			end
		end
		Menu.focus()
	end)
end

-- Janela aberta agora (nil = nenhuma).
function Menu.current(): GuiObject?
	for _, window in exclusive do
		if window.Visible then
			return window
		end
	end
	return nil
end

local function screen(): ScreenGui
	local current = gui
	if current then
		return current
	end
	local made = Instance.new("ScreenGui")
	made.Name = "Menus"
	made.ResetOnSpawn = false
	made.DisplayOrder = 20
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Style.flat(made)
	made.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = made
	return made
end
Menu.screen = screen

function Menu.frame(parent: Instance, x: number, y: number, w: number, h: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.ZIndex = 2
	frame.Parent = parent
	return frame
end

local function paint(target: GuiObject, theme: string, radius: number, glint: boolean?)
	local z = target.ZIndex
	target.ZIndex = 1
	Style.paint(target, theme, radius, glint)
	target.ZIndex = z
end

function Menu.block(
	parent: Instance,
	theme: string,
	x: number,
	y: number,
	w: number,
	h: number,
	radius: number?,
	glint: boolean?
): Frame
	local frame = Menu.frame(parent, x, y, w, h)
	paint(frame, theme, radius or 14, glint == true)
	return frame
end

-- Centro vertical da face elevada de um bloco de altura h (sem a faixa de profundidade). Use no y de ícone e texto.
function Menu.mid(h: number): number
	return (h - Style.Depth) / 2
end

-- Troca a cor de um bloco/botão já pintado.
function Menu.repaint(target: GuiObject, theme: string, radius: number?)
	local old = target:FindFirstChild("Skin")
	if old then
		old:Destroy()
	end
	paint(target, theme, radius or 14, false)
end

-- Texto: x é a ponta esquerda ("l") ou o centro; y é o centro.
function Menu.label(
	parent: Instance,
	x: number,
	y: number,
	text: string,
	size: number,
	align: ("l" | "c")?,
	color: Color3?
): TextLabel
	local textSize = math.floor(size * 1.3 + 0.5)
	local label = Style.heavy("Text", text, textSize)
	label.AnchorPoint = Vector2.new(if align == "l" then 0 else 0.5, 0.5)
	label.Position = UDim2.fromOffset(x, y)
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, textSize)
	label.TextColor3 = color or defaultText
	label.ZIndex = 3
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = if size >= 20 then 3 else 2
	end
	label.Parent = parent
	return label
end

-- Limita o texto ao espaco do botao, inclusive nas telas curtas.
function Menu.fitText(label: TextLabel, width: number)
	Style.capText(label, label.TextSize, 1)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromOffset(width - UiConfig.LabelInset * 2, label.TextSize + UiConfig.LabelInset)
	label.TextWrapped = false
	label.TextScaled = true -- por último: TextWrapped = false desliga a escala no Roblox
end

-- Como fitText, mas o texto acompanha a escala da janela. O limite de fitText é em px de TELA: numa janela
-- ampliada (PC) o texto fica miúdo e numa reduzida (celular) enche a caixa. `height` = altura da linha no desenho.
function Menu.scaleText(label: TextLabel, width: number, height: number)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MinTextSize = 1
		limit.MaxTextSize = 100
	end
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromOffset(width, height)
	label.TextWrapped = false
	label.TextScaled = true -- por último, como em fitText
end

function Menu.paragraph(parent: Instance, x: number, y: number, w: number, h: number, text: string, size: number)
	local label = Menu.label(parent, x, y, text, size, "l", Color3.fromHex(UiPalette.Muted))
	label.AutomaticSize = Enum.AutomaticSize.None
	label.AnchorPoint = Vector2.zero
	label.Size = UDim2.fromOffset(w, h)
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	return label
end

function Menu.icon(parent: Instance, id: string, x: number, y: number, size: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Icon"
	image.BackgroundTransparency = 1
	image.Image = id
	image.ScaleType = Enum.ScaleType.Fit
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromOffset(x, y)
	image.Size = UDim2.fromOffset(size, size)
	image.ZIndex = 2
	image.Parent = parent
	return image
end

-- Botão pintado; cresce no mouse e encolhe no clique. Conteúdo vai dentro com as medidas do próprio botão.
-- faced: a pintura vai num Frame "Face" (ponha o conteúdo nele); só ele se mexe e a área de toque fica parada.
function Menu.button(
	parent: Instance,
	theme: string,
	x: number,
	y: number,
	w: number,
	h: number,
	radius: number?,
	onClick: (() -> ())?,
	faced: boolean?
): TextButton
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	button.Size = UDim2.fromOffset(w, h)
	button.ZIndex = 2
	local front: Frame? = nil
	if faced then
		local made = Menu.frame(button, 0, 0, 0, 0)
		made.Name = "Face"
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Position = UDim2.fromScale(0.5, 0.5)
		made.Size = UDim2.fromScale(1, 1)
		front = made
	end
	paint(front or button, theme, radius or 12, false)
	Motion.button(button, front)
	ShopFx.button(button)
	if onClick then
		button.Activated:Connect(onClick)
	end
	button.Parent = parent
	return button
end

-- Fundo liso, sem contorno nem faixa 3D (INDEX).
function Menu.soft(parent: Instance, x: number, y: number, w: number, h: number, radius: number): Frame
	local frame = Menu.frame(parent, x, y, w, h)
	frame.BackgroundColor3 = Color3.fromHex(ShopPalette.TabRail)
	frame.BackgroundTransparency = 0.35
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame
	return frame
end

-- Botão sem caixa: quem usa liga o fundo claro (BackgroundTransparency) no escolhido.
function Menu.clean(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	radius: number,
	onClick: () -> ()
): TextButton
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Color3.new(1, 1, 1)
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	button.Size = UDim2.fromOffset(w, h)
	button.ZIndex = 2
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = button
	Motion.button(button)
	ShopFx.button(button)
	button.Activated:Connect(onClick)
	button.Parent = parent
	return button
end

-- Lista com rolagem própria: do topo até `bottom` px antes do fim do pai, para nada ficar por baixo do
-- texto e do botão de baixo. Quem usa põe os itens dentro e ajusta CanvasSize pela quantidade (altura da grade).
function Menu.scrollList(parent: Instance, x: number, w: number, bottom: number): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(x, 0)
	list.Size = UDim2.new(0, w, 1, -bottom)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = Color3.fromRGB(205, 215, 235)
	list.VerticalScrollBarInset = Enum.ScrollBarInset.None
	list.CanvasSize = UDim2.new()
	list.ClipsDescendants = true
	list.ZIndex = 2
	list.Parent = parent
	return list
end

function Menu.clear(pane: ScrollingFrame)
	for _, child in pane:GetChildren() do
		if not child:IsA("UIScale") then -- escala do painel (ShopFx) fica
			child:Destroy()
		end
	end
end

-- Fundo de cada janela (Config/WindowPalette); sem entrada = cinza neutro da SHOP.
local WINDOW_TONES: { [string]: string } = {
	INDEX = "windowIndex",
	SETTINGS = "windowSettings",
	REWARDS = "windowRewards",
	QUESTS = "windowSettings",
	["TOP 10"] = "windowSettings",
	["JOIN THE GROUP & LEAVE A LIKE!"] = "windowRewards",
	["INVITE FRIENDS"] = "windowRewards",
}

export type Tab = { Name: string, Icon: string, Height: number, Width: number?, Theme: string? } -- Width: só a SHOP; Theme: botão próprio à direita, fora do trilho (GIFTS, verde)

-- theme: cor do botão da janela no menu (cabeçalho e aba ativa)
-- theme "shopHeader" (SHOP, FREE SKIN e INDEX): moldura rente, título sem caixa e as abas num trilho só, com nome e sem ícone.
-- shared = um painel só (o da 1ª aba): clicar numa aba chama window.OnTab(i) em vez de trocar de painel.
Menu.ShopTop = 54 -- começo do painel na vitrine (SHOP e FREE SKIN)
local SLIM = { X = 131, Close = 52 } -- começo do trilho das abas; borda direita até o começo do X

function Menu.window(
	title: string,
	icon: string,
	tabs: { Tab },
	w: number,
	h: number,
	theme: string?,
	shared: boolean?
): Window
	local accent = theme or "orange"
	local shop = accent == "shopHeader"
	local tone = WINDOW_TONES[title]
	local body = tone or "shopShell"
	local inactive = if tone then tone .. "Tile" else "shopPanel"
	local active = accent
	-- fundo é um botão: o clique na janela não vaza para o jogo (não solta rajada)
	local root = Instance.new("TextButton")
	root.Name = title
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(w, h)
	root.Visible = false
	root.Parent = screen()
	local look, attach = nil :: any, nil :: any
	if shop then
		look, attach = ShopFx.stage()
	else
		look, attach = WindowFx.stage()
	end
	local panel = Motion.panel(root, look)
	local headerFrame: Frame, headerIcon: ImageLabel

	local back = Menu.block(root, body, 14, 14, w - 28, h - 28, 26, true)
	back.ZIndex = 1
	back.Size = UDim2.new(1, -28, 1, -28) -- acompanha a altura quando a janela encurta em tela baixa
	local slim: { { Pill: Frame?, Caption: TextLabel } } = {} -- abas da vitrine
	local tabRail: Frame? = nil
	if shop then -- vitrine: moldura rente e uma linha só no topo (título, abas e X); a altura fica para a oferta
		back.Position = UDim2.fromOffset(0, 0)
		back.Size = UDim2.fromScale(1, 1)
		local header = Menu.frame(root, 20, 10, 105, 38)
		headerFrame, headerIcon = header, Menu.icon(header, icon, 17, 18, 34)
		Menu.label(header, 38, 18, title, if #title > 5 then 20 else 18, "l", Color3.fromHex(UiPalette.Text))
		if #tabs > 1 then
			local band = Menu.frame(root, SLIM.X, 10, 0, 38)
			band.Name = "TabRail"
			band.BackgroundTransparency = 0
			band.BackgroundColor3 = Color3.fromHex(ShopPalette.TabRail)
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0, 12)
			round.Parent = band
			local edge = Instance.new("UIStroke")
			edge.Color = Color3.fromHex(ShopPalette.TabRailEdge)
			edge.Thickness = 1.5
			edge.Parent = band
			tabRail = band
		end
	else
		local header = Menu.block(root, accent, 32, 30, w - 126, 56, 16, true)
		header.Size = UDim2.new(1, -126, 0, 56)
		headerFrame, headerIcon = header, Menu.icon(header, icon, 36, Menu.mid(56), 54)
		Menu.label(header, 76, Menu.mid(56), title, 28, "l", Color3.fromHex(UiPalette.Text))
	end

	local panes: { ScrollingFrame } = {}
	local buttons: { TextButton } = {}
	local tabArt: { { Icon: ImageLabel?, Caption: TextLabel } } = {}
	local window = {} :: Window
	local marked = 0
	local function mark(index: number)
		if marked == index then
			return
		end
		marked = index
		for i, tab in slim do
			if tab.Pill then
				tab.Pill.Visible = i == index
				tab.Caption.TextColor3 = Color3.fromHex(if i == index then UiPalette.Text else UiPalette.Muted)
			end
		end
		if shop then
			return
		end
		for i, button in buttons do
			Menu.repaint(button, tabs[i].Theme or (if i == index then active else inactive), 13)
		end
	end
	local function choose(index: number)
		mark(index)
		if shared then
			if window.OnTab then
				window.OnTab(index)
			end
			return
		end
		for i, pane in panes do
			pane.Visible = i == index
		end
		if root.Visible then
			task.defer(WindowFx.enter, root)
		end
	end
	window.Mark = mark
	window.SelectTab = choose
	local tabsVisible = true
	window.SetTabsVisible = function(visible: boolean)
		tabsVisible = visible
		for _, button in buttons do
			button.Visible = tabsVisible
		end
		if tabRail then
			tabRail.Visible = visible
		end
	end
	local function addPane(tab: Tab)
		local pane = Instance.new("ScrollingFrame")
		pane.Name = tab.Name
		pane.BackgroundTransparency = 1
		pane.BorderSizePixel = 0
		pane.Position = UDim2.fromOffset(184, 96)
		pane.Size = UDim2.new(0, w - 208, 1, -124)
		pane.CanvasSize = UDim2.fromOffset(0, tab.Height)
		pane.ScrollingDirection = Enum.ScrollingDirection.Y
		pane.ScrollBarThickness = 8
		pane.ScrollBarImageColor3 = Color3.fromHex(if shop then ShopPalette.Action else UiPalette.Action)
		pane.ZIndex = 2
		pane.Parent = root
		table.insert(panes, pane)
	end
	local function slimTab(i: number, tab: Tab)
		local tabW = tab.Width or 60
		if tab.Theme then -- não é uma seção: botão pintado, com ícone
			local button = Menu.button(root, tab.Theme, 0, 10, tabW, 38, 10, function()
				choose(i)
			end)
			Menu.icon(button, tab.Icon, 19, Menu.mid(38), 22)
			local caption = Menu.label(button, 33, Menu.mid(38), tab.Name, 10, "l")
			caption.TextXAlignment = Enum.TextXAlignment.Left
			Menu.fitText(caption, tabW - 27)
			table.insert(buttons, button)
			table.insert(slim, { Caption = caption })
			return
		end
		local button = Instance.new("TextButton")
		button.Name = tab.Name
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Size = UDim2.fromOffset(tabW, 46) -- a pílula tem 30: o resto é alvo de toque
		button.ZIndex = 3
		button.Parent = root
		local pill = Menu.frame(button, 0, 8, tabW, 30)
		pill.Name = "Pill"
		pill.ZIndex = 1
		pill.BackgroundTransparency = 0
		pill.BackgroundColor3 = Color3.new(1, 1, 1)
		pill.Visible = false
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 9)
		round.Parent = pill
		local shade = Instance.new("UIGradient")
		shade.Rotation = 90
		shade.Color = ColorSequence.new(Color3.fromHex(ShopPalette.Header[1]), Color3.fromHex(ShopPalette.Header[2]))
		shade.Parent = pill
		local caption = Menu.label(button, tabW / 2, 23, tab.Name, 9.2, nil, Color3.fromHex(UiPalette.Muted))
		Menu.fitText(caption, tabW + 4)
		Motion.button(button)
		ShopFx.button(button)
		button.Activated:Connect(function()
			choose(i)
		end)
		table.insert(buttons, button)
		table.insert(slim, { Pill = pill, Caption = caption })
	end
	for i, tab in tabs do
		if shop then
			slimTab(i, tab)
			if i == 1 or not shared then
				addPane(tab)
			end
			continue
		end
		local button = Menu.button(
			root,
			tab.Theme or inactive,
			32,
			100 + (i - 1) * Menu.TabStep,
			140,
			52,
			13,
			function()
				choose(i)
			end
		)
		local flat = tab.Icon == "" -- sem arte: só o nome
		local tabIcon: ImageLabel? = nil
		if not flat then
			tabIcon = Menu.icon(button, tab.Icon, 24, Menu.mid(52), 34)
			Motion.accent(tabIcon :: ImageLabel)
		end
		-- nome comprido (FOREVER XP) encolhe para caber entre o ícone e a borda do botão (140 px)
		local caption = Menu.label(button, if flat then 14 else 44, Menu.mid(52), tab.Name, 12, "l")
		caption.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(caption, button.Size.X.Offset - caption.Position.X.Offset)
		table.insert(buttons, button)
		table.insert(tabArt, { Icon = tabIcon, Caption = caption })
		if not (shared and i > 1) then
			addPane(tab)
		end
	end
	choose(1)

	-- Tela estreita (celular): sem a coluna de 184 px as abas viram uma faixa no topo, o desenho perde 152 px de
	-- largura (o painel mantém a largura) e a escala sobe. Escolhe o layout que dá a maior escala.
	local STRIP = 60
	local SHOP_SCALE_CAP = 2.1
	local close: TextButton? = nil
	local compactNow = false
	local function layout(compact: boolean)
		compactNow = compact
		local strip = if compact and #tabs > 1 then STRIP else 0
		local gap = 8
		local tabW = if compact then (w - 208 - gap * (#tabs - 1)) / #tabs else 140
		for i, button in buttons do
			button.Size = UDim2.fromOffset(tabW, 52)
			local art = tabArt[i]
			if compact then
				button.Visible = tabsVisible and #tabs > 1
				button.Position = UDim2.fromOffset(32 + tabW / 2 + (i - 1) * (tabW + gap), 98 + 26)
				if art.Icon then
					art.Icon.Position = UDim2.fromOffset(tabW / 2, 17)
					art.Icon.Size = UDim2.fromOffset(22, 22)
				end
				art.Caption.AnchorPoint = Vector2.new(0.5, 0.5)
				art.Caption.Position = UDim2.fromOffset(tabW / 2, if art.Icon then 35 else 22) -- a face acaba em 52 - 12 = 40: o texto fica dentro
				art.Caption.TextXAlignment = Enum.TextXAlignment.Center
				Menu.scaleText(art.Caption, tabW - 16, 15)
			else
				button.Visible = tabsVisible
				button.Position = UDim2.fromOffset(32 + 70, 100 + (i - 1) * Menu.TabStep + 26)
				if art.Icon then
					art.Icon.Position = UDim2.fromOffset(24, Menu.mid(52))
					art.Icon.Size = UDim2.fromOffset(34, 34)
				end
				art.Caption.AnchorPoint = Vector2.new(0, 0.5)
				art.Caption.Position = UDim2.fromOffset(if art.Icon then 44 else 14, Menu.mid(52))
				art.Caption.TextXAlignment = Enum.TextXAlignment.Left
				Menu.fitText(art.Caption, 140 - art.Caption.Position.X.Offset)
			end
		end
		for _, pane in panes do
			pane.Position = UDim2.fromOffset(if compact then 32 else 184, 96 + strip)
			pane.Size = UDim2.new(0, w - 208, 1, -(124 + strip))
		end
	end
	local function layoutShop()
		local x = SLIM.X + 4
		for i, button in buttons do
			if not button.Visible then
				continue
			end
			local tabW = button.Size.X.Offset
			if tabs[i].Theme then
				button.Position = UDim2.fromOffset(w - SLIM.Close - 8 - tabW / 2, 10 + 19)
			else
				button.Position = UDim2.fromOffset(x + tabW / 2, 10 + 19)
				x += tabW + 2
			end
		end
		if tabRail then
			tabRail.Size = UDim2.fromOffset(x + 2 - SLIM.X, 38)
		end
	end
	if shop then
		layoutShop()
		-- só aqui: depois o ShopFx centraliza o painel, e repor a posição (ex.: ao sumir uma aba) o jogaria para fora
		for _, pane in panes do
			pane.Position = UDim2.fromOffset(14, Menu.ShopTop)
			pane.Size = UDim2.fromOffset(w - 32, h - Menu.ShopTop - 11)
		end
	end
	window.ShowTab = function(index: number, visible: boolean)
		local button = buttons[index]
		if shop and button and button.Visible ~= visible then
			button.Visible = visible
			layoutShop()
		end
	end
	local function minHeightOf(compact: boolean): number
		if #tabs <= 1 then
			return h -- painel único tem desenho fixo (REWARDS, STARTER): só a escala muda, nunca a altura
		end
		if compact then
			-- vários painéis rolam: dá para deixar só ~170 de painel; janela de painel único tem desenho fixo
			local floor = if #tabs > 1 then 156 + 170 + 24 else h * 0.8
			return math.min(floor, h + STRIP)
		end
		return math.min(math.max(100 + (#tabs - 1) * Menu.TabStep + 52 + 24, h * 0.8), h)
	end
	local function fit()
		local area = screen().AbsoluteSize
		local ui = 0.8 + 0.4 * Options.get().UiSize / 100
		local target = (UiConfig.WindowSpan :: any)[title]
		local function fill(scale: number, width: number, height: number)
			if target then
				-- tela baixa (celular): o texto já está no mínimo, só cresce
				local floor = if area.Y < UiConfig.CompactHeight then math.huge else UiConfig.WindowFloor
				scale = UiLayout.span(scale, width, height, area.X, area.Y, target * ui, floor)
			end
			panel.Fit(scale)
		end
		if shop then -- desenho fixo: usa a tela toda no celular; no PC para em SHOP_SCALE_CAP
			local full = math.max(math.min((area.X - 12) / w, (area.Y - 4) / h, SHOP_SCALE_CAP * ui), 0.3)
			fill(Style.compact(full, UiConfig.WindowFloor), w, h)
			return
		end
		local k = math.min(1, 0.97 * ui)
		-- a janela ocupa quase toda a largura; em tela baixa o desenho encurta (o painel rola) em vez de encolher tudo
		local function plan(compact: boolean): (number, number, number)
			local width = if compact then w - 152 else w
			local maxH = if compact and #tabs > 1 then h + STRIP else h
			local byWidth = math.min((area.X - 16) / width, 3) * k
			local height = math.clamp((area.Y - 16) / math.max(byWidth, 0.3), minHeightOf(compact), maxH)
			return width, height, math.max(math.min(byWidth, (area.Y - 16) / height, 3), 0.3)
		end
		local nw, nh, ns = plan(false)
		local cw, ch, cs = plan(true)
		-- janela de um painel só (REWARDS, STARTER) desenha o próprio painel: nunca troca de layout
		local compact = #tabs > 1 and cs > ns * 1.05
		if compact ~= compactNow then
			layout(compact)
		end
		local width, height, scale = nw, nh, ns
		if compact then
			width, height, scale = cw, ch, cs
		end
		root.Size = UDim2.fromOffset(width, height)
		if close then
			close.Position = UDim2.new(1, -32 - 26, 0, 30 + 28)
		end
		fill(Style.compact(scale, UiConfig.WindowFloor), width, height)
	end
	screen():GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Options.onChanged(fit)
	fit()

	window.Root = root
	window.Panes = panes
	window.Header = headerFrame
	window.Tabs = buttons
	function window.Open()
		Track.send("Menu", title)
		if window.OnOpen then
			window.OnOpen()
		end
		fit()
		panel.Show()
	end
	window.Close = panel.Hide
	window.IsOpen = panel.IsOpen
	local closeButton = if shop
		then Menu.button(root, "red", w - SLIM.Close, 10, 36, 38, 10, window.Close)
		else Menu.button(root, "red", w - 84, 30, 52, 56, 14, window.Close)
	closeButton.Name = "Close"
	Motion.accent(
		if shop
			then Menu.label(closeButton, 18, Menu.mid(38), "X", 15)
			else Menu.label(closeButton, 26, Menu.mid(56), "X", 25)
	)
	close = closeButton
	local parts = {
		Root = root,
		Header = headerFrame,
		Icon = headerIcon,
		Tabs = buttons,
		Close = closeButton,
		Pane = panes[1],
		Plain = shop,
	}
	if shop then
		attach(parts)
	else
		attach(parts, 14)
	end
	fit() -- com o X criado: posição certa nos dois layouts
	Menu.exclusive(root)
	return window
end

local hidden: { [ScreenGui]: boolean } = {}
local blur: BlurEffect? = nil
local focused = false

-- Foco: com alguma janela aberta o jogo fica desfocado e só ela aparece (as outras ScreenGuis desligam).
-- A janela passa a morar na "Menus" (por cima, e não some junto com a tela de origem).
function Menu.focus()
	local open = Menu.current()
	local menus = screen()
	local effect = blur
	if effect == nil then
		local made = Instance.new("BlurEffect")
		made.Name = "MenuFocusBlur"
		made.Size = 0
		made.Enabled = false
		made.Parent = Lighting
		blur = made
		effect = made
	end
	assert(effect, "MenuFocusBlur")
	local goal = if open then UiConfig.MenuFocus.Blur else 0
	if focused ~= (open ~= nil) then
		focused = open ~= nil
		effect.Enabled = true
		local duration = if open then UiConfig.Motion.Open else UiConfig.Motion.Close
		local focus = effect
		local transition = TweenService:Create(
			focus,
			TweenInfo.new(if GuiService.ReducedMotionEnabled then 0 else duration),
			{ Size = goal }
		)
		if not open then
			transition.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and focus.Size == 0 then
					focus.Enabled = false
				end
			end)
		end
		transition:Play()
	end
	if open then
		if open.Parent ~= menus then
			open.Parent = menus
		end
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		for _, g in if playerGui then playerGui:GetChildren() else {} do
			if g:IsA("ScreenGui") and g ~= menus and g.Enabled and not table.find(UiConfig.MenuFocus.Keep, g.Name) then
				g.Enabled = false
				hidden[g] = true
			end
		end
	else
		for g in hidden do
			if g.Parent then
				g.Enabled = true
			end
		end
		table.clear(hidden)
	end
end

return Menu
