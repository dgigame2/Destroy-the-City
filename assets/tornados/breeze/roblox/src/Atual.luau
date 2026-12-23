--!strict
-- Breeze que está no jogo hoje para comparar lado a lado: as 6 peças mais as fitas e os jatos, movidos pelo próprio módulo de efeitos do jogo.
local AssetService = game:GetService("AssetService")
local Spin = require(game.ReplicatedStorage.Shared.Config.SpinModelConfig) :: any
local Vfx = require(game.ReplicatedStorage.Jogo.City.TornadoVfx) :: any
local def = Spin.Models.Breeze
local TEX, TURNS, WALK = "rbxassetid://128429878356138", 1.1, 22.4 -- voltas/s do corpo; velocidade de andar
local MESHES = {
	Base = { 96430956797928, Vector3.new(2.8093, 0.6314, 2.492) },
	Core = { 140273300056540, Vector3.new(2.6182, 2.8555, 2.5592) },
	Outer = { 118000116972528, Vector3.new(4.5357, 5.55, 3.9942) },
	Leaves = { 106614262235839, Vector3.new(4.9071, 4.9973, 2.8526) },
	Wind = { 114271572561710, Vector3.new(3.6417, 3.3039, 3.5444) },
	Inner = { 119050770760227, Vector3.new(3.0895, 4.7119, 3.004) },
}
local Atual = {}

function Atual.new(height: number)
	local unit, model = height / 5.55, Instance.new("Model")
	for name, m: any in MESHES do
		local part = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. m[1]), { CollisionFidelity = Enum.CollisionFidelity.Box })
		part.Name, part.Size = name, m[2] * unit
		part.Anchored, part.CanCollide, part.CastShadow = true, false, false
		if name == "Core" then
			part.Material, part.Color = Enum.Material.Neon, Color3.new(0.905882, 0.941176, 0.929412)
		else
			part.Material, part.TextureID, part.Color = Enum.Material.SmoothPlastic, TEX, Color3.new(1, 1, 1)
		end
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
