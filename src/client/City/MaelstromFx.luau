--!strict
-- WhirlpoolV3 é uma lente real com lábio recortado e UVs planares. Amplia só o relevo Y
-- para aproveitar a malha e a textura já em jogo, sem cortar o chão nem mudar o alcance.
local AssetService = game:GetService("AssetService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.WhirlpoolFxConfig)
local Motion = require(Shared.Logic.WhirlpoolMotion)
local QualityTier = require(script.Parent.QualityTier)
local Options = require(script.Parent.Parent.Options)

local MaelstromFx = {}
local v4: MeshPart? = nil
function MaelstromFx.preload()
	task.spawn(function()
		local ok, mesh = pcall(function()
			return AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://115702126374308"))
		end)
		if ok and mesh then
			mesh.Size = Vector3.new(42.64714, 3.00480, 41.44317)
			v4 = mesh
		end
	end)
end
local BASE_ROTATION = CFrame.Angles(
	math.rad(Config.BaseRotationDeg[1]),
	math.rad(Config.BaseRotationDeg[2]),
	math.rad(Config.BaseRotationDeg[3])
)
local WATER_MATERIAL = (Enum.Material :: any)[Config.Material] :: Enum.Material

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function waterPart(parent: Instance, name: string, color: Color3, shape: Enum.PartType): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = WATER_MATERIAL
	p.Color = color
	p.Transparency = 1
	p.Shape = shape
	p.Size = Vector3.one * 0.05
	p.Parent = parent
	return p
end

local function ellipse(p: Part, at: Vector3, x: number, y: number, z: number, angle: number, alpha: number)
	p.Size = Vector3.new(math.max(x, 0.05), math.max(y, 0.05), math.max(z, 0.05))
	p.CFrame = CFrame.new(at) * CFrame.Angles(0, -angle, 0)
	p.Transparency = math.clamp(1 - alpha, 0, 1)
end

function MaelstromFx.new(parent: Instance)
	local low = QualityTier.current().Name == "Low"
	local reduced = GuiService.ReducedMotionEnabled
	local detail = Options.fxScale()
	local model = Config.Models[1]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = Instance.new("Folder")
	folder.Name = "Maelstrom"
	folder.Parent = parent

	local whirl: MeshPart? = nil
	local srcSize = Vector3.one
	for _, spec in Config.Models do
		local src = (if spec.Mesh == "Whirlpool_V4" then v4 else nil) or (assets and assets:FindFirstChild(spec.Mesh))
		if src and src:IsA("MeshPart") then
			local mesh = src:Clone()
			mesh.Name = "WaterBowl"
			mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow =
				true, false, false, false, false
			mesh.Material = WATER_MATERIAL
			mesh.Reflectance = Config.Reflectance
			mesh.Color = Color3.new(1, 1, 1)
			mesh.TextureID = spec.Texture
			mesh.Transparency = 1
			mesh.Size = Vector3.one * 0.05
			mesh.Parent = folder
			model, whirl, srcSize = spec, mesh, src.Size
			break
		end
	end
	local fallback: { Part } = {}
	if not whirl then
		local c = Config.Fallback
		for i, color in { c.Outside, c.Inside, c.Center } do
			fallback[i] = waterPart(folder, "WaterFallback", rgb(color), Enum.PartType.Cylinder)
		end
	end

	local currents: { Part } = {}
	local edge: { Part } = {}
	local rc, ec = Config.Ring, Config.Edge
	local arms = 2
	local perArm = math.max(3, math.floor((if low then rc.LowCount else rc.Count) * detail))
	for i = 1, arms * perArm do
		local color = rgb(rc.Color):Lerp(rgb(ec.Near), if i % 2 == 1 then 0.05 else 0.21)
		currents[i] = waterPart(folder, "DrainFoam", color, Enum.PartType.Ball)
	end
	for i = 1, math.max(4, math.floor((if low then ec.LowCount else ec.Count) * detail)) do
		local color = rgb(ec.Near):Lerp(rgb(ec.Foam), (i % 3) * 0.37)
		edge[i] = waterPart(folder, "RimWash", color, Enum.PartType.Ball)
	end
	local offset = Vector3.new(model.BoxOffset[1], model.BoxOffset[2], model.BoxOffset[3])
	local direction = if Config.SpinSpeed < 0 then -1 else 1
	local spin = Config.SpinSpeed * (if reduced then Config.ReducedMotionSpin else 1)
	return {
		Update = function(center: Vector3, radius: number, t: number, _index: number, progress: number)
			local f = Motion.envelope(progress, Config.FadeIn, Config.FadeOut)
			local r = radius * (Config.StartScale + (1 - Config.StartScale) * f)
			local k = 2 * r / model.MeshWidth
			local kY = k * model.DepthScale * (0.25 + 0.75 * f)
			local base = center + Vector3.yAxis * model.Gap
			if whirl then
				whirl.Size = Vector3.new(srcSize.X * k, srcSize.Y * kY, srcSize.Z * k)
				whirl.CFrame = CFrame.new(base)
					* CFrame.Angles(0, -t * spin, 0)
					* BASE_ROTATION
					* CFrame.new(offset.X * k, offset.Y * kY, offset.Z * k)
				whirl.Transparency = 1 - (1 - Config.Transparency) * f
			else
				for i, p in fallback do
					local diameter = 2 * r * (1 - (i - 1) * 0.36)
					local height = k * math.max(0.04, (0.37 - i * 0.07) * f)
					p.Size = Vector3.new(height, diameter, diameter)
					p.CFrame = CFrame.new(base + Vector3.yAxis * (i * 0.08 * k)) * CFrame.Angles(0, 0, math.pi / 2)
					p.Transparency = 1 - f * (0.73 + (i - 1) * 0.10)
				end
			end
			for i, p in currents do
				local arm = if i > perArm then 1 else 0
				local offsetPhase = ((i - 1) % perArm) / perArm
				local phase = (offsetPhase + (if reduced then 0 else t * rc.DrainSpeed)) % 1
				local fraction, angle, taper, opacity, tangent = Motion.current(phase, t * spin, arm, direction, rc)
				-- Following the risen outer face, then lowering and dissolving into the dark throat.
				local surface = k
					* (model.HeightAtCenter * model.DepthScale + model.Relief * math.sin(phase * math.pi) ^ 0.8)
				local lift = (surface + rc.Height * k) * f
				local at = base + Vector3.new(math.cos(angle) * r * fraction, lift, math.sin(angle) * r * fraction)
				ellipse(
					p,
					at,
					rc.Length * k * taper,
					rc.Height * k * taper * f,
					rc.Width * k * taper,
					tangent,
					opacity * f * (1 - rc.Transparency)
				)
			end
			for i, p in edge do
				local a = (i / #edge) * math.pi * 2 + (i % 5) * 0.16 + t * spin * 0.24
				local spread = 0.93 + (i % 4) * 0.031
				local wave = if reduced then 0.84 else 0.72 + 0.28 * math.sin(t * 5.5 + i * 1.3)
				local at = base + Vector3.new(math.cos(a) * spread * r, ec.Height * k * f, math.sin(a) * spread * r)
				ellipse(
					p,
					at,
					ec.Length * r * (0.7 + (i % 4) * 0.22) * wave,
					ec.Height * k * f,
					ec.Width * r * f,
					a + math.pi / 2,
					(1 - ec.Transparency) * wave * f
				)
			end
		end,
		Destroy = function()
			folder:Destroy()
		end,
	}
end

return MaelstromFx
