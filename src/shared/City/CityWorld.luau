--!strict
-- Monta a cidade no CLIENTE a partir do layout (Logic/CityGen), que é o mesmo em todo mundo pela semente.
-- Nada disso é replicado: o servidor só guarda dados (Logic/CityState). Chão, costa e decoração saem do
-- CityTerrain; cada construção vira um Model com o BuildingId = índice da Placement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityGen = require(Shared.Logic.CityGen)
local CityTerrain = require(Shared.Logic.CityTerrain)
local SafePlaza = require(Shared.Logic.SafePlaza)
local Rng = require(Shared.Logic.Rng)
local Templates = require(Shared.Buildings.Templates)
local CityConfig = require(Shared.Config.CityConfig)
local CityPlans = require(Shared.Config.CityPlans)
local DistrictConfig = require(Shared.Config.DistrictConfig)
local MapConfig = require(Shared.Config.MapConfig)

local Builder = require(script.Parent.Builder)

local CityWorld = {}

export type MapInfo = MapConfig.MapInfo

function CityWorld.map(id: string): MapInfo?
	for _, map in MapConfig do
		if map.Id == id then
			return map
		end
	end
	return nil
end

-- Mesmo layout em servidor e clientes (determinístico).
function CityWorld.layout(map: MapInfo, mapScale: number): CityGen.Layout
	return CityGen.generate(
		CityPlans[map.Id],
		DistrictConfig[map.Style],
		Templates,
		Rng.new(map.Seed),
		CityConfig,
		mapScale
	)
end

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Praça segura (Logic/SafePlaza): cúpula, anel neon no chão (a borda exata da proteção do servidor),
-- caminhos em cruz, monumento de vento no centro, bancos/canteiros/postes nas laterais e placas nas entradas.
-- Tudo cenário: sem colisão nem consulta (não é alvo e não bloqueia o tornado).
local function drawSafeZone(map: MapInfo, layout: CityGen.Layout, parent: Instance)
	local bounds, y = layout.SafeZone, layout.SafeZoneY
	if not bounds or not y then
		return
	end
	local art = CityConfig.SafeZoneArt
	local plaza = SafePlaza.layout(bounds, CityConfig.SafePlaza)
	local x, z = plaza.Center[1], plaza.Center[2]
	local rx, rz = plaza.Radius[1], plaza.Radius[2]
	local cyan = Color3.fromRGB(44, 220, 255)
	local folder = Instance.new("Folder")
	folder.Name = "SafeZone"
	folder.Parent = parent
	local function part(name: string, size: Vector3, cframe: CFrame, color: Color3?): Part
		local item = Instance.new("Part")
		item.Name = name
		item.Anchored = true
		item.CanCollide = false
		item.CanQuery = false
		item.CanTouch = false
		item.CastShadow = false
		item.Size = size
		item.CFrame = cframe
		item.Color = color or cyan
		item.TopSurface = Enum.SurfaceType.Smooth
		item.Parent = folder
		return item
	end
	-- Ball força tamanho uniforme; a malha esférica estica a cúpula até a elipse protegida (CityGen.inSafeZone).
	-- Por dentro o cliente a deixa quase invisível (CityClient: câmera dentro da cúpula).
	-- altura = raio da praça (meia esfera de verdade): cobre os tornados grandes
	local height = math.max(art.Height, math.min(rx, rz) * art.DomeRise)
	local dome = part("SafeZoneDome", Vector3.new(rx * 2, height * 2, rz * 2), CFrame.new(x, y, z))
	dome.Material = Enum.Material.ForceField
	dome.Transparency = 0.45
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = dome
	-- anel no chão: a borda exata da proteção
	for k = 0, art.Ring - 1 do
		local a0, a1 = 2 * math.pi * k / art.Ring, 2 * math.pi * (k + 1) / art.Ring
		local p0 = Vector3.new(x + rx * math.cos(a0), y, z + rz * math.sin(a0))
		local p1 = Vector3.new(x + rx * math.cos(a1), y, z + rz * math.sin(a1))
		local edge = part(
			"SafeZoneEdge",
			Vector3.new(art.Edge, art.Edge, (p1 - p0).Magnitude + art.Edge),
			CFrame.lookAt((p0 + p1) / 2, p1)
		)
		edge.Material = Enum.Material.Neon
	end
	-- caminhos em cruz (piso mais claro), do centro até as entradas
	local path = Color3.fromRGB(238, 232, 222)
	part("SafeZonePath", Vector3.new(rx * 2, 0.1, art.PathWidth), CFrame.new(x, y + 0.05, z), path).Material =
		Enum.Material.SmoothPlastic
	part("SafeZonePath", Vector3.new(art.PathWidth, 0.1, rz * 2), CFrame.new(x, y + 0.05, z), path).Material =
		Enum.Material.SmoothPlastic
	-- monumento de vento: base redonda, coluna e três pás inclinadas em espiral (ponto de referência)
	local h = art.MonumentHeight
	part("Monument", Vector3.new(3, 16, 16), CFrame.new(x, y + 1.5, z) * CFrame.Angles(0, 0, math.rad(90)), path).Shape =
		Enum.PartType.Cylinder
	part("Monument", Vector3.new(2.4, h, 2.4), CFrame.new(x, y + 3 + h / 2, z), Color3.fromRGB(236, 240, 248))
	for k = 0, 2 do
		local turn = CFrame.new(x, y + 3 + h * (0.45 + k * 0.2), z) * CFrame.Angles(0, math.rad(k * 120 + 20), 0)
		local blade = part(
			"Monument",
			Vector3.new(12 - k * 2, 1, 3),
			turn * CFrame.new(6 - k, 0, 0) * CFrame.Angles(math.rad(25), 0, math.rad(-20)),
			cyan
		)
		blade.Material = Enum.Material.Neon
	end
	-- bancos, canteiros e postes nas laterais
	for _, item in plaza.Decor do
		local template = Templates[item.Template]
		if template then
			local cframe = CFrame.new(item.X, y, item.Z) * CFrame.Angles(0, math.rad(item.Rotation), 0)
			local model = Builder.build(template, map.Palette, 1, cframe)
			for _, piece in model:GetDescendants() do
				if piece:IsA("BasePart") then
					piece.CanQuery = false
					piece.CanCollide = false
				end
			end
			model.Parent = folder
		end
	end
	-- placa SAFE ZONE com escudo por cima de cada entrada, lida de fora e de dentro
	for _, gate in plaza.Gates do
		local facing = CFrame.new(gate.X, y, gate.Z) * CFrame.Angles(0, math.rad(90 - gate.Rotation), 0)
		local sign = part(
			"SafeZoneSign",
			Vector3.new(art.SignWidth, art.SignHeight, 0.8),
			facing * CFrame.new(0, art.SignLift + art.SignHeight / 2, 0),
			Color3.fromRGB(15, 49, 93)
		)
		for _, side in { -1, 1 } do
			part(
				"SafeZonePost",
				Vector3.new(0.8, art.SignLift + art.SignHeight, 0.8),
				facing * CFrame.new(side * (art.SignWidth / 2 - 0.4), (art.SignLift + art.SignHeight) / 2, 0),
				Color3.fromRGB(15, 49, 93)
			)
		end
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local surface = Instance.new("SurfaceGui")
			surface.Face = face
			surface.PixelsPerStud = 20
			surface.Parent = sign
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.GothamBlack
			label.Text = "🛡️ SAFE ZONE"
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextScaled = true
			label.Parent = surface
		end
	end
end

-- Chão, faixas, terra, mar e paredes invisíveis da costa; cenário fora da cidade (não é comível).
function CityWorld.terrain(map: MapInfo, layout: CityGen.Layout, parent: Instance, shouldYield: boolean)
	local terrain = CityTerrain.generate(layout.Grid, map.Biome, Rng.new(map.Seed + 77), CityConfig, Templates)
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = parent
	drawSafeZone(map, layout, ground)
	for index, data in terrain.Slabs do
		local part = Instance.new("Part")
		part.Name = data.Name
		part.Anchored = true
		part.Size = Vector3.new(data.Size[1], data.Size[2], data.Size[3])
		part.Position = Vector3.new(data.Pos[1], data.Pos[2], data.Pos[3])
		part.Color = rgb(data.Color)
		if data.Invisible then
			part.Transparency = 1
			part.CastShadow = false
			part.CanQuery = false
			Builder.studify(part, true)
		elseif data.Material == "Water" then
			Builder.studify(part, true)
			part.Material = Enum.Material.Glass
			part.Transparency = 0.15
			part.CastShadow = false
		elseif data.Material == "Ice" then
			Builder.studify(part, true)
			part.Material = Enum.Material.Ice
		elseif data.Name == "Foam" then
			Builder.studify(part, true)
			part.Transparency = 0.25
			part.CastShadow = false
			part.CanCollide = false
		elseif data.Name == "Cloud" then
			Builder.studify(part, true)
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = 0.08
			part.CastShadow = false
			part.CanCollide = false
			part.CanQuery = false
		elseif data.Name == "Mountain" or data.Name == "Islet" or data.Name == "Meadow" then
			Builder.studify(part)
			part.CanQuery = false
		else
			Builder.studify(part)
		end
		local checker = data.Checker
		if checker then
			-- 2º tom do xadrez: imagem 2x2 tingida no topo (CityConfig.CheckerTexture), em vez de 1 peça por quadrado
			local texture = Instance.new("Texture")
			texture.Face = Enum.NormalId.Top
			texture.Texture = CityConfig.CheckerTexture.Id
			texture.Color3 = rgb(checker.Color)
			texture.StudsPerTileU = checker.Tile
			texture.StudsPerTileV = checker.Tile
			texture.OffsetStudsU = checker.OffsetU
			texture.OffsetStudsV = checker.OffsetV
			texture.Parent = part
		end
		part.Parent = ground
		if shouldYield and index % CityConfig.BuildYieldEvery == 0 then
			task.wait()
		end
	end
	-- paredes invisíveis da costa (ninguém entra no mar)
	local walls = Instance.new("Folder")
	walls.Name = "CoastWalls"
	walls.Parent = ground
	for _, data in layout.Walls do
		local wall = Instance.new("Part")
		wall.Name = "Wall"
		wall.Anchored = true
		wall.Transparency = 1
		wall.CastShadow = false
		wall.CanQuery = false
		wall.Size = Vector3.new(data.Size[1], data.Size[2], data.Size[3])
		wall.Position = Vector3.new(data.Pos[1], data.Pos[2], data.Pos[3])
		wall.Parent = walls
	end
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = ground
	for _, item in terrain.Decor do
		local cframe = CFrame.new(item.X, item.Y, item.Z) * CFrame.Angles(0, math.rad(item.Rotation), 0)
		local model = Builder.build(Templates[item.Template], map.Palette, item.Variant, cframe)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanQuery = false -- decoração não é comível nem bloqueia a mordida
			end
		end
		model.Parent = decor
	end
end

-- Uma construção (sem pai). Atributos: BuildingId, Tier, Template.
function CityWorld.building(map: MapInfo, placement: CityGen.Placement, id: number): Model
	local template = Templates[placement.Template]
	local cframe = CFrame.new(placement.X, placement.Y, placement.Z) * CFrame.Angles(0, math.rad(placement.Rotation), 0)
	local model = Builder.build(template, map.Palette, placement.Variant, cframe)
	model:SetAttribute("BuildingId", id)
	model:SetAttribute("Tier", template.Tier)
	model:SetAttribute("Template", placement.Template)
	return model
end

return CityWorld
