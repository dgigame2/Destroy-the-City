--!strict
-- Só acabamento: estes perfis não participam das chances ou da recompensa.
local CrateFx = {}
type Theme = {
	Tint: Color3,
	Rays: number,
	Width: number,
	Tempo: number,
	Float: number,
	Tilt: number,
	Shape: string,
}

local function theme(
	hex: string,
	rays: number,
	width: number,
	tempo: number,
	float: number,
	tilt: number,
	shape: string
): Theme
	return {
		Tint = Color3.fromHex(hex),
		Rays = rays,
		Width = width,
		Tempo = tempo,
		Float = float,
		Tilt = tilt,
		Shape = shape,
	}
end

local themes: { [string]: Theme } = {
	Neighborhood = theme("FFD878", 6, 0.115, 3.8, 3, 1.3, "spark"),
	PublicWorks = theme("FFAE58", 4, 0.135, 4.6, 2, -1, "puff"),
	Airport = theme("C7F5FF", 4, 0.065, 3, 4, -2, "trail"),
	Industrial = theme("FF924F", 8, 0.075, 4.3, 2, 1, "ember"),
	Financial = theme("A5FFA1", 6, 0.095, 4, 3, -0.7, "glint"),
	Harbor = theme("FFC474", 5, 0.125, 5, 3, -2, "buoy"),
	Ocean = theme("62EAD7", 5, 0.14, 4.7, 4, 1.7, "bubble"),
	Metropolitan = theme("7BAFFF", 8, 0.075, 3.5, 2, -0.8, "window"),
	Aerospace = theme("FFA16D", 5, 0.07, 3.2, 4, -2.3, "comet"),
	Ultimate = theme("A79CFF", 9, 0.09, 5.1, 4, 2, "star"),
	OP = theme("C88BFF", 8, 0.09, 4.4, 4, 2, "star"),
}

function CrateFx.theme(id: string): Theme
	return themes[id] or themes.Neighborhood
end

export type Rig = {
	Theme: Theme,
	Outer: Frame,
	Rays: Frame,
	Motes: { Frame },
	IconY: UDim, -- centro da arte no palco (sobe quando o AUTO OPEN ocupa a parte de baixo)
}

local function layer(
	parent: GuiObject,
	name: string,
	color: Color3,
	alpha: number,
	z: number,
	size: UDim2,
	position: UDim2,
	radius: number?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = size
	f.Position = position
	f.BackgroundColor3 = color
	f.BackgroundTransparency = alpha
	f.BorderSizePixel = 0
	f.ZIndex = z
	if radius then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

function CrateFx.build(stage: GuiObject, themeConfig: Theme, z: number): Rig
	local tint = themeConfig.Tint
	local center = UDim2.fromScale(0.5, 0.46)
	local outer = layer(stage, "Halo", tint, 0.89, z, UDim2.fromScale(0.91, 0.81), center, 999)
	layer(stage, "HaloInner", tint, 0.93, z, UDim2.fromScale(0.74, 0.66), center, 999)
	local rays = layer(stage, "Sunburst", tint, 1, z, UDim2.fromScale(0.97, 0.97), center, nil)
	for i = 1, themeConfig.Rays do
		local ray =
			layer(rays, "Ray", tint, 0.49, z, UDim2.fromScale(0.99, themeConfig.Width), UDim2.fromScale(0.5, 0.5), nil)
		ray.Rotation = (i - 1) * 180 / themeConfig.Rays
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.25),
			NumberSequenceKeypoint.new(0.55, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
	end

	local shape = themeConfig.Shape
	local w = if shape == "trail" or shape == "comet" then 17 elseif shape == "puff" or shape == "buoy" then 12 else 7
	local h = if shape == "window" then 10 elseif shape == "puff" then 6 elseif w == 17 then 3 else 7
	local soft = if shape == "bubble" or shape == "puff" or shape == "buoy" then 999 else 1
	local motes = {}
	for i = 1, 2 do
		local f = layer(
			stage,
			shape,
			tint:Lerp(Color3.new(1, 1, 1), 0.35),
			0.32,
			z + 1,
			UDim2.fromOffset(w, h),
			UDim2.fromScale(if i == 1 then 0.19 else 0.81, if i == 1 then 0.24 else 0.70),
			soft
		)
		f.Rotation = if soft == 999 or shape == "window" then 0 elseif w == 17 then -27 else 45
		table.insert(motes, f)
	end
	return { Theme = themeConfig, Outer = outer, Rays = rays, Motes = motes, IconY = UDim.new(0.46, 0) }
end

function CrateFx.pose(rig: Rig, icon: ImageLabel?, seconds: number, still: boolean)
	local t = seconds / rig.Theme.Tempo * math.pi * 2
	local wave = if still then 0 else math.sin(t)
	rig.Rays.Rotation = rig.Theme.Tilt * 11 + wave * 13
	rig.Outer.BackgroundTransparency = 0.89 + wave * 0.035
	for i, mote in rig.Motes do
		mote.BackgroundTransparency = 0.33 + wave * 0.16 * (if i == 1 then 1 else -1)
		mote.Position = UDim2.new(
			if i == 1 then 0.19 else 0.81,
			0,
			if i == 1 then 0.24 else 0.70,
			wave * (if i == 1 then -3 else 3)
		)
	end
	if icon then
		icon.Position = UDim2.new(0.5, 0, rig.IconY.Scale, rig.IconY.Offset + wave * (rig.Theme.Float + 2))
		icon.Rotation = wave * rig.Theme.Tilt
	end
end

return CrateFx
