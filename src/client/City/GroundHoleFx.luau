--!strict
-- Abre um buraco redondo no chão do mapa (só no CLIENTE, só enquanto dura) para o funil do redemoinho do Maelstrom aparecer.
-- O chão (Workspace.City.Ground, CityWorld.terrain) é feito de placas grandes: cada placa que toca o círculo é tirada do mundo e
-- trocada por faixas (clones) que deixam o círculo livre; uma placa invisível mantém a colisão local igual. close() desfaz tudo.
-- Só placas diretas de Ground (ruas, calçadas, lotes, grama, base); prédios, casas e props (Decor, SafeZone, City/...) ficam de fora.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config.WhirlpoolFxConfig).Ground

export type Hole = {
	Folder: Folder,
	Originals: { [BasePart]: Instance },
}

local GroundHoleFx = {}

local function groundFolder(): Instance?
	local city = Workspace:FindFirstChild("City")
	return city and city:FindFirstChild("Ground")
end

local function excluded(name: string): boolean
	return table.find(Config.ExcludeNames, name) ~= nil
end

local function cut(src: BasePart, folder: Folder, x0: number, x1: number, z0: number, z1: number)
	if x1 - x0 < 0.05 or z1 - z0 < 0.05 then
		return
	end
	local p = src:Clone()
	p.Size = Vector3.new(x1 - x0, src.Size.Y, z1 - z0)
	p.Position = Vector3.new((x0 + x1) / 2, src.Position.Y, (z0 + z1) / 2)
	p.Parent = folder
end

function GroundHoleFx.open(center: Vector3, radius: number): Hole?
	local ground = groundFolder()
	if ground == nil then
		return nil
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground }
	params.MaxParts = Config.MaxSlabs * 3
	local folder = Instance.new("Folder")
	folder.Name = "GroundHole"
	local hole: Hole = { Folder = folder, Originals = {} }
	local cx, cz = center.X, center.Z
	local R = radius * Config.Radius
	local count = 0
	for _, part in Workspace:GetPartBoundsInRadius(center, radius, params) do
		if count >= Config.MaxSlabs then
			break
		end
		if
			part.Parent ~= ground
			or not part:IsA("Part")
			or excluded(part.Name)
			or math.abs(part.CFrame.RightVector.X) < 0.999
			or math.abs(part.CFrame.UpVector.Y) < 0.999
		then
			continue
		end
		local top = part.Position.Y + part.Size.Y / 2
		if top < center.Y - Config.TopBelow or top > center.Y + Config.TopAbove then
			continue
		end
		local x0, x1 = part.Position.X - part.Size.X / 2, part.Position.X + part.Size.X / 2
		local z0, z1 = part.Position.Z - part.Size.Z / 2, part.Position.Z + part.Size.Z / 2
		local zlo, zhi = math.max(z0, cz - R), math.min(z1, cz + R)
		if zlo >= zhi or x1 < cx - R or x0 > cx + R then
			continue
		end
		count += 1
		cut(part, folder, x0, x1, z0, zlo) -- sobra de cima e de baixo (fora da faixa do círculo)
		cut(part, folder, x0, x1, zhi, z1)
		local n = math.max(1, math.ceil(Config.Strips * (zhi - zlo) / (2 * R)))
		for i = 1, n do
			local za = zlo + (zhi - zlo) * (i - 1) / n
			local zb = zlo + (zhi - zlo) * i / n
			local dz = (za + zb) / 2 - cz
			local w = math.sqrt(math.max(R * R - dz * dz, 0))
			local hx0, hx1 = math.max(x0, cx - w), math.min(x1, cx + w)
			if hx0 >= hx1 then
				cut(part, folder, x0, x1, za, zb)
			else
				cut(part, folder, x0, hx0, za, zb)
				cut(part, folder, hx1, x1, za, zb)
			end
		end
		if part.CanCollide then
			-- colisão local do trecho tirado continua (sem isso o personagem local cairia no buraco e o servidor não)
			local plug = Instance.new("Part")
			plug.Anchored = true
			plug.Transparency = 1
			plug.CanQuery = false
			plug.CanTouch = false
			plug.CastShadow = false
			local px0, px1 = math.max(x0, cx - R), math.min(x1, cx + R)
			plug.Size = Vector3.new(px1 - px0, part.Size.Y, zhi - zlo)
			plug.Position = Vector3.new((px0 + px1) / 2, part.Position.Y, (zlo + zhi) / 2)
			plug.Parent = folder
		end
		hole.Originals[part] = part.Parent
		part.Parent = nil
	end
	folder.Parent = Workspace:FindFirstChild("City") or Workspace
	return hole
end

function GroundHoleFx.close(hole: Hole)
	hole.Folder:Destroy()
	for part, parent in hole.Originals do
		if parent:IsDescendantOf(game) then
			part.Parent = parent
		end
	end
	table.clear(hole.Originals)
end

return GroundHoleFx
