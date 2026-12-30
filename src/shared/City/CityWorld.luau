--!strict
-- Monta a cidade no CLIENTE a partir do layout (Logic/CityGen), que é o mesmo em todo mundo pela semente.
-- Nada disso é replicado: o servidor só guarda dados (Logic/CityState). Chão, costa e decoração saem do
-- CityTerrain; cada construção vira um Model com o BuildingId = índice da Placement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityGen = require(Shared.Logic.CityGen)
local CityTerrain = require(Shared.Logic.CityTerrain)
local MapEdits = require(Shared.Logic.MapEdits)
local SafePlaza = require(Shared.Logic.SafePlaza)
local StreetMesh = require(Shared.Logic.StreetMesh)
local TerrainMesh = require(Shared.Logic.TerrainMesh)
local RoadGeometry = require(Shared.Logic.RoadGeometry)
local Rng = require(Shared.Logic.Rng)
local Templates = require(Shared.Buildings.Templates)
local ContainerYard = require(Shared.Logic.ContainerYard)
local ContainerYardConfig = require(Shared.Config.ContainerYardConfig)
local CityConfig = require(Shared.Config.CityConfig)
local CityPlans = require(Shared.Config.CityPlans)
local DistrictConfig = require(Shared.Config.DistrictConfig)
local MachineFxConfig = require(Shared.Config.MachineFxConfig)
local MapConfig = require(Shared.Config.MapConfig)
local MapEditsData = require(Shared.Config.MapEditsData) :: { MapEdits.Edit }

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
-- shouldYield: cede o frame entre as fases da geração (o resultado sai igual)
-- Aplica as edições do Studio (Config/MapEditsData) antes dos ids: servidor e cliente veem a mesma lista.
-- raw (plugin City Preview): sem as edições, para comparar com o que o usuário mexeu.
function CityWorld.layout(map: MapInfo, mapScale: number, shouldYield: boolean?, raw: boolean?): CityGen.Layout
	local layout = CityGen.generate(
		CityPlans[map.Id],
		DistrictConfig[map.Style],
		Templates,
		Rng.new(map.Seed),
		CityConfig,
		mapScale,
		if shouldYield then CityWorld.pause else nil
	)
	if not raw then
		local _, missing = MapEdits.apply(layout.Placements, MapEditsData)
		if missing > 0 then
			warn(string.format("[MapEdits] %d edições sem construção (o gerador mudou?): ignoradas", missing))
		end
	end
	if layout.SafeZone then
		local kept = {}
		for _, p in layout.Placements do
			if not SafePlaza.overlaps(layout.SafeZone, p.X, p.Z, p.Rotation, Templates[p.Template].Footprint) then
				table.insert(kept, p)
			end
		end
		layout.Placements = kept
	end
	return layout
end

-- Cede o frame se já passou pauseBudget s desde o último (a montagem não trava a tela nem estoura o timeout).
-- O CityClient aumenta enquanto a tela de carregamento está na frente.
CityWorld.pauseBudget = 0.008
local lastPause = os.clock()
function CityWorld.pause()
	if os.clock() - lastPause >= CityWorld.pauseBudget then
		task.wait()
		lastPause = os.clock()
	end
end

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Praça segura: limite visual e um único ponto de referência no centro.
local function drawSafeZone(layout: CityGen.Layout, parent: Instance)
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
	local path = Color3.fromRGB(238, 232, 222)
	-- Máquina Climática no centro (SkillAssets.ClimateMachine: pivô na base, peças sem colisão no próprio rbxmx);
	-- sem as malhas carregadas, fica o monumento de vento antigo
	local machine = Builder.prefab("ClimateMachine")
	if machine then
		local model = machine:Clone()
		model:ScaleTo(model:GetScale() * MachineFxConfig.Height / model:GetExtentsSize().Y)
		model:PivotTo(CFrame.new(x, y, z))
		model:AddTag(MachineFxConfig.Tag) -- o cliente anima (client/City/MachineFx)
		model.Parent = folder
	else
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
	end
end

local function visual(part: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

local function drawAvenues(map: MapInfo, layout: CityGen.Layout, ground: Folder)
	if not layout.SmoothAvenues then
		return
	end
	local style = CityConfig.AvenueArt
	local overlays = Instance.new("Folder")
	overlays.Name = "AvenueFinish"
	overlays.Parent = ground
	local base = CityConfig.Heights.Walk + style.BaseLift
	local surface = base + style.SurfaceLift
	for _, strip in RoadGeometry.finish(layout, CityConfig) do
		local curb, line = strip.Name == "Curb", strip.Name == "TwoWayDivider"
		local top = if curb then base elseif line then surface + style.SurfaceLift else surface
		local thickness = if line then style.Thickness else top
		local y = top - thickness / 2
		local start = Vector3.new(strip.A[1], y, strip.A[2])
		local goal = Vector3.new(strip.B[1], y, strip.B[2])
		local part = Instance.new("Part")
		part.Name = strip.Name
		part.Anchored = true
		visual(part)
		Builder.studify(part, true)
		part.Color = rgb(if curb then map.Biome.Walk elseif line then map.Biome.RoadLine else map.Biome.Road[1])
		if strip.Name == "AvenueJoin" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(thickness, strip.Width, strip.Width)
			part.CFrame = CFrame.new(start) * CFrame.Angles(0, 0, math.pi / 2)
		else
			part.Size = Vector3.new(strip.Width, thickness, (goal - start).Magnitude)
			part.CFrame = CFrame.lookAt((start + goal) / 2, goal)
		end
		part.Parent = overlays
	end
end

-- Chão único (BakedMap.Terrain, Logic/TerrainMesh): as placas de chão cobertas pela malha ficam invisíveis, mas continuam
-- no mundo como colisão. Devolve quantas escondeu.
function CityWorld.hideUnderTerrain(ground: Instance): number
	local hidden = 0
	for _, part in ground:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local r, s = part.CFrame, part.Size
		local hx = (math.abs(r.RightVector.X) * s.X + math.abs(r.UpVector.X) * s.Y + math.abs(r.LookVector.X) * s.Z) / 2
		local hz = (math.abs(r.RightVector.Z) * s.X + math.abs(r.UpVector.Z) * s.Y + math.abs(r.LookVector.Z) * s.Z) / 2
		if TerrainMesh.isCovered(part.Name, r.X - hx, r.X + hx, r.Z - hz, r.Z + hz) then
			part.Transparency = 1
			part.CastShadow = false
			hidden += 1
		end
	end
	return hidden
end

-- singleStreets: as ruas vêm das malhas únicas (Workspace.BakedMap.Streets, Logic/StreetMesh): não gera Road, Walk, Line,
-- Asphalt, Runway nem AvenueFinish. Sem isso (nil/false) sai exatamente como antes.
function CityWorld.terrain(
	map: MapInfo,
	layout: CityGen.Layout,
	parent: Instance,
	shouldYield: boolean,
	singleStreets: boolean?
)
	local pockets = CityPlans[map.Id].PocketTerrain
	local terrain = CityTerrain.generate(
		layout.Grid,
		map.Biome,
		Rng.new(map.Seed + 77),
		CityConfig,
		Templates,
		if shouldYield then CityWorld.pause else nil,
		if pockets then pockets[layout.Grid.Width] else nil,
		singleStreets
	)
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = parent
	drawSafeZone(layout, ground)
	if not singleStreets then
		drawAvenues(map, layout, ground)
	end
	for index, data in terrain.Slabs do
		if singleStreets and StreetMesh.isStreetSlab(data.Name) then
			continue
		end
		local yaw = data.WedgeYaw
		local part: BasePart = if yaw then Instance.new("WedgePart") else Instance.new("Part")
		part.Name = data.Name
		part.Anchored = true
		local x, y, z = data.Size[1], data.Size[2], data.Size[3]
		if data.Roll then
			x, y = y, x
		elseif yaw and yaw % 180 ~= 0 then
			x, z = z, x
		end
		part.Size = Vector3.new(x, y, z)
		part.CFrame = CFrame.new(data.Pos[1], data.Pos[2], data.Pos[3])
		if yaw then
			part.CFrame *= CFrame.Angles(0, math.rad(yaw), math.rad(data.Roll or 0))
		end
		part.Color = rgb(data.Color)
		if data.Ghost then
			visual(part)
		end
		if yaw or data.Name == "Bay" then
			part.Material = Enum.Material.SmoothPlastic
			part.CastShadow = false
			part.CanTouch = false
		elseif data.Invisible then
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
		elseif data.Name == "Quay" then
			Builder.studify(part, true)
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
			part.CanTouch = false
		elseif data.Name == "Mountain" or data.Name == "Islet" or data.Name == "Meadow" then
			Builder.studify(part)
			part.CanQuery = false
			if data.Ghost or (map.Biome.Border == "Valley" and (data.Name == "Mountain" or data.Name == "Meadow")) then
				part.CanCollide = false
				part.CanTouch = false
				part.CastShadow = false
			end
		else
			Builder.studify(part)
			-- placa plana (rua, calçada, faixa, lote, base): sombra dela não aparece e custava 65% dos triângulos
			part.CastShadow = false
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
			CityWorld.pause()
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
		if SafePlaza.overlaps(layout.SafeZone, item.X, item.Z, item.Rotation, Templates[item.Template].Footprint) then
			continue
		end
		local cframe = CFrame.new(item.X, item.Y, item.Z) * CFrame.Angles(0, math.rad(item.Rotation), 0)
		local model = Builder.build(Templates[item.Template], map.Palette, item.Variant, cframe)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				if map.Biome.Border == "Valley" then
					part.CanCollide = false
					part.CanTouch = false
					part.CastShadow = false
				end
				part.CanQuery = false -- decoração não é comível nem bloqueia a mordida
			end
		end
		model.Parent = decor
	end
end

-- Pátio de contêineres no lugar do desenho de alguns galpões e tanques (Config/ContainerYardConfig): mesma
-- pegada, só visual. O hash usa a posição e uma semente própria, sem tocar no RNG do layout.
-- galpão -> "Yard" (pátio forçado) ou "Small" (pilha baixa): fileiras de 4+ galpões em linha (markYards)
local forcedYards: { [any]: string } = {}

-- contêineres do pátio com porta, barras e costelas (o cliente desliga no gráfico Low: ficam lisos)
CityWorld.detailedYards = true

-- Chamar depois de gerar o layout: acha as fileiras de galpões iguais lado a lado e marca quais viram pátio.
function CityWorld.markYards(placements: { CityGen.Placement })
	forcedYards = {}
	local footprint = Templates.Warehouse.Footprint
	local items = {}
	for index, p in placements do
		if p.Template == "Warehouse" then
			local w, d = footprint[1], footprint[2]
			if math.round(p.Rotation / 90) % 2 == 1 then
				w, d = d, w
			end
			table.insert(items, { Index = index, X = p.X, Z = p.Z, W = w, D = d })
		end
	end
	for index, mode in ContainerYard.plan(ContainerYardConfig, items) do
		forcedYards[placements[index]] = mode
	end
end

-- Pátio de contêineres no lugar do desenho de alguns galpões e tanques (Config/ContainerYardConfig): mesma
-- pegada, só visual. O hash usa a posição e uma semente própria, sem tocar no RNG do layout.
-- O prédio continua existindo (vida, barra, engolir): nas pontas de fileira fica uma pilha baixa, nunca vazio.
local function yardTemplate(template: any, placement: CityGen.Placement): any?
	local forced = forcedYards[placement]
	if forced == nil and not ContainerYard.shouldSwap(ContainerYardConfig, template.Name, placement.X, placement.Z) then
		return nil
	end
	local footprint = template.Footprint
	local slots = if forced == "Small"
		then ContainerYard.small(ContainerYardConfig, placement.X, placement.Z)
		else ContainerYard.layout(ContainerYardConfig, placement.X, placement.Z, footprint[1], footprint[2])
	local boxes = {}
	for _, slot in slots do
		for _, piece in ContainerYard.parts(ContainerYardConfig, slot, CityWorld.detailedYards) do
			table.insert(boxes, piece)
		end
	end
	if #boxes == 0 then
		return nil
	end
	return { Name = "ContainerYard", Tier = template.Tier, Footprint = footprint, Boxes = boxes }
end

-- Espaço ocupado pelo pátio de contêineres (menor e maior canto, no espaço da construção); nil = não vira pátio.
function CityWorld.yardBounds(placement: CityGen.Placement): (Vector3?, Vector3?)
	local yard = yardTemplate(Templates[placement.Template], placement)
	if yard == nil then
		return nil, nil
	end
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, box in yard.Boxes do
		local center = Vector3.new(box.Pos[1], box.Pos[2], box.Pos[3])
		local half = Vector3.new(box.Size[1], box.Size[2], box.Size[3]) / 2
		low, high = low:Min(center - half), high:Max(center + half)
	end
	return low, high
end

-- Uma construção (sem pai). Atributos: BuildingId, Tier, Template. split = peças separadas (Builder.build).
function CityWorld.building(map: MapInfo, placement: CityGen.Placement, id: number, split: boolean?): Model
	local template = Templates[placement.Template]
	local cframe = CFrame.new(placement.X, placement.Y, placement.Z) * CFrame.Angles(0, math.rad(placement.Rotation), 0)
	local model =
		Builder.build(yardTemplate(template, placement) or template, map.Palette, placement.Variant, cframe, split)
	model.Name = template.Name
	model:SetAttribute("BuildingId", id)
	model:SetAttribute("Tier", template.Tier)
	model:SetAttribute("Template", placement.Template)
	return model
end

-- Cores desta construção (os pedaços dela, quando cai).
function CityWorld.tints(map: MapInfo, placement: CityGen.Placement): { Wall: Color3, Roof: Color3, Glass: Color3? }?
	return Builder.tints(Templates[placement.Template], map.Palette, placement.Variant)
end

-- Esta construção em `count` pedaços com a forma e a cor das partes dela.
function CityWorld.shards(map: MapInfo, placement: CityGen.Placement, count: number): { Builder.Shard }
	local template = Templates[placement.Template]
	return Builder.shards(yardTemplate(template, placement) or template, map.Palette, placement.Variant, count)
end

return CityWorld
