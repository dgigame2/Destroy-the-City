--!strict
-- Peças das janelas Shop / Index / Settings (mockup aprovado em 01/12): janela marinho, cabeçalho laranja,
-- X vermelho, abas na esquerda e conteúdo rolável. Medidas em px do mockup; a janela inteira escala junto.
-- ZIndex: tela em modo Sibling; a pintura do bloco fica em 1 e tudo que vai em cima dele em 2.

local Players = game:GetService("Players")

local Style = require(script.Parent.Style)
local Options = require(script.Parent.Parent.Options)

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

-- Texto que quebra linha dentro de uma caixa (descrições).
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
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.MouseEnter:Connect(function()
		scale.Scale = 1.04
	end)
	button.MouseButton1Down:Connect(function()
		scale.Scale = 0.93
	end)
	local function release()
		scale.Scale = 1
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)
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

function Menu.window(title: string, icon: string, tabs: { Tab }, w: number, h: number): Window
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
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local back = Menu.block(root, "navy", 14, 14, w - 28, h - 28, 26, true)
	back.ZIndex = 1
	local header = Menu.block(root, "orange", 32, 30, w - 126, 56, 16, true)
	Menu.icon(header, icon, 36, 27, 54)
	Menu.label(header, 76, 27, title, 28, "l")

	local panes: { ScrollingFrame } = {}
	local buttons: { TextButton } = {}
	local function choose(index: number)
		for i, pane in panes do
			pane.Visible = i == index
			Menu.repaint(buttons[i], if i == index then "cyan" else "navy", 13)
		end
	end
	for i, tab in tabs do
		local button = Menu.button(root, "navy", 32, 100 + (i - 1) * 62, 140, 52, 13, function()
			choose(i)
		end)
		Menu.icon(button, tab.Icon, 24, 25, 34)
		-- nome comprido (FOREVER XP) encolhe para caber entre o ícone e a borda do botão (140 px)
		Menu.label(button, 44, 26, tab.Name, if #tab.Name > 8 then 9 else 12, "l")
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
		scale.Scale = math.max(math.min(room, room * 0.97 * ui, 3), 0.3)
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
		root.Visible = true
	end
	function window.Close()
		root.Visible = false
	end
	function window.IsOpen(): boolean
		return root.Visible
	end
	local close = Menu.button(root, "red", w - 84, 30, 52, 56, 14, window.Close)
	close.Name = "Close"
	Menu.label(close, 26, 27, "X", 25)
	Menu.exclusive(root)
	return window
end

return Menu
