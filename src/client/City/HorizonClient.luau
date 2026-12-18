--!strict
-- Névoa e cenário por tier. O exterior fica fora da lista de alvos e do LOD da cidade.
-- Refaz quando o tier de qualidade muda (menos peças e mais névoa no Low).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AtmosphereConfig = require(Shared.Config.AtmosphereConfig)
local CityConfig = require(Shared.Config.CityConfig)
local GardenExterior = require(Shared.Config.GardenExterior)
local MapConfig = require(Shared.Config.MapConfig)
local Builder = require(Shared.City.Builder)
local Templates = require(Shared.Buildings.Templates)
local Horizon = require(Shared.Logic.Horizon)

local CityClient = require(script.Parent.CityClient)
local QualityTier = require(script.Parent.QualityTier)

local BATCH = 0.004 -- segundos por quadro montando os prédios de fora

local HorizonClient = {}

local folder: Folder? = nil
local pending = 0

local function color(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function currentMap(): MapConfig.MapInfo?
	local id = ReplicatedStorage:GetAttribute("MatchMap")
	for _, map in MapConfig do
		if map.Id == id then
			return map
		end
	end
	return nil
end

-- Prédios e casas da cidade de fora: o MESMO modelo da ilha (Builder + paleta do mapa), montado 1 vez por modelo e
-- cor e clonado; sem colisão, consulta nem sombra. Em lotes por quadro para não travar ao montar.
local function placeModels(root: Folder, models: { Horizon.Piece }, palette: any)
	local protos: { [string]: Model } = {}
	local function proto(name: string, variant: number): Model?
		local key = `{name}#{variant}`
		if protos[key] == nil then
			local template = (Templates :: any)[name]
			if template == nil then
				return nil
			end
			local model = Builder.build(template, palette, variant, CFrame.new())
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
					d.CastShadow = false
				end
			end
			protos[key] = model
		end
		return protos[key]
	end
	local started = os.clock()
	for _, piece in models do
		if root.Parent == nil then
			return -- refeito por outro tier
		end
		local base = proto(piece.Template :: string, piece.Variant :: number)
		if base then
			local model = base:Clone()
			if piece.Scale then
				model:ScaleTo(piece.Scale)
			end
			model:PivotTo(CFrame.new(piece.X, piece.Y, piece.Z) * CFrame.Angles(0, math.rad(piece.Rotation), 0))
			model.Parent = root
		end
		if os.clock() - started > BATCH then
			task.wait()
			started = os.clock()
		end
	end
	for _, model in protos do
		model:Destroy()
	end
end

-- Substitui apenas a silhueta que cabia neste lote exterior.
local function detailModel(root: Folder, piece: Horizon.Piece, mark: Horizon.ExteriorDetail): boolean
	local assets = ReplicatedStorage:FindFirstChild("SkillAssets")
	local source = if assets then assets:FindFirstChild("DE_Exterior_" .. mark.Key) else nil
	if not (source and source:IsA("Model")) then
		return false
	end
	local count = 0
	for _, part in source:GetChildren() do
		if not part:IsA("MeshPart") or part.MeshId == "" then
			return false
		end
		count += 1
	end
	if count == 0 or count > GardenExterior.Detail.MaxParts then
		return false
	end
	local extents = source:GetExtentsSize()
	if math.min(extents.X, extents.Y, extents.Z) <= 0 then
		return false
	end
	local sideways = math.abs(math.sin(math.rad(mark.Yaw - piece.Rotation))) > 0.5
	local width = if sideways then piece.SZ else piece.SX
	local depth = if sideways then piece.SX else piece.SZ
	local scale = math.min(width / extents.X, mark.Height / extents.Y, depth / extents.Z)
	local model = source:Clone()
	model:ScaleTo(source:GetScale() * scale)
	local base = piece.Y - piece.SY / 2
	model:PivotTo(CFrame.new(piece.X, base, piece.Z) * CFrame.Angles(0, math.rad(mark.Yaw), 0))
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	model.Parent = root
	return true
end

local function apply()
	local map = currentMap()
	local layout = CityClient.layout()
	if map == nil or layout == nil then
		return
	end
	local tier = QualityTier.current()
	local light = map.Biome.Lighting

	-- névoa: sobre o Atmosphere que o servidor pôs (só no cliente; cada tier tem a sua)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		local density, haze = Horizon.fog(light.AtmosphereDensity, light.Haze, AtmosphereConfig.Fog[tier.Name])
		atmosphere.Density = density
		atmosphere.Haze = haze
	end

	-- pós-processamento por tier (Low = sem Bloom nem SunRays)
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Enabled = tier.Bloom
	end
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if rays then
		rays.Enabled = tier.SunRays
	end

	-- horizonte falso
	if folder then
		folder:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Horizon"
	root.Parent = Workspace
	folder = root
	local near, far = color(light.AtmosphereColor), color(light.AtmosphereDecay)
	local ends = Horizon.streetEnds(layout.Grid, CityConfig.CellSize, AtmosphereConfig.OuterCity.Ends)
	local pieces: { Horizon.Piece }
	if map.Biome.GardenCoast and layout.Grid.Harbor then
		pieces = Horizon.garden(map, layout.Grid, CityConfig, GardenExterior, tier.Name, ends)
	else
		local sx, sz, border = layout.Size[1], layout.Size[2], map.Biome.Border
		local counts = AtmosphereConfig.Counts[tier.Name]
		pieces = Horizon.generate(map.Seed, sx, sz, border, AtmosphereConfig, counts)
		for _, piece in Horizon.outerCity(map.Seed, sx, sz, border, AtmosphereConfig, counts, ends) do
			table.insert(pieces, piece)
		end
	end
	-- cidade de fora = linguagem visual da ilha: cores do bioma (chão, ruas, calçada) e os mesmos modelos da cidade
	local biome = map.Biome :: any
	local outer: { [string]: Color3 } = {
		Ground = color(biome.Ground[1]),
		Road = color(biome.Road[1]),
		Walk = color(biome.Walk),
		Highway = color(biome.Asphalt[1]),
		Pillar = color(biome.Asphalt[1]),
		GiantGround = color(biome.Ground[1]),
		GiantWalk = color(biome.Walk),
		GiantRoad = color(biome.Asphalt[1]),
		GiantPad = color(biome.Plaza[2]),
	}
	local models: { Horizon.Piece } = {}
	local limit = AtmosphereConfig.OuterCity.DetailNear[tier.Name]
	local halfX, halfZ = layout.Size[1] / 2, layout.Size[2] / 2
	local heights: { [string]: number } = {}
	local detailed: { [Horizon.ExteriorDetail]: boolean } = {}
	local function placePart(piece: Horizon.Piece, accent: Color3?)
		local part: BasePart = if piece.Wedge then Instance.new("WedgePart") else Instance.new("Part")
		part.Name = piece.Kind
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		local base = accent or (if piece.Color then color(piece.Color) else outer[piece.Kind])
		if base then
			part.Color = base
		else
			part.Color = near:Lerp(far, piece.Tone)
		end
		part.Size = Vector3.new(piece.SX, piece.SY, piece.SZ)
		part.CFrame = CFrame.new(piece.X, piece.Y, piece.Z) * CFrame.Angles(0, math.rad(piece.Rotation), 0)
		part.Parent = root
	end
	local started = os.clock()
	for _, piece in pieces do
		if map.Biome.GardenCoast and os.clock() - started > BATCH then
			task.wait()
			if root.Parent == nil then
				return -- qualidade trocada durante a montagem
			end
			started = os.clock()
		end
		local mark = piece.Detail
		if mark then
			if detailed[mark] == nil then
				detailed[mark] = detailModel(root, piece, mark)
			end
			if detailed[mark] then
				continue
			end
		end
		local name = piece.Template
		if name == nil then
			placePart(piece)
			continue
		end
		local distance = math.max(math.abs(piece.X) - halfX, math.abs(piece.Z) - halfZ)
		local template = (Templates :: any)[name]
		if piece.Kind ~= "Giant" and distance <= limit then
			table.insert(models, piece)
		elseif template then
			if heights[name] == nil then
				local h = 1
				for _, box in template.Boxes do
					h = math.max(h, box.Pos[2] + box.Size[2] * 0.5)
				end
				heights[name] = h
			end
			local wall, roof = Horizon.simpleFacade(piece, template.Footprint, heights[name])
			local palette = map.Palette
			local variant = piece.Variant or 0
			local tint = math.clamp(distance / AtmosphereConfig.OuterCity.Reach, 0.18, 0.7)
			placePart(wall, Builder.color(palette, "Wall", variant):Lerp(near, tint))
			placePart(roof, Builder.color(palette, "Roof", variant):Lerp(near, tint))
		end
	end
	if #models > 0 then
		task.spawn(placeModels, root, models, map.Palette)
	end
end

function HorizonClient.init()
	QualityTier.onChanged(function()
		pending += 1
		local mine = pending
		task.wait(AtmosphereConfig.Rebuild)
		if mine == pending and CityClient.isReady() then
			apply()
		end
	end)
	task.spawn(function()
		while not CityClient.isReady() or CityClient.layout() == nil do
			task.wait(0.5)
		end
		task.wait(1) -- o servidor aplica o clima do mapa (Atmosphere) antes; a névoa do tier vem por cima
		apply()
	end)
end

return HorizonClient
