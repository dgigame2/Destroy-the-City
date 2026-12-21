--!strict
-- Destroços cosméticos; jamais use estas peças como colisores ou zonas de dano.
local AssetService = game:GetService("AssetService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local Fx = {}
local rng = Random.new()
local shapes = {
	Vector3.new(0.65, 0.52, 1.26),
	Vector3.new(0.96, 0.86, 0.96),
	Vector3.new(1.45, 0.23, 0.90),
	Vector3.new(1.18, 0.37, 1.42),
}
local meshIds = {
	"rbxassetid://73978935958618",
	"rbxassetid://104410261372850",
	"rbxassetid://112843646164891",
	"rbxassetid://140446282539378",
}
local meshSizes = {
	Vector3.new(0.76, 0.410, 0.460),
	Vector3.new(0.9095, 0.8268, 0.7704),
	Vector3.new(1.19325, 0.2754, 0.7611),
	Vector3.new(0.96615, 0.3686, 0.7571),
}
local loaded: { [number]: MeshPart } = {}
function Fx.preload()
	for i, id in meshIds do
		task.spawn(function()
			local ok, mesh = pcall(function()
				return AssetService:CreateMeshPartAsync(Content.fromUri(id))
			end)
			if ok and mesh then
				loaded[i] = mesh
			end
		end)
	end
end

local palette = {
	Dust = { Color3.fromRGB(161, 111, 66), Color3.fromRGB(83, 79, 73), Color3.fromRGB(218, 173, 115) },
	Water = { Color3.fromRGB(84, 112, 104), Color3.fromRGB(65, 80, 90), Color3.fromRGB(153, 184, 165) },
	Wind = { Color3.fromRGB(117, 136, 143), Color3.fromRGB(76, 92, 105), Color3.fromRGB(197, 215, 215) },
	Coral = { Color3.fromRGB(162, 114, 99), Color3.fromRGB(96, 96, 101), Color3.fromRGB(242, 158, 119) },
	Magma = { Color3.fromRGB(68, 52, 55), Color3.fromRGB(45, 42, 49), Color3.fromRGB(208, 78, 34) },
}
type Chip = {
	model: Model,
	pieces: { BasePart },
	pos: Vector3,
	dir: Vector3,
	distance: number,
	height: number,
	spin: number,
	angle: number,
	elapsed: number,
	life: number,
}
local active: { Chip } = {}
local connection: RBXScriptConnection? = nil
local function update(dt: number)
	for i = #active, 1, -1 do
		local c = active[i]
		c.elapsed += dt
		if c.elapsed >= c.life or not c.model.Parent then
			c.model:Destroy()
			active[i] = active[#active]
			table.remove(active)
		else
			local u = c.elapsed / c.life
			local t = math.min(1, u / 0.79)
			local drift = c.distance * (1 - (1 - t) ^ 1.35)
			local height = c.height * 4 * t * (1 - t)
			c.model:PivotTo(
				CFrame.new(c.pos + c.dir * drift + Vector3.yAxis * height)
					* CFrame.Angles(c.angle + c.spin * t, c.angle - c.spin * t * 0.58, c.spin * t * 0.7)
			)
			if u > 0.76 then
				for _, part in c.pieces do
					part.Transparency = (u - 0.76) / 0.24
				end
			end
		end
	end
	if #active == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function chip(
	parent: Instance,
	pos: Vector3,
	dir: Vector3,
	distance: number,
	height: number,
	size: number,
	kind: number,
	colors: { Color3 },
	life: number,
	low: boolean
)
	if not parent.Parent or #active >= (if low then 32 else 72) then
		return
	end
	local model = Instance.new("Model")
	model.Name = "SkillDebris"
	local kit = ReplicatedStorage:FindFirstChild("SkillDebrisMeshes")
	local template = loaded[kind] or (kit and kit:FindFirstChild(string.format("SkillDebris_%02d", kind)))
	local useMesh = template and template:IsA("MeshPart")
	local hotFace = colors == palette.Magma and not low
	local count = if hotFace then 2 elseif useMesh or low then 1 else 2
	local pieces: { BasePart } = {}
	model.WorldPivot = CFrame.identity
	for j = 1, count do
		local part: BasePart
		if j == 1 and template and template:IsA("MeshPart") then
			part = template:Clone()
			part.Name = "BlenderFragment"
			part.Size = meshSizes[kind] * size
			part.CFrame = CFrame.identity
		else
			part = if j == 2 or kind == 1 then Instance.new("CornerWedgePart") else Instance.new("WedgePart")
			part.Size = shapes[kind] * size * (if j == 1 then 1 else 0.68)
			part.CFrame = if j == 1
				then CFrame.identity
				else CFrame.new(size * 0.22, 0, size * 0.12) * CFrame.Angles(0, math.pi, 0)
		end
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = if j == 2 then colors[3] else colors[if kind <= 2 then 1 else 2]
		part.Parent = model
		table.insert(pieces, part)
	end
	model:PivotTo(CFrame.new(pos))
	model.Parent = parent
	table.insert(active, {
		model = model,
		pieces = pieces,
		pos = pos,
		dir = dir,
		distance = distance,
		height = height,
		spin = rng:NextNumber(2.8, 5.6) * (if kind % 2 == 0 then -1 else 1),
		angle = rng:NextNumber(0, math.pi * 2),
		elapsed = 0,
		life = life,
	})
	if not connection then
		connection = RunService.Heartbeat:Connect(update)
	end
end

function Fx.burst(
	parent: Instance,
	center: Vector3,
	radius: number,
	paletteName: string,
	count: number,
	heading: Vector3?
)
	local q = Options.fxScale()
	if q <= 0 then
		return
	end
	local low = QualityTier.current().Name == "Low"
	local colors = palette[paletteName] or palette.Dust
	radius = math.clamp(radius, 3, 48)
	local reduced = GuiService.ReducedMotionEnabled
	if low or reduced then
		count = math.ceil(count * 0.60)
	end
	for i = 1, count do
		local a = i * math.pi * 2 / count + rng:NextNumber(-0.19, 0.19)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		if heading and heading.Magnitude > 0.01 and (paletteName == "Wind" or paletteName == "Water") then
			local forward = heading.Unit
			local side = Vector3.new(-forward.Z, 0, forward.X)
			local fan = rng:NextNumber(-0.97, 0.97)
			local sign = if paletteName == "Wind" and i % 2 == 0 then -1 else 1
			dir = forward * math.cos(fan) * sign + side * math.sin(fan)
		end
		local kind = 1 + (i - 1) % #shapes
		local size = math.clamp(radius * rng:NextNumber(0.12, 0.22), 0.65, 4.0)
		local dist = radius * rng:NextNumber(0.56, 1.05)
		local lift = radius * rng:NextNumber(0.15, 0.33) * (if reduced then 0.55 else 1)
		local life = rng:NextNumber(0.46, 0.73)
		task.delay((i % 4) * 0.015, function()
			chip(parent, center + Vector3.yAxis * size * 0.33, dir, dist, lift, size, kind, colors, life, low)
		end)
	end
end

function Fx.kick(parent: Instance, center: Vector3, dir: Vector3, radius: number)
	if Options.fxScale() <= 0 then
		return
	end
	local low = QualityTier.current().Name == "Low"
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local back = (-dir + side * rng:NextNumber(-0.66, 0.66)).Unit
	chip(
		parent,
		center + Vector3.yAxis * 0.45,
		back,
		radius * 0.58,
		radius * 0.18,
		math.clamp(radius * 0.13, 0.45, 1.6),
		1,
		palette.Dust,
		0.38,
		low
	)
end

return Fx
