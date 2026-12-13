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
local Style = require(script.Parent.Style)
local Options = require(script.Parent.Parent.Options)
local UiConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.UiConfig)

local Menu = {}

export type Window = {
	Root: GuiObject,
	Panes: { ScrollingFrame },
	Open: () -> (),
	Close: () -> (),
	IsOpen: () -> boolean,
	OnOpen: (() -> ())?,
}

local gui: ScreenGui? = nil
local exclusive: { GuiObject } = {}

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
	label.TextColor3 = color or Color3.new(1, 1, 1)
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
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MinTextSize = 1
		limit.MaxTextSize = label.TextSize
	end
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromOffset(width - UiConfig.LabelInset * 2, label.TextSize + UiConfig.LabelInset)
	label.TextScaled = true
	label.TextWrapped = false
end

function Menu.paragraph(parent: Instance, x: number, y: number, w: number, h: number, text: string, size: number)
	local label = Menu.label(parent, x, y, text, size, "l", Color3.fromRGB(235, 247, 255))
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
function Menu.button(
	parent: Instance,
	theme: string,
	x: number,
	y: number,
	w: number,
	h: number,
	radius: number?,
	onClick: (() -> ())?
): TextButton
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	button.Size = UDim2.fromOffset(w, h)
	button.ZIndex = 2
	paint(button, theme, radius or 12, false)
	Motion.button(button)
	if onClick then
		button.Activated:Connect(onClick)
	end
	button.Parent = parent
	return button
end

function Menu.clear(pane: ScrollingFrame)
	for _, child in pane:GetChildren() do
		child:Destroy()
	end
end

export type Tab = { Name: string, Icon: string, Height: number }

-- theme: cor do botão da janela no menu (cabeçalho e aba ativa)
function Menu.window(title: string, icon: string, tabs: { Tab }, w: number, h: number, theme: string?): Window
	local accent = theme or "orange"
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
	local panel = Motion.panel(root)

	local back = Menu.block(root, "navy", 14, 14, w - 28, h - 28, 26, true)
	back.ZIndex = 1
	local header = Menu.block(root, accent, 32, 30, w - 126, 56, 16, true)
	Menu.icon(header, icon, 36, 27, 54)
	Menu.label(header, 76, 27, title, 28, "l")

	local panes: { ScrollingFrame } = {}
	local buttons: { TextButton } = {}
	local function choose(index: number)
		for i, pane in panes do
			pane.Visible = i == index
			Menu.repaint(buttons[i], if i == index then accent else "navy", 13)
		end
	end
	for i, tab in tabs do
		local button = Menu.button(root, "navy", 32, 100 + (i - 1) * 62, 140, 52, 13, function()
			choose(i)
		end)
		Motion.accent(Menu.icon(button, tab.Icon, 24, 25, 34))
		-- nome comprido (FOREVER XP) encolhe para caber entre o ícone e a borda do botão (140 px)
		local caption = Menu.label(button, 44, 26, tab.Name, 12, "l")
		caption.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(caption, button.Size.X.Offset - caption.Position.X.Offset)
		table.insert(buttons, button)
		local pane = Instance.new("ScrollingFrame")
		pane.Name = tab.Name
		pane.BackgroundTransparency = 1
		pane.BorderSizePixel = 0
		pane.Position = UDim2.fromOffset(184, 96)
		pane.Size = UDim2.fromOffset(w - 208, h - 124)
		pane.CanvasSize = UDim2.fromOffset(0, tab.Height)
		pane.ScrollingDirection = Enum.ScrollingDirection.Y
		pane.ScrollBarThickness = 8
		pane.ScrollBarImageColor3 = Color3.fromRGB(143, 196, 255)
		pane.ZIndex = 2
		pane.Parent = root
		table.insert(panes, pane)
	end
	choose(1)

	local function fit()
		local area = screen().AbsoluteSize
		local ui = 0.8 + 0.4 * Options.get().UiSize / 100
		-- nunca maior que a tela
		-- a janela ocupa quase toda a tela (botões grandes); UI SIZE ajusta
		local room = math.min((area.X - 16) / w, (area.Y - 16) / h)
		panel.Fit(math.max(math.min(room, room * 0.97 * ui, 3), 0.3))
	end
	screen():GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Options.onChanged(fit)
	fit()

	local window = {} :: Window
	window.Root = root
	window.Panes = panes
	function window.Open()
		if window.OnOpen then
			window.OnOpen()
		end
		fit()
		panel.Show()
	end
	window.Close = panel.Hide
	window.IsOpen = panel.IsOpen
	local close = Menu.button(root, "red", w - 84, 30, 52, 56, 14, window.Close)
	close.Name = "Close"
	Motion.accent(Menu.label(close, 26, 27, "X", 25))
	Menu.exclusive(root)
	return window
end

local hidden: { [ScreenGui]: boolean } = {}
local blur: BlurEffect? = nil
local focused = false

-- Foco: com alguma janela aberta o jogo fica desfocado e só ela aparece (as outras ScreenGuis desligam).
-- A janela passa a morar na "Menus" (por cima, e não some junto com a tela de origem).
function Menu.focus()
	local open: GuiObject? = nil
	for _, w in exclusive do
		if w.Visible then
			open = w
			break
		end
	end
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

type Badge = { Dot: Frame, Text: TextLabel, Count: number }
local badges: { [GuiObject]: Badge } = setmetatable({}, { __mode = "k" }) :: any

-- So o selo reage ao ganho. O botao permanece no lugar mesmo durante um resize.
function Menu.badge(target: GuiObject, count: number?)
	local entry = badges[target]
	if not entry then
		local dot = Menu.block(target, "red", target.Size.X.Offset - 30, -6, 36, 36, 18)
		dot.Name = "Badge"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position += UDim2.fromOffset(dot.Size.X.Offset / 2, dot.Size.Y.Offset / 2)
		dot.ZIndex = 6
		-- tela com ZIndexBehavior Global (WindObjects): a pintura fica em 1 e sumiria atrás do botão
		for _, part in dot:GetDescendants() do
			if part:IsA("GuiObject") then
				part.ZIndex = 6
			end
		end
		local text = Menu.label(dot, 18, 18, "!", 18)
		text.ZIndex = 7
		local made: Badge = { Dot = dot, Text = text, Count = 0 }
		badges[target] = made
		entry = made
	end
	assert(entry, "badge")
	local n = count or 0
	if n > entry.Count then
		Motion.pop(entry.Dot)
	end
	entry.Count = n
	entry.Dot.Visible = n > 0
	entry.Text.Text = if n > 1 then tostring(math.min(n, 9)) else "!"
end

return Menu
