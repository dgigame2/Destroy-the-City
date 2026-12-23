--!strict
-- Dust Devil que está no jogo hoje para comparar lado a lado: as 6 peças mais as fitas e os jatos, movidos pelo próprio módulo de efeitos do jogo.
local AssetService = game:GetService("AssetService")
local Spin = require(game.ReplicatedStorage.Shared.Config.SpinModelConfig) :: any
local Vfx = require(game.ReplicatedStorage.Jogo.City.TornadoVfx) :: any
local def = Spin.Models.Dust_Devil
local TEX, TURNS, WALK = "rbxassetid://74119816018056", 1.8, 22.4 -- voltas/s do corpo; velocidade de andar
local MESHES = {
	Debris = { 130366878873337, Vector3.new(3.9086, 4.8747, 3.3149) },
	Outer = { 131346092571676, Vector3.new(3.7705, 5.7705, 3.7574) },
	Sparks = { 88726388798965, Vector3.new(2.1732, 4.7426, 3.7056) },
	Wind = { 96866269355317, Vector3.new(3.1649, 4.6790, 3.6622) },
	Inner = { 130301047260781, Vector3.new(2.7673, 5.4471, 2.7653) },
	Base = { 90762456687445, Vector3.new(2.5476, 0.7596, 2.2996) },
}
local Atual = {}

function Atual.new(height: number)
	local unit, model = height / def.Height, Instance.new("Model")
	for name, m: any in MESHES do
		local part = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. m[1]), { CollisionFidelity = Enum.CollisionFidelity.Box })
		part.Name, part.Size = name, m[2] * unit
		part.Anchored, part.CanCollide, part.CastShadow = true, false, false
		if name == "Sparks" then
			part.Material, part.Color = Enum.Material.Neon, Color3.fromRGB(255, 229, 163)
		else
			part.Material, part.TextureID, part.Color = Enum.Material.SmoothPlastic, TEX, Color3.new(1, 1, 1)
		end
		part.Transparency = if name == "Wind" then 0.15 elseif name == "Base" then 0.05 else 0
		part.Parent = model
	end
	model.Parent = workspace
	local root = Instance.new("Part")
	root.Name, root.Anchored, root.CanCollide, root.Transparency, root.Size = "Raiz", true, false, 1, Vector3.one
	root.Parent = workspace
	local vfx = Vfx.new(root, def, true)
	Vfx.resize(vfx, unit, 1)
	return { Model = model, Root = root, Vfx = vfx, Angle = 0, Pos = Vector3.zero }
end

function Atual.update(a: any, pos: Vector3, dt: number)
	local v = if dt > 0 then (pos - a.Pos) / dt / WALK else Vector3.zero
	a.Pos = pos
	a.Angle = (a.Angle + dt * TURNS * 2 * math.pi) % (4 * math.pi)
	a.Root.CFrame = CFrame.new(pos)
	Vfx.update(a.Vfx, a.Model, a.Root.CFrame, a.Angle, dt, v.X, v.Z, false)
end

return Atual
