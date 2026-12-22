--!strict
-- Única barra de progresso do jogo: trilho escuro com contorno preto, preenchimento em cápsula com brilho e listras,
-- texto no centro. Camadas em Frame (sem UIStroke no trilho) para tudo encolher junto com o UIScale.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared.Config.ProgressBarConfig)
local UiMotion = require(Shared.Logic.UiMotion)
local Style = require(script.Parent.Style)
local HudFx = require(script.Parent.HudFx)

export type Bar = {
	Root: Frame,
	Label: TextLabel, -- NativeText pode escrever direto aqui
	Set: (fraction: number, text: string?, color: Color3?, seconds: number?) -> (), -- nil = não muda; seconds = anima
}

local ProgressBar = {}
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

function ProgressBar.color(name: string): Color3
	return Color3.fromHex((C.Colors :: any)[name])
end

local function capsule(parent: Instance, name: string, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function part(h: number, c: { Share: number, Min: number, Max: number }): number
	return math.clamp(h * c.Share, c.Min, c.Max)
end

-- Listras por transparência: o UICorner da própria camada recorta, nada vaza dos cantos.
local function stripes(count: number): NumberSequence
	local keys = { NumberSequenceKeypoint.new(0, 1) }
	for i = 1, count do
		local from, to = (i - 0.5) / count, i / count
		table.insert(keys, NumberSequenceKeypoint.new(from, 1))
		table.insert(keys, NumberSequenceKeypoint.new(from + 0.002, C.Stripes.Transparency))
		table.insert(keys, NumberSequenceKeypoint.new(to - 0.002, C.Stripes.Transparency))
		table.insert(keys, NumberSequenceKeypoint.new(to, 1))
	end
	return NumberSequence.new(keys)
end

function ProgressBar.new(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number?): Bar
	local layer = z or 2
	local outline, gap = part(h, C.Outline), part(h, C.Gap)
	local inset = outline + gap
	local innerW, innerH = w - inset * 2, h - inset * 2

	local root = capsule(parent, "ProgressBar", BLACK, layer)
	root.Position = UDim2.fromOffset(x, y)
	root.Size = UDim2.fromOffset(w, h)
	local track = capsule(root, "Track", Color3.fromHex(C.Track), layer)
	track.Position = UDim2.fromOffset(outline, outline)
	track.Size = UDim2.fromOffset(w - outline * 2, h - outline * 2)

	local fill = capsule(root, "Fill", WHITE, layer)
	fill.Position = UDim2.fromOffset(inset, inset)
	fill.Size = UDim2.fromOffset(innerH, innerH)
	fill.Visible = false
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Parent = fill
	local pattern: UIGradient? = nil
	if innerH >= C.Stripes.MinH then
		local overlay = capsule(fill, "Stripes", WHITE, layer)
		local g = Instance.new("UIGradient")
		g.Rotation = C.Stripes.Angle
		g.Parent = overlay
		pattern = g
	end
	local shine = capsule(fill, "Shine", WHITE, layer)
	shine.BackgroundTransparency = C.Shine.Transparency
	shine.Position = UDim2.fromOffset(innerH * 0.35, innerH * C.Shine.Y)
	shine.Size = UDim2.new(1, -innerH * 0.7, 0, math.max(innerH * C.Shine.H, 1))

	local label = Style.heavy("Text", "", math.floor(h * C.Text + 0.5))
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromOffset(w - h * 0.7, h)
	label.TextWrapped = false
	label.ZIndex = layer + 1
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MinTextSize = 1
		limit.MaxTextSize = label.TextSize
	end
	label.TextScaled = true
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = if h >= 40 then 3 else 2
	end
	label.Parent = root
	if innerH >= C.Stripes.MinH then
		HudFx.sheen(fill, -1) -- brilho que anda pelo preenchimento
	end

	local shown, count = -1, 0
	local painted: Color3? = nil
	local tween: Tween? = nil
	local function set(fraction: number, text: string?, newColor: Color3?, seconds: number?)
		if text then
			label.Text = text
		end
		if newColor and newColor ~= painted then
			painted = newColor
			tint.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, newColor:Lerp(WHITE, C.Lighten)),
				ColorSequenceKeypoint.new(0.45, newColor),
				ColorSequenceKeypoint.new(1, newColor:Lerp(BLACK, C.Darken)),
			})
		end
		local width = UiMotion.fill(fraction, innerW, innerH)
		if width == shown then
			return
		end
		local animate = seconds ~= nil and shown > 0 and width > 0
		shown = width
		if tween then
			tween:Cancel()
			tween = nil
		end
		fill.Visible = width > 0
		if width <= 0 then
			return
		end
		local wanted = math.clamp(math.floor(width / (innerH * C.Stripes.Every) + 0.5), 1, C.Stripes.Max)
		if pattern and wanted ~= count then
			count = wanted
			pattern.Transparency = stripes(wanted)
		end
		local size = UDim2.fromOffset(width, innerH)
		if animate then
			local grow = TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Size = size })
			tween = grow
			grow:Play()
		else
			fill.Size = size
		end
	end
	set(0, nil, color)
	return { Root = root, Label = label, Set = set }
end

return ProgressBar
