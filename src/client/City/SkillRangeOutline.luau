--!strict
-- Projects an exact ground XZ radius above world geometry, but below interactive HUD.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Outline = {}
local NEAR = 0.65
local TAU = 2 * math.pi
local screen: ScreenGui? = nil
local users = 0

export type State = {
	Container: Frame,
	Lines: { Frame },
	Directions: { Vector3 },
	Alive: boolean,
}

local function getScreen(): ScreenGui?
	if screen and screen.Parent then
		return screen
	end
	local player = Players.LocalPlayer
	local gui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	if not gui then
		return nil
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "SkillRangeOutlines"
	layer.ResetOnSpawn = false
	layer.DisplayOrder = -1
	layer.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- mesma origem do WorldToViewportPoint (celular com entalhe)
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.Parent = gui
	screen = layer
	return layer
end

function Outline.new(color: Color3, low: boolean): State
	local container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Active = false
	container.Selectable = false
	container.Name = "Outline"
	container.Parent = getScreen()
	local lines: { Frame } = {}
	local directions: { Vector3 } = {}
	local count = if low then 32 else 56
	for i = 1, count do
		local a = (i - 1) * TAU / count
		directions[i] = Vector3.new(math.cos(a), 0, math.sin(a))
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BorderSizePixel = 0
		line.BackgroundColor3 = color
		line.Active = false
		line.Selectable = false
		line.Visible = false
		line.Parent = container
		lines[i] = line
	end
	users += 1
	return { Container = container, Lines = lines, Directions = directions, Alive = true }
end

local function clipAxis(a: number, delta: number, lo: number, hi: number, size: number): (number, number)
	if math.abs(delta) < 0.0001 then
		if a < 0 or a > size then
			return 1, 0
		end
		return lo, hi
	end
	local p, q = -a / delta, (size - a) / delta
	return math.max(lo, math.min(p, q)), math.min(hi, math.max(p, q))
end

function Outline.clip(a: Vector2, b: Vector2, size: Vector2): (Vector2?, Vector2?)
	local delta = b - a
	local lo, hi = clipAxis(a.X, delta.X, 0, 1, size.X)
	lo, hi = clipAxis(a.Y, delta.Y, lo, hi, size.Y)
	if hi <= lo then
		return nil, nil
	end
	return a + delta * lo, a + delta * hi
end

local function hide(state: State)
	for _, line in state.Lines do
		line.Visible = false
	end
end

function Outline.update(state: State, center: Vector3, radius: number, opacity: number, bold: number?)
	if not state.Alive then
		return
	end
	if not state.Container.Parent then
		state.Container.Parent = getScreen()
	end
	local camera = Workspace.CurrentCamera
	if not camera or opacity <= 0.01 or radius <= 0 then
		hide(state)
		return
	end
	local size = camera.ViewportSize
	if size.X < 1 or size.Y < 1 then
		hide(state)
		return
	end
	local points = state.Directions
	local origin = center + Vector3.new(0, 0.16, 0)
	local thickness = math.clamp(size.Y * 0.004, 2.4, 4.8) * (bold or 1)
	local wa = origin + points[#points] * radius
	local pa = camera:WorldToViewportPoint(wa)
	for i, line in state.Lines do
		local wb = origin + points[i] * radius
		local pb = camera:WorldToViewportPoint(wb)
		local ap, bp = pa, pb
		if ap.Z < NEAR and bp.Z >= NEAR then
			ap = camera:WorldToViewportPoint(wa:Lerp(wb, (NEAR - ap.Z) / (bp.Z - ap.Z)))
		elseif bp.Z < NEAR and ap.Z >= NEAR then
			bp = camera:WorldToViewportPoint(wb:Lerp(wa, (NEAR - bp.Z) / (ap.Z - bp.Z)))
		end
		wa, pa = wb, pb
		if ap.Z < NEAR - 0.01 or bp.Z < NEAR - 0.01 then
			line.Visible = false
			continue
		end
		local a, b = Outline.clip(Vector2.new(ap.X, ap.Y), Vector2.new(bp.X, bp.Y), size)
		if not a or not b then
			line.Visible = false
			continue
		end
		local delta = b - a
		local middle = (a + b) * 0.5
		line.Position = UDim2.fromOffset(middle.X, middle.Y)
		line.Size = UDim2.fromOffset(delta.Magnitude + thickness * 0.5, thickness)
		line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		line.BackgroundTransparency = 1 - math.clamp(opacity, 0, 1)
		line.Visible = true
	end
end

-- Faixa com pontas redondas de `from` a `to` (iguais = círculo): refaz os pontos e desenha como o círculo.
function Outline.lane(state: State, from: Vector3, to: Vector3, radius: number, opacity: number)
	local half = Vector3.new(to.X - from.X, 0, to.Z - from.Z) / 2
	local angle = math.atan2(half.Z, half.X)
	local count = #state.Directions
	for i = 1, count do
		local a = (i - 0.5) * TAU / count - math.pi / 2 -- a 1ª metade fica na ponta de `to`
		local cap = if i <= count / 2 then half else -half
		state.Directions[i] = cap + Vector3.new(math.cos(a + angle), 0, math.sin(a + angle)) * radius
	end
	Outline.update(state, from + half, 1, opacity, 2) -- lição da skill: linha grossa, o foco escurece a tela
end

-- Cone (PULL): ponta em `center`, arco no alcance. direction = vetor unitário no chão; minDot = cosseno da meia abertura.
function Outline.sector(
	state: State,
	center: Vector3,
	direction: Vector3,
	reach: number,
	minDot: number,
	opacity: number,
	bold: number?
)
	local half = math.acos(minDot)
	local facing = math.atan2(direction.Z, direction.X)
	local count = #state.Directions
	state.Directions[1] = Vector3.zero
	for i = 2, count do
		local a = facing - half + (i - 2) / (count - 2) * 2 * half
		state.Directions[i] = Vector3.new(math.cos(a), 0, math.sin(a))
	end
	Outline.update(state, center, reach, opacity, bold or 2)
end

function Outline.destroy(state: State)
	if not state.Alive then
		return
	end
	state.Alive = false
	state.Container:Destroy()
	users -= 1
	if users == 0 and screen then
		screen:Destroy()
		screen = nil
	end
end

return Outline
