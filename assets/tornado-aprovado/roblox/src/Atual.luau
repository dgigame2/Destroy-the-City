--!strict
-- Tornado que está no jogo hoje para comparar lado a lado: as 6 peças mais as fitas e os jatos, movidos pelo próprio módulo de efeitos do jogo.
local AssetService = game:GetService("AssetService")
local Spin = require(game.ReplicatedStorage.Shared.Config.SpinModelConfig) :: any
local Vfx = require(game.ReplicatedStorage.Jogo.City.TornadoVfx) :: any
local def = Spin.Models.Tornado
local TEX, TURNS, WALK = "rbxassetid://95527742579271", 1.5, 22.4 -- voltas/s do corpo; velocidade de andar
local MESHES = {
	Outer = { 84974171832337, Vector3.new(4.3056, 6.034, 4.2616) },
	Inner = { 72803656055135, Vector3.new(2.715, 5.4374, 2.7009) },
	Base = { 109556968779120, Vector3.new(2.6565, 0.7699, 2.6278) },
	Wind = { 95481512915031, Vector3.new(3.9555, 4.9867, 4.2474) },
	Debris = { 93715772521441, Vector3.new(3.4405, 4.76, 4.5704) },
	Sparks = { 129909781264547, Vector3.new(3.1478, 3.4213, 2.2541) },
}
local Atual = {}

function Atual.new(height: number)
	local unit, model = height / def.Height, Instance.new("Model")
	for name, m: any in MESHES do
		local part = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. m[1]), { CollisionFidelity = Enum.CollisionFidelity.Box })
		part.Name, part.Size = name, m[2] * unit
		part.Anchored, part.CanCollide, part.CastShadow = true, false, false
		if name == "Sparks" then
			part.Material, part.Color = Enum.Material.Neon, Color3.fromRGB(159, 212, 255)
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
