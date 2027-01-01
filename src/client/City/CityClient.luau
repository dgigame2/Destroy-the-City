--!strict
-- Cidade da partida no CLIENTE. Monta tudo localmente pela semente (CityWorld): nada de construção é
-- replicado. Recebe só dados do servidor:
--   * CitySnapshot (entrada / reconexão / lote perdido): quem já caiu e a vida das danificadas;
--   * CityDelta (lote a cada 0,1 s): id + 1 byte de vida. Seq fora de ordem -> pede o snapshot de novo.
-- O personagem fica ancorado (só aqui no cliente) até a cidade existir, para não cair no vazio.
-- Destruída: WreckPresenter anima e troca pelo destroço (o mesmo em todo cliente, semente = id).
-- Visibilidade por distância: LodManager (chunks, Tier do client/City/QualityTier).

local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FarmSpot = require(Shared.Logic.FarmSpot)
local Tornado = require(Shared.Logic.Tornado)
local Tutorial = require(Shared.Logic.Tutorial)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Pvp = require(Shared.Logic.Pvp)
local SpatialGrid = require(Shared.Logic.SpatialGrid)
local StarterCluster = require(Shared.Logic.StarterCluster)
local CityState = require(Shared.Logic.CityState)
local CityGen = require(Shared.Logic.CityGen)
local Protocol = require(Shared.Logic.Protocol)
local MatchCity = require(Shared.Logic.MatchCity)
local StreetMesh = require(Shared.Logic.StreetMesh)
local TerrainMesh = require(Shared.Logic.TerrainMesh)
local MatchConfig = require(Shared.Config.MatchConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local CityConfig = require(Shared.Config.CityConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local QualityConfig = require(Shared.Config.QualityConfig)
local FacadeConfig = require(Shared.Config.FacadeConfig)
local SlimTowerConfig = require(Shared.Config.SlimTowerConfig)
local FacadeLayout = require(Shared.Logic.FacadeLayout)
local ModelCatalog = require(Shared.Config.ModelCatalog)
local Templates = require(Shared.Buildings.Templates)
local CityWorld = require(Shared.City.CityWorld)
local Builder = require(Shared.City.Builder)
local Remotes = require(Shared.Remotes)

local AreaFill = require(script.Parent.AreaFill)
local LodManager = require(script.Parent.LodManager)
local LodMeshes = require(script.Parent.LodMeshes)
local MergedModels = require(script.Parent.MergedModels)
local QualityTier = require(script.Parent.QualityTier)
local NoDebrisZones = require(script.Parent.NoDebrisZones)
local BlackHoleTargets = require(script.Parent.BlackHoleTargets)
local WreckPresenter = require(script.Parent.WreckPresenter)

local CityClient = {}

local localPlayer = Players.LocalPlayer
local L = MatchConfig.HpLevels

local state: CityState.State? = nil
local placements: { any } = {}
local infos: { MatchCity.Info } = {}
local tutorialGrid: SpatialGrid.Grid? = nil
local cityMap: CityWorld.MapInfo? = nil -- guardado no build() para remontar o que regenera
local cityLayout: any = nil -- grade da cidade (ruas/calçadas) para as pessoas andarem
local lastSeq = -1
local ready = false -- já dá para andar: chão, vizinhança do jogador e estado do servidor prontos
local entered = false -- a tela de carregamento saiu: personagem solto, escudo e tutorial começam
local pending: { Protocol.Delta } = {}
local resyncing = false
local buildingsFolder: Folder? = nil
local targetGroup: Model? = nil -- construções com brilho agora (filho de buildingsFolder)
local destroyedListeners: { (number, Vector3) -> () } = {}
local damagedListeners: { (number, MatchCity.Info, number, number) -> () } = {}

function CityClient.onDestroyed(callback: (number, Vector3) -> ())
	table.insert(destroyedListeners, callback)
end

-- Levou dano e continua de pé: (id, dados, altura do chão, vida que sobrou).
function CityClient.onDamaged(callback: (number, MatchCity.Info, number, number) -> ())
	table.insert(damagedListeners, callback)
end

function CityClient.state(): CityState.State?
	return state
end

-- Layout da cidade (Grid, Size, SafeZone); nil até montar.
function CityClient.layout(): any
	return cityLayout
end

function CityClient.isReady(): boolean
	return ready
end

function CityClient.hasEntered(): boolean
	return entered
end

-- Conversa com a tela de carregamento (src/first) por atributos do jogador, só neste cliente:
-- LoadProgress 0..1 e CanSkip saem daqui; SkipLoading vem de lá; Entered = saia da frente.
local function progress(value: number)
	localPlayer:SetAttribute("LoadProgress", value)
end

local function enter()
	if entered then
		return
	end
	entered = true
	CityWorld.pauseBudget = QualityConfig.BuildBudget
	localPlayer:SetAttribute("Entered", true)
	Remotes.event(Remotes.Names.Events.Loaded):FireServer(UserInputService.PreferredInput.Name) -- aparelho: só métrica
end

-- Onde fica a construção (para efeitos): centro no chão, altura e footprint (studs). nil = id inválido.
function CityClient.site(id: number): (Vector3?, number, number, number)
	local info, placement = infos[id], placements[id]
	if info == nil or placement == nil then
		return nil, 0, 0, 0
	end
	local b = info.Box
	return Vector3.new((b[1] + b[3]) / 2, placement.Y, (b[2] + b[4]) / 2), info.Height, b[3] - b[1], b[4] - b[2]
end

local function breakable(id: number, level: number, form: number): boolean
	return FarmSpot.breakable(
		MatchConfig.Resistance,
		TutorialConfig.Spawn,
		infos[id],
		placements[id].Template,
		level,
		form
	)
end

-- Construções que se quebram até o fim do tutorial.
local function earlyGrid(): SpatialGrid.Grid
	local grid = tutorialGrid
	if grid then
		return grid
	end
	grid = SpatialGrid.new(MatchConfig.GridCell)
	local maxLevel = TutorialConfig.RevealLevel
	local maxForm = Tornado.form(TornadoConfig :: Tornado.Config, maxLevel)
	for id, info in infos do
		if breakable(id, maxLevel, maxForm) then
			local b = info.Box
			SpatialGrid.insert(grid, id, b[1], b[2], b[3], b[4])
		end
	end
	tutorialGrid = grid
	return grid
end

local function side(id: number): number
	local b = infos[id].Box
	return math.max(b[3] - b[1], b[4] - b[2])
end

-- Tudo que o nível quebra na cidade (refeito só quando o nível muda).
local gridLevel = 0
local gridNow: SpatialGrid.Grid? = nil
function CityClient.levelGrid(level: number): SpatialGrid.Grid
	local grid = gridNow
	if grid and gridLevel == level then
		return grid
	end
	grid = SpatialGrid.new(MatchConfig.GridCell)
	local form = Tornado.form(TornadoConfig :: Tornado.Config, level)
	for id, info in infos do
		if breakable(id, level, form) then
			local b = info.Box
			SpatialGrid.insert(grid :: SpatialGrid.Grid, id, b[1], b[2], b[3], b[4])
		end
	end
	if ready then -- cidade ainda carregando: grade vazia, refaz depois
		gridNow, gridLevel = grid, level
	end
	return grid :: SpatialGrid.Grid
end

-- Próxima parada até um destino longe: a construção viva mais perto, a até `reach` studs, que fica no caminho.
function CityClient.step(
	x: number,
	z: number,
	goal: Vector3,
	level: number,
	reach: number
): (Vector3?, number?, number?)
	local s = state
	if not ready or s == nil then
		return nil, nil, nil
	end
	for _, id in SpatialGrid.queryCircle(CityClient.levelGrid(level), x, z, reach) do
		local p = placements[id]
		if not s.Dead[id] and Tutorial.forward(x, z, p.X, p.Z, goal.X, goal.Z) then
			return Vector3.new(p.X, p.Y, p.Z), infos[id].Height, side(id)
		end
	end
	return nil, nil, nil
end

-- Alvo da seta de quem está parado: a construção viva mais perto que o nível quebra, primeiro as que aparecem na tela
-- (`seen`) e, entre elas, as que ficam no caminho de `goal`.
function CityClient.idleTarget(
	x: number,
	z: number,
	level: number,
	reach: number,
	goal: Vector3?,
	seen: (Vector3) -> boolean
): (Vector3?, number?)
	local s = state
	if not ready or s == nil then
		return nil, nil
	end
	local best: number?, bestRank = nil, math.huge
	for _, id in SpatialGrid.queryCircle(CityClient.levelGrid(level), x, z, reach) do
		if not s.Dead[id] then
			local p, height = placements[id], infos[id].Height
			local rank = if seen(Vector3.new(p.X, p.Y + height, p.Z)) then 0 else 2
			if goal and not Tutorial.forward(x, z, p.X, p.Z, goal.X, goal.Z) then
				rank += 1
			end
			if rank < bestRank then
				best, bestRank = id, rank
			end
		end
	end
	if best == nil then
		return nil, nil
	end
	local p = placements[best]
	return Vector3.new(p.X, p.Y, p.Z), infos[best].Height
end

-- Retângulo {minX, minZ, maxX, maxZ} em volta das construções vivas que o nível quebra perto do ponto; nil = nenhuma.
function CityClient.area(x: number, z: number, level: number, radius: number): { number }?
	local s = state
	if not ready or s == nil then
		return nil
	end
	local rect: { number }? = nil
	for _, id in SpatialGrid.queryCircle(CityClient.levelGrid(level), x, z, radius) do
		if not s.Dead[id] then
			local b = infos[id].Box
			local r = rect or { b[1], b[2], b[3], b[4] }
			rect = {
				math.min(r[1], b[1]),
				math.min(r[2], b[2]),
				math.max(r[3], b[3]),
				math.max(r[4], b[4]),
			}
		end
	end
	return rect
end

-- Cercas, placas, plantas, veículos...: tudo que dá XP e não é construção. O nível é conferido na hora de acender.
local propGrid: SpatialGrid.Grid? = nil
local function props(): SpatialGrid.Grid
	local grid = propGrid
	if grid then
		return grid
	end
	grid = SpatialGrid.new(MatchConfig.GridCell)
	for id, info in infos do
		if info.Xp > 0 and not StarterCluster.structure(info, placements[id].Template, TutorialConfig.Spawn) then
			local b = info.Box
			SpatialGrid.insert(grid :: SpatialGrid.Grid, id, b[1], b[2], b[3], b[4])
		end
	end
	propGrid = grid
	return grid :: SpatialGrid.Grid
end

-- Construção ou objeto pequeno (cerca, árvore, carro...) vivo mais perto que o nível quebra, até `radius` studs da borda dele.
-- structures = só construções (a mira da skill não perde o golpe numa cerca).
local function nearestId(x: number, z: number, level: number, radius: number, structures: boolean?): number?
	local s = state
	if not ready or s == nil then
		return nil
	end
	local form = Tornado.form(TornadoConfig :: Tornado.Config, level)
	local best: number?, bestD2 = nil, math.huge
	for _, grid in if structures then { CityClient.levelGrid(level) } else { CityClient.levelGrid(level), props() } do
		for _, id in SpatialGrid.queryCircle(grid, x, z, radius) do
			if not s.Dead[id] and FarmSpot.breaks(MatchConfig.Resistance, infos[id], level, form) then
				local b = infos[id].Box
				local dx, dz = math.max(b[1] - x, 0, x - b[3]), math.max(b[2] - z, 0, z - b[4])
				if dx * dx + dz * dz < bestD2 then
					best, bestD2 = id, dx * dx + dz * dz
				end
				break -- a lista vem do mais perto para o mais longe
			end
		end
	end
	return best
end

-- Alvo da seta do tutorial (Tutorial.guidePick): casa até GuideRadius, senão a construção mais perto; longe (FarRadius)
-- só se não houver nada em volta (SAFE ZONE).
-- Devolve a base, a altura (a seta fica em cima do telhado), o maior lado (studs) e o modelo (contorno).
function CityClient.guideBuilding(x: number, z: number, level: number): (Vector3?, number?, number?, Model?)
	local s = state
	if not s then
		return nil, nil, nil, nil
	end
	local cue = TutorialConfig.TargetCue
	local grid = CityClient.levelGrid(level)
	local function standing(radius: number): { number }
		local ids = {}
		for _, id in SpatialGrid.queryCircle(grid, x, z, radius) do
			local model = LodManager.model(id)
			if not s.Dead[id] and model and model.Parent then
				table.insert(ids, id)
			end
		end
		return ids
	end
	local list = {}
	local ids = standing(cue.GuideRadius)
	for i, id in ids do
		local b = infos[id].Box
		local dx, dz = math.max(b[1] - x, 0, x - b[3]), math.max(b[2] - z, 0, z - b[4])
		list[i] = {
			House = Tutorial.isHouse(placements[id].Template, cue.NotHouse),
			Dist = math.sqrt(dx * dx + dz * dz),
		}
	end
	local pick = Tutorial.guidePick(list, Tornado.radius(TornadoConfig :: Tornado.Config, level))
	local best = if pick then ids[pick] else standing(cue.FarRadius)[1]
	if best == nil then
		return nil, nil, nil, nil
	end
	local p = placements[best]
	return Vector3.new(p.X, p.Y, p.Z), infos[best].Height, side(best), LodManager.model(best)
end

-- Centro da construção viva mais perto que o nível quebra: a mira da skill no celular e no AUTO SKILL. nil = nenhuma.
function CityClient.nearestBuilding(x: number, z: number, level: number): Vector3?
	local cue = TutorialConfig.TargetCue
	local id = nearestId(x, z, level, cue.GuideRadius, true) or nearestId(x, z, level, cue.FarRadius, true)
	if id == nil then
		return nil
	end
	local b = infos[id].Box
	return Vector3.new((b[1] + b[3]) / 2, placements[id].Y, (b[2] + b[4]) / 2)
end

function CityClient.nearestTarget(x: number, z: number, level: number): (Vector3?, number?, number?)
	local cue = TutorialConfig.TargetCue
	local id = nearestId(x, z, level, cue.GuideRadius) or nearestId(x, z, level, cue.FarRadius)
	if id == nil then
		return nil, nil, nil
	end
	local p = placements[id]
	return Vector3.new(p.X, p.Y, p.Z), infos[id].Height, side(id)
end

-- Junta num Model só tudo que está vivo, montado e o nível já quebra (um Highlight nele acende todos).
-- grid = onde procurar construções (nil = as do tutorial); radius negativo devolve tudo ao lugar.
-- Devolve também quantas construções e quantos objetos pequenos são. skip = modelo que fica de fora (o alvo do guia tem contorno próprio e mantém a cor natural).
function CityClient.groupTargets(
	grid: SpatialGrid.Grid?,
	x: number,
	z: number,
	radius: number,
	level: number,
	skip: Instance?
): (Model?, number, number)
	local s, folder = state, buildingsFolder
	if not ready or s == nil or folder == nil then
		return nil, 0, 0
	end
	local group = targetGroup
	if group == nil then
		local made = Instance.new("Model")
		made.Name = "Targets"
		made.Parent = folder
		group, targetGroup = made, made
	end
	assert(group, "Targets")
	local form = Tornado.form(TornadoConfig :: Tornado.Config, level)
	local wanted: { [Instance]: boolean } = {}
	local count = 0
	for _, id in SpatialGrid.queryCircle(grid or earlyGrid(), x, z, radius) do
		if not s.Dead[id] and breakable(id, level, form) then
			local model = LodManager.model(id)
			if model and model.Parent and model ~= skip then
				wanted[model] = true
				count += 1
			end
		end
	end
	local small = 0
	for _, id in SpatialGrid.queryCircle(props(), x, z, math.min(radius, TutorialConfig.TargetCue.PropRadius)) do
		if not s.Dead[id] and FarmSpot.breaks(MatchConfig.Resistance, infos[id], level, form) then
			local model = LodManager.model(id)
			if model and model.Parent then
				wanted[model] = true
				small += 1
			end
		end
	end
	for _, model in group:GetChildren() do
		if not wanted[model] then
			model.Parent = folder
		end
	end
	for model in wanted do
		if model.Parent ~= group then
			model.Parent = group
		end
	end
	return group, count, small
end

-- Todas as construções e objetos (o PULL de qualquer jogador, de qualquer nível).
local everyGrid: SpatialGrid.Grid? = nil
local function allGrid(): SpatialGrid.Grid
	local grid = everyGrid
	if grid then
		return grid
	end
	grid = SpatialGrid.new(MatchConfig.GridCell)
	for id, info in infos do
		local b = info.Box
		SpatialGrid.insert(grid :: SpatialGrid.Grid, id, b[1], b[2], b[3], b[4])
	end
	everyGrid = grid
	return grid :: SpatialGrid.Grid
end

-- Construções vivas do cone que um tornado deste nível quebra, as mais perto primeiro.
local function ahead(
	x: number,
	z: number,
	level: number,
	dx: number,
	dz: number,
	reach: number,
	minDot: number,
	limit: number
): { number }
	local s = state
	local ids: { number } = {}
	if not ready or s == nil then
		return ids
	end
	local form = Tornado.form(TornadoConfig :: Tornado.Config, level)
	for _, id in SpatialGrid.queryCircle(allGrid(), x, z, reach) do
		local info = infos[id]
		if
			not s.Dead[id]
			and FarmSpot.breaks(MatchConfig.Resistance, info, level, form)
			and Pvp.coneBox(x, z, dx, dz, reach, minDot, info.Box)
		then
			table.insert(ids, id)
			if #ids >= limit then
				break
			end
		end
	end
	return ids
end

-- Há algo para a skill do objeto acertar nesta mira? (dica do G)
function CityClient.anyAhead(at: Vector3, level: number, dir: Vector3, reach: number, minDot: number): boolean
	return #ahead(at.X, at.Z, level, dir.X, dir.Z, reach, minDot, 1) > 0
end

-- PULL de um tornado: pedaços das construções do círculo (as que o nível dele quebra) voam para ele e o que cair agora é arrastado (WreckPresenter.pull).
function CityClient.pullDebris(root: BasePart, level: number, reach: number)
	local x, z = root.Position.X, root.Position.Z
	local sources = {}
	for _, id in ahead(x, z, level, 1, 0, reach, -1, PvpConfig.PullDebris.Targets) do
		local b = infos[id].Box
		table.insert(sources, {
			From = Vector3.new(math.clamp(x, b[1], b[3]), placements[id].Y + 1, math.clamp(z, b[2], b[4])),
			Height = infos[id].Height,
			Model = LodManager.model(id),
			Template = placements[id].Template,
		})
	end
	WreckPresenter.pull(root, reach, sources)
end

export type Farm = { Region: string, Ids: { number }, Goal: number }

-- Local recomendado para o nível (Logic/FarmSpot, a mesma conta do nascimento no servidor). regionAt = RegionClient.at.
-- Varre a cidade: chamar só quando o nível mudar.
function CityClient.farm(level: number, regionAt: (number, number) -> string?): Farm?
	local region, target, ids = FarmSpot.recommend(
		MatchConfig.Resistance,
		TutorialConfig.Spawn,
		TutorialConfig.Farm,
		infos,
		placements,
		regionAt,
		level,
		Tornado.form(TornadoConfig :: Tornado.Config, level)
	)
	if region == nil or target == nil then
		return nil
	end
	return { Region = region, Ids = ids, Goal = target }
end

-- Construção de pé do local recomendado (caiu: escolhe outra na hora); nil = caíram todas.
function CityClient.farmGoal(farm: Farm): (Vector3?, number?, number?)
	local s = state
	if s == nil then
		return nil, nil, nil
	end
	if s.Dead[farm.Goal] then
		local id = FarmSpot.goal(TutorialConfig.Farm, farm.Ids, placements, s.Dead)
		if id == nil then
			return nil, nil, nil
		end
		farm.Goal = id
	end
	local p = placements[farm.Goal]
	return Vector3.new(p.X, p.Y, p.Z), infos[farm.Goal].Height, side(farm.Goal)
end

function CityClient.buildings(): Folder?
	return buildingsFolder
end

-- Caixa de longe (LOD Far): o footprint e a altura da construção, na cor de parede da paleta (o modelo
-- nem está montado). Props baixos, de rua, de lazer e veículos não ganham caixa: de longe só somem.
local IMPOSTOR_MIN_HEIGHT = 4
local NO_IMPOSTOR = { Street = true, Vehicle = true, Leisure = true }

-- Fachada de longe: cada textura é desenhada à parte (13 mil custavam ~15% de FPS no Galaxy A06 simulado).
-- Em todo tier só ficam montados os lados virados para a câmera (os de trás nem apareceriam: sem mudança visual).
-- Degradê por distância (QualityConfig.FacadeFull/Fade/Simple): fachada completa -> janelas simples (xadrez, 1 parede) ->
-- parede lisa. Cada troca é um fade de FacadeFade studs (Transparency das texturas e da caixa), sem pop.
-- High: FacadeFull = math.huge, então fica sempre completa.
local FACADE_REFRESH = 0.25 -- segundos entre conferências da câmera
local FACADE_PER_FRAME = 400 -- caixas conferidas por frame (a passada inteira de uma vez dava pico de ~20 ms)
local FACADE_EPS = 0.03 -- mudança de Transparency menor que isso não é escrita

type FacadeRec = {
	facade: { Texture }, -- atlas desenhado do modelo (4 lados + teto)
	windows: { Texture }?, -- xadrez de janelas/telhado, criado só quando a caixa entra na faixa simples
	window: Color3,
}
local facadeRecs: { [BasePart]: FacadeRec } = setmetatable({}, { __mode = "k" }) :: any
-- câmera/nível da última passada: parado não refaz (a passada custava ~7 frames de trabalho a cada 0,25 s)
local FACADE_MOVE = 6 -- studs que a câmera precisa andar para refazer
local FACADE_TURN = 0.995 -- cosseno do giro da câmera (~6°) para refazer
local facadeDirty = true -- caixa nova entrou: refaz mesmo parado
local lastFacadeCam: CFrame? = nil
local lastFacadeTier = ""
local FACADE_FACES =
	{ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top }

-- liga/desliga as texturas da lista (só as faces viradas para a câmera) e aplica a transparência
local function applyLayer(
	list: { Texture },
	box: BasePart,
	toCam: Vector3,
	half: Vector3,
	visible: boolean,
	tr: number,
	only: Texture?
)
	for _, t in list do
		local n = Vector3.FromNormalId(t.Face)
		local show = visible
			and (only == nil or t == only)
			and toCam:Dot(n) > half:Dot(Vector3.new(math.abs(n.X), math.abs(n.Y), math.abs(n.Z)))
		local parent = if show then box else nil
		if t.Parent ~= parent then
			t.Parent = parent
		end
		if show and math.abs(t.Transparency - tr) > FACADE_EPS then
			t.Transparency = tr
		end
	end
end

local function makeWindows(rec: FacadeRec): { Texture }
	local art = QualityConfig.Impostor
	local list = {}
	for _, face in FACADE_FACES do
		if face == Enum.NormalId.Top then
			continue -- de longe o telhado fica na cor lisa: 1 textura por caixa no máximo
		end
		local t = Instance.new("Texture")
		t.Texture = CityConfig.CheckerTexture.Id
		t.Face = face
		t.Color3 = rec.window
		t.StudsPerTileU = art.WindowTile
		t.StudsPerTileV = art.WindowTile
		t.Transparency = 1
		table.insert(list, t)
	end
	return list
end

local function refreshFacades()
	local tier = QualityTier.current()
	local full, simple = tier.FacadeFull, tier.FacadeSimple
	local fade = math.max(tier.FacadeFade, 1)
	local camera0 = workspace.CurrentCamera
	if camera0 == nil then
		return
	end
	local cam = camera0.CFrame
	local last = lastFacadeCam
	if
		not facadeDirty
		and tier.Name == lastFacadeTier
		and last ~= nil
		and (cam.Position - last.Position).Magnitude < FACADE_MOVE
		and cam.LookVector:Dot(last.LookVector) > FACADE_TURN
	then
		return
	end
	facadeDirty, lastFacadeCam, lastFacadeTier = false, cam, tier.Name
	-- foto das caixas agora; confere em fatias de FACADE_PER_FRAME por frame
	local boxes: { BasePart } = {}
	for box in facadeRecs do
		table.insert(boxes, box)
	end
	for i, box in boxes do
		if i % FACADE_PER_FRAME == 0 then
			task.wait()
		end
		local rec = facadeRecs[box]
		if rec == nil or box.Parent == nil then
			continue
		end
		local camera = workspace.CurrentCamera
		if camera == nil then
			return -- sem câmera (carregando): a próxima passada refaz
		end
		local toCam = camera.CFrame.Position - box.Position
		local d = toCam.Magnitude
		local half = box.Size / 2
		-- fT: 0 = fachada inteira ... 1 = sumiu. sT: transparência do xadrez (1 = invisível)
		local fT = if d <= full then 0 else math.min((d - full) / fade, 1)
		local sT = if d <= full then 1 elseif d <= simple then 1 - fT else math.min((d - simple) / fade, 1)
		local boxT = 1 - fT -- a caixa (parede lisa) aparece junto com o xadrez
		if math.abs(box.Transparency - boxT) > FACADE_EPS or (fT >= 1 and box.Transparency ~= 0) then
			box.Transparency = if fT >= 1 then 0 else boxT
		end
		applyLayer(rec.facade, box, toCam, half, fT < 1, fT, nil)
		if sT < 1 and rec.windows == nil then
			rec.windows = makeWindows(rec)
		end
		if rec.windows then
			-- faixa simples: só a parede mais virada para a câmera leva janelas (1 textura por caixa)
			local best, bestDot = nil, -math.huge
			for _, t in rec.windows do
				local dot = toCam:Dot(Vector3.FromNormalId(t.Face))
				if dot > bestDot then
					best, bestDot = t, dot
				end
			end
			applyLayer(rec.windows, box, toCam, half, sT < 1, sT, best)
		end
	end
end

-- A fachada pinta a parede de branco para o tingimento dar a cor do mapa; modelo sem "Wall" (avião, árvore,
-- contêiner...) já vem com as cores certas e não pode ser tingido (o tingimento escurece tudo).
local wallCache: { [string]: boolean } = {}
local function hasWall(name: string): boolean
	if wallCache[name] == nil then
		local found = false
		for _, b in (Templates :: any)[name].Boxes do
			if b.Role == "Wall" then
				found = true
				break
			end
		end
		wallCache[name] = found
	end
	return wallCache[name]
end

local function impostor(info: MatchCity.Info, placement: any): BasePart?
	if info.Height < IMPOSTOR_MIN_HEIGHT or NO_IMPOSTOR[info.Category] or cityMap == nil then
		return nil
	end
	local groundY = placement.Y
	local box = Instance.new("Part")
	box.Name = "Far"
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	box.CastShadow = false
	box.Material = Enum.Material.SmoothPlastic
	box.Color = Builder.color((cityMap :: CityWorld.MapInfo).Palette, "Wall", placement.Variant)
	local b = info.Box
	box.Size = Vector3.new(b[3] - b[1], info.Height, b[4] - b[2])
	box.Position = Vector3.new((b[1] + b[3]) / 2, groundY + info.Height / 2, (b[2] + b[4]) / 2)
	-- janelas nas laterais e telhado no topo (textura do xadrez tingida): a troca para a caixa não fica
	-- um bloco branco liso. Texturas são baratas perto de peças.
	local palette = (cityMap :: CityWorld.MapInfo).Palette
	local art = QualityConfig.Impostor
	local function paint(face: Enum.NormalId, color: Color3, tile: number)
		local t = Instance.new("Texture")
		t.Texture = CityConfig.CheckerTexture.Id
		t.Face = face
		t.Color3 = color
		t.StudsPerTileU = tile
		t.StudsPerTileV = tile
		t.Parent = box
	end
	-- torre fina não tem atlas próprio: usa o do modelo base
	local slim = SlimTowerConfig.Variants[placement.Template]
	local facade = FacadeConfig[if slim then slim.Base else placement.Template]
	if facade then
		-- fachada desenhada do próprio modelo (atlas: 4 lados + teto girado). A caixa some e só a textura
		-- aparece: fora do recorte do prédio é transparente. A parede vem branca e é tingida com a cor dela.
		box.Transparency = 1
		local sides: { Texture } = {}
		local toLocal = CFrame.Angles(0, -math.rad(placement.Rotation), 0)
		local size = box.Size
		for _, face in
			{ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top }
		do
			local slot, uSize, vSize
			if face == Enum.NormalId.Top then
				slot, uSize, vSize = FacadeLayout.topSlot(placement.Rotation), size.X, size.Z
			else
				local n = toLocal:VectorToWorldSpace(Vector3.FromNormalId(face))
				slot = FacadeLayout.sideSlot(n.X, n.Z)
				uSize = if face == Enum.NormalId.Front or face == Enum.NormalId.Back then size.X else size.Z
				vSize = size.Y
			end
			local t = Instance.new("Texture")
			t.Texture = "rbxassetid://" .. facade
			t.Face = face
			t.Color3 = if hasWall(placement.Template) then box.Color else Color3.new(1, 1, 1)
			t.StudsPerTileU, t.OffsetStudsU = FacadeLayout.tileU(slot, uSize)
			t.StudsPerTileV, t.OffsetStudsV = FacadeLayout.tileV(vSize)
			t.Parent = box
			table.insert(sides, t)
		end
		facadeDirty = true
		facadeRecs[box] = {
			facade = sides,
			window = Builder.color(palette, "Window", placement.Variant):Lerp(Color3.new(0, 0, 0), art.WindowDarken),
		}
		return box
	else
		local window = Builder.color(palette, "Window", placement.Variant):Lerp(Color3.new(0, 0, 0), art.WindowDarken)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
			paint(face, window, art.WindowTile)
		end
	end
	paint(Enum.NormalId.Top, Builder.color(palette, "Roof", placement.Variant), art.RoofTile)
	return box
end

-- Prop pequeno (poste, arbusto, carro...): só é montado na faixa Near do LOD.
local function isSmall(info: MatchCity.Info): boolean
	return info.Category ~= "Building" or info.Height < IMPOSTOR_MIN_HEIGHT
end

local function lodAdd(id: number, revive: boolean)
	local placement, info = placements[id], infos[id]
	local small = isSmall(info)
	local function build(): Model
		-- prop de muitas peças: a versão unida (1 peça), se já ficou pronta
		local merged = if small then MergedModels.get(placement.Template, placement.Variant) else nil
		if merged then
			local cframe = CFrame.new(placement.X, placement.Y, placement.Z)
				* CFrame.Angles(0, math.rad(placement.Rotation), 0)
			local tier = (Templates :: any)[placement.Template].Tier
			return MergedModels.model(merged, cframe, id, placement.Template, tier)
		end
		return CityWorld.building(cityMap :: CityWorld.MapInfo, placement, id)
	end
	local name = placement.Template
	local base = CFrame.new(placement.X, placement.Y, placement.Z) * CFrame.Angles(0, math.rad(placement.Rotation), 0)
	local simple: LodManager.Simple? = nil
	-- pátio de contêineres: de longe é a pilha de contêineres esticada no espaço dele; de perto não tem versão simples
	local low, high = CityWorld.yardBounds(placement)
	local fit: Vector3? = nil
	if low and high then
		name = "ContainerStack"
		fit = high - low
		base *= CFrame.new((low.X + high.X) / 2, 0, (low.Z + high.Z) / 2)
	end
	if info.Height >= IMPOSTOR_MIN_HEIGHT and LodMeshes.has(name) then
		local limits = QualityConfig.LodSize
		simple = {
			Size = math.clamp(info.Height / QualityConfig.LodHeight, limits[1], limits[2]),
			InFar = not NO_IMPOSTOR[info.Category],
			Mid = if small or fit
				then nil
				else function(): Model
					return LodMeshes.model(name, base, id, (Templates :: any)[name].Tier)
				end,
		}
	end
	local function far(step: number): BasePart?
		return if simple then LodMeshes.far(name, step, base, fit) else impostor(info, placement)
	end
	if revive then
		LodManager.revive(id, build, placement.X, placement.Z, far, small, simple)
	else
		LodManager.add(id, build, placement.X, placement.Z, far, small, simple)
	end
end

-- CityCause: por lote (Seq), id -> qual skill derrubou (dono + início dela). Chega antes do CityDelta do mesmo Seq.
local causes: { [number]: { [number]: { Owner: number, Start: number } } } = {}
local causeCount = 0

local function onCause(payload: unknown)
	if type(payload) ~= "table" then
		return
	end
	local p = payload :: any
	if type(p.Seq) ~= "number" or type(p.Groups) ~= "table" then
		return
	end
	local byId: { [number]: { Owner: number, Start: number } } = {}
	for _, g in p.Groups do
		if
			type(g) == "table"
			and type(g.Owner) == "number"
			and type(g.Start) == "number"
			and type(g.Ids) == "table"
		then
			for _, id in g.Ids do
				if type(id) == "number" then
					byId[id] = { Owner = g.Owner, Start = g.Start }
				end
			end
		end
	end
	causes[p.Seq] = byId
	causeCount += 1
	if causeCount > 32 then -- lotes velhos já foram aplicados (ou perdidos): solta
		for seq in causes do
			if seq < p.Seq - 20 then
				causes[seq] = nil
				causeCount -= 1
			end
		end
	end
end

local function destroyBuilding(id: number, animate: boolean, cause: { Owner: number, Start: number }?)
	if LodManager.dead(id) then
		return
	end
	local placement, info = placements[id], infos[id]
	local position = Vector3.new(placement.X, placement.Y, placement.Z)
	local model = LodManager.model(id)
	if model == nil then
		-- longe e desmontada: só marca como caída (sem destroço longe)
		LodManager.markDead(id, nil, true)
	else
		if targetGroup and model.Parent == targetGroup then
			model.Parent = buildingsFolder -- o desabamento não brilha
		end
		-- Black Hole: só se o servidor confirmou que foi ele (CityCause) e eu conheço o buraco; senão cai normal
		local hole = if animate and cause then BlackHoleTargets.get(cause.Owner, cause.Start) else nil
		if
			hole
			and info.Category == "Building"
			and model:GetAttribute("Near")
			and QualityTier.current().Name ~= "Low"
		then
			-- a versão leve é uma peça só: o buraco parte as peças separadas por cor
			local split = CityWorld.building(cityMap :: CityWorld.MapInfo, placement, id, true)
			split.Parent = model.Parent
			model:Destroy()
			model = split
		end
		WreckPresenter.destroy(
			id,
			model,
			placement,
			info.Height,
			animate,
			info.Value > 0,
			if animate then NoDebrisZones.at(placement.X, placement.Z) else nil, -- Maelstrom: sugado para o centro, sem destroços
			hole,
			if animate and info.Value > 0 then CityWorld.tints(cityMap :: CityWorld.MapInfo, placement) else nil,
			cause ~= nil, -- skill: cai no lugar, sem ser sugada pelo tornado
			function(count: number)
				return CityWorld.shards(cityMap :: CityWorld.MapInfo, placement, count)
			end
		)
	end
	if animate then
		for _, callback in destroyedListeners do
			task.spawn(callback, id, position)
		end
	end
end

-- A construção voltou (regeneração): tira os destroços e monta o modelo de novo.
local function restoreBuilding(id: number)
	if not LodManager.dead(id) or cityMap == nil then
		return
	end
	lodAdd(id, true)
end

-- perf 23/12: um lote grande derruba dezenas de prédios; a queda é espalhada por quadros (FallBudget s por quadro,
-- sempre pelo menos 1). O estado (vida/morto) continua imediato; só o desabamento na tela espera a vez.
local fallQueue: { { Id: number, Cause: { Owner: number, Start: number }? } } = {}
local fallQueued: { [number]: boolean } = {}
local fallHead = 1
-- quem volta também espera a vez: um quarteirão inteiro renascendo no mesmo quadro travava o jogo
local backQueue: { number } = {}
local backQueued: { [number]: boolean } = {}
local backHead = 1

local function drainBacks()
	local started = os.clock()
	while backHead <= #backQueue do
		local id = backQueue[backHead]
		backHead += 1
		if backQueued[id] then
			backQueued[id] = nil
			restoreBuilding(id)
			if os.clock() - started > QualityConfig.FallBudget then
				return
			end
		end
	end
	table.clear(backQueue)
	backHead = 1
end

local function drainFalls()
	local started = os.clock()
	while fallHead <= #fallQueue do
		local item = fallQueue[fallHead]
		fallHead += 1
		if fallQueued[item.Id] then
			fallQueued[item.Id] = nil
			destroyBuilding(item.Id, true, item.Cause)
			if os.clock() - started > QualityConfig.FallBudget then
				return
			end
		end
	end
	table.clear(fallQueue)
	fallHead = 1
end

local function applyEntries(entries: { Protocol.Entry }, animate: boolean, seq: number?)
	local s = state :: CityState.State
	local byId = if animate and seq then causes[seq] else nil
	for _, e in entries do
		local before = s.Hp[e.Id]
		local fell, revived = CityState.apply(s, e.Id, e.Hp, L)
		if fell then
			local cause = if byId then byId[e.Id] else nil
			if backQueued[e.Id] then
				backQueued[e.Id] = nil -- caiu de novo antes de voltar na tela: continua no chão
			elseif animate then
				fallQueued[e.Id] = true
				table.insert(fallQueue, { Id = e.Id, Cause = cause })
			else
				destroyBuilding(e.Id, false)
			end
		elseif revived then
			if fallQueued[e.Id] then
				fallQueued[e.Id] = nil -- voltou antes de cair na tela: fica de pé
			elseif not backQueued[e.Id] then
				backQueued[e.Id] = true
				table.insert(backQueue, e.Id)
			end
		-- vida igual também é dano: pouco demais para mudar o byte (prédio gigante)
		elseif animate and before and s.Hp[e.Id] <= before then
			for _, callback in damagedListeners do
				callback(e.Id, infos[e.Id], placements[e.Id].Y, s.Hp[e.Id])
			end
		end
	end
end

local function readSnapshot()
	local remote = Remotes.func(Remotes.Names.Functions.CitySnapshot)
	local snap: Protocol.Snapshot? = nil
	for _ = 1, 20 do
		local ok, result = pcall(function()
			return remote:InvokeServer()
		end)
		snap = if ok then Protocol.decodeSnapshot(result) else nil
		if snap and snap.Count == (state :: CityState.State).Count then
			break
		end
		snap = nil
		task.wait(1)
	end
	if snap then
		local s = state :: CityState.State
		for id = 1, snap.Count do
			if snap.Dead[id] and not s.Dead[id] then
				CityState.apply(s, id, 0, L)
				backQueued[id] = nil
				destroyBuilding(id, false)
			elseif not snap.Dead[id] and s.Dead[id] then
				CityState.revive(s, id)
				restoreBuilding(id)
			end
		end
		applyEntries(snap.Damaged, false)
		lastSeq = snap.Seq
		-- lotes que chegaram enquanto o snapshot vinha, em ordem
		table.sort(pending, function(a, b)
			return a.Seq < b.Seq
		end)
		for _, delta in pending do
			if delta.Seq > lastSeq then
				applyEntries(delta.Entries, true, delta.Seq)
				lastSeq = delta.Seq
			end
		end
		table.clear(pending)
	else
		warn("[CityClient] snapshot da cidade não chegou")
	end
end

local function resync()
	if resyncing then
		return
	end
	resyncing = true
	-- erro ao aplicar não pode deixar `resyncing` preso: os lotes seguintes ficariam em `pending` para sempre
	local ok, err = pcall(readSnapshot)
	resyncing = false
	if not ok then
		warn("[CityClient] falha ao sincronizar a cidade:", err)
	end
end

local function onDelta(payload: unknown)
	local delta = Protocol.decodeDelta(payload)
	if delta == nil or state == nil then
		return
	end
	if resyncing or not ready then
		table.insert(pending, delta)
		return
	end
	if delta.Seq <= lastSeq then
		return -- velho ou repetido
	end
	if delta.Seq > lastSeq + 1 then
		table.insert(pending, delta) -- perdeu um lote: o snapshot conserta
		task.spawn(resync)
		return
	end
	lastSeq = delta.Seq
	applyEntries(delta.Entries, true, delta.Seq)
end

local HOLD_SECONDS = 60 -- cidade que não fica pronta nisso (montagem travada) solta o personagem do mesmo jeito
local function holdCharacter(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if root and not entered then
		root.Anchored = true
		local giveUp = os.clock() + HOLD_SECONDS
		while not entered and character.Parent and os.clock() < giveUp do
			task.wait(0.1)
		end
		if character.Parent then
			enter() -- desistiu de esperar: tira a tela da frente também
		end
		root.Anchored = false
	end
end

local function build(folder: Folder, buildings: Folder, wrecks: Folder)
	if not game:IsLoaded() then
		game.Loaded:Wait() -- Workspace.BakedMap (chão assado) chega inteiro do servidor antes disso
	end
	local preview = Workspace:FindFirstChild("CityPreview") -- sobra do plugin City Preview (modo Edit)
	if preview then
		preview:Destroy()
	end
	local mapId = ReplicatedStorage:GetAttribute("MatchMap") :: string
	local map = CityWorld.map(mapId) :: CityWorld.MapInfo
	cityMap = map
	MergedModels.init(map.Palette)
	local scale = (ReplicatedStorage:GetAttribute("MatchScale") :: number?) or 1
	progress(0.05)
	local layout = CityWorld.layout(map, scale, true) -- cede frames: a geração travava ~13 s no Studio
	progress(0.4)
	cityLayout = layout
	placements = layout.Placements
	CityWorld.markYards(placements)
	CityWorld.detailedYards = QualityTier.current().Name ~= "Low"
	infos = MatchCity.infos(placements, Templates :: any, ModelCatalog :: any, MatchConfig)
	tutorialGrid = nil
	state = CityState.new(infos)

	-- Chão/ruas/praça assados no place (plugin City Preview, Workspace.BakedMap): usa as peças salvas em vez de gerar.
	-- O Ground assado vem para City.Ground (só neste cliente) e quem procura o chão (GroundHoleFx, cúpula) acha igual.
	local baked = Workspace:FindFirstChild("BakedMap")
	local bakedGround = baked and baked:FindFirstChild("Ground")
	-- Ruas únicas (malhas do Blender, Logic/StreetMesh): BakedMap.Streets vale se versão/mapa/escala batem.
	local streets = baked and baked:FindFirstChild(StreetMesh.FolderName)
	local streetsOk = streets ~= nil
		and StreetMesh.matches({
			LayoutVersion = streets:GetAttribute("StreetsLayoutVersion"),
			Map = streets:GetAttribute("BakedMap"),
			Scale = streets:GetAttribute("BakedScale"),
		}, { LayoutVersion = CityConfig.LayoutVersion, Map = mapId, Scale = scale })
	if streets and not streetsOk then
		warn("[CityClient] ruas únicas desatualizadas: refaça no Blender. Gerando as ruas por código.")
		streets:Destroy()
		streets = nil
	end
	-- Chão único (malha do Blender, Logic/TerrainMesh): BakedMap.Terrain vale se versão/mapa/escala batem. Sai do BakedMap
	-- já aqui (o BakedMap velho pode ser apagado abaixo); as placas de chão cobertas ficam invisíveis, só colisão.
	local terrain = baked and baked:FindFirstChild(TerrainMesh.FolderName)
	if
		terrain
		and not TerrainMesh.matches({
			LayoutVersion = terrain:GetAttribute("TerrainLayoutVersion"),
			Map = terrain:GetAttribute("BakedMap"),
			Scale = terrain:GetAttribute("BakedScale"),
		}, { LayoutVersion = CityConfig.LayoutVersion, Map = mapId, Scale = scale })
	then
		warn("[CityClient] chão único desatualizado: refaça no Blender. Gerando o chão por código.")
		terrain:Destroy()
		terrain = nil
	end
	if terrain then
		terrain.Parent = folder
	end
	local current = baked ~= nil
		and baked:GetAttribute("BakedLayoutVersion") == CityConfig.LayoutVersion
		and baked:GetAttribute("BakedMap") == mapId
		and baked:GetAttribute("BakedScale") == scale
	local groundSingle = baked ~= nil and baked:GetAttribute("BakedSingleStreets") == true -- Ground assado SEM ruas
	local hiddenGround = baked ~= nil and baked:GetAttribute("BakedSingleTerrain") == true
	if bakedGround and current and (not groundSingle or streets) and (not hiddenGround or terrain) then
		bakedGround.Parent = folder
		if streets then
			if groundSingle then
				streets.Parent = folder
			else
				warn("[CityClient] Ground assado já tem ruas por peça: ignoro BakedMap.Streets (reasse o chão).")
				streets:Destroy()
			end
		end
	elseif bakedGround == nil and streets then -- só as ruas únicas assadas: chão por código sem ruas
		streets.Parent = folder
		CityWorld.terrain(map, layout, folder, true, true)
	else
		if baked then
			warn(
				"[CityClient] mapa assado desatualizado (versão/mapa/escala): reasse no plugin City Preview. Gerando por código."
			)
			baked:Destroy() -- só aqui no cliente: sem chão duplicado
		end
		CityWorld.terrain(map, layout, folder, true)
	end
	local ground = folder:FindFirstChild("Ground")
	if ground then
		if terrain then
			CityWorld.hideUnderTerrain(ground)
		end
		AreaFill.warm(ground)
	end
	-- memória: depois do terreno o cliente só usa Kind/Height da grade (pessoas e horizonte); o resto era da geração
	-- (~85 MB com 640 mil células). O servidor mantém tudo (MatchCity.groundAt usa Zone).
	local grid = layout.Grid
	grid.Zone, grid.Step, grid.District, grid.Edge, grid.Occupied, grid.Finish = nil, nil, nil, nil, nil, nil
	RunService.Heartbeat:Connect(drainFalls)
	RunService.Heartbeat:Connect(drainBacks)
	-- aviso ao entrar/sair da SAFE ZONE (no lugar da placa)
	local wasSafe = false
	RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil then
			return
		end
		local safe = CityGen.inSafeZone(layout.SafeZone, root.Position.X, root.Position.Z)
		if safe ~= wasSafe then
			wasSafe = safe
			InterfaceController.toast(
				if safe then "SAFE ZONE: no fighting, no destroying" else "LEAVING SAFE ZONE: you can be attacked",
				if safe then Color3.fromRGB(120, 255, 140) else Color3.fromRGB(255, 150, 120),
				nil,
				if safe then "SafeZone" else nil,
				if safe then "\u{2714}" else nil
			)
		end
	end)
	-- cúpula da SAFE ZONE discreta por dentro: com a câmera dentro dela, quase some (de fora continua azul)
	local dome = folder:FindFirstChild("SafeZoneDome", true) :: BasePart?
	if dome then
		RunService.RenderStepped:Connect(function()
			local camera = Workspace.CurrentCamera
			local p = camera and camera.CFrame.Position
			local inside = p ~= nil
				and p.Y < dome.Position.Y + dome.Size.Y / 2
				and CityGen.inSafeZone(layout.SafeZone, p.X, p.Z)
			dome.LocalTransparencyModifier = if inside then 0.8 else 0
		end)
	end
	buildingsFolder = buildings
	LodManager.init(buildings, wrecks, folder)
	progress(0.6)
	-- cada construção entra já na faixa de LOD do chunk dela (as de longe nem entram no render), as mais perto do
	-- jogador primeiro. Sem personagem ainda: ordem da lista e só libera no fim.
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local order: { number } = {}
	local distance: { number } = {}
	for id, p in placements do
		order[id] = id
		distance[id] = if root then math.max(math.abs(p.X - root.Position.X), math.abs(p.Z - root.Position.Z)) else 0
	end
	table.sort(order, function(a, b)
		return if distance[a] == distance[b] then a < b else distance[a] < distance[b]
	end)
	local s = state :: CityState.State
	local function canWalk()
		resync()
		ready = true
		-- lotes que chegaram depois do snapshot e antes de "ready"
		if #pending > 0 then
			task.spawn(resync)
		end
		localPlayer:SetAttribute("CanSkip", true)
	end
	for i, id in order do
		if not ready and root and distance[id] > QualityConfig.LoadRadius then
			canWalk()
		end
		lodAdd(id, false)
		if s.Dead[id] then
			destroyBuilding(id, false) -- caiu antes de ser montada
		end
		if i % 20 == 0 then
			progress(0.6 + 0.4 * i / #order)
		end
		CityWorld.pause()
	end
	if not ready then
		canWalk()
	end
	progress(1)
	task.spawn(QualityTier.measure) -- FPS do Auto: só com a cidade montada
end

-- Prédio que cai troca a versão leve pelas peças separadas (destroyBuilding): as malhas delas têm que já estar na
-- memória, senão o primeiro de cada modelo cairia faltando pedaços.
local function preloadSplit()
	local seen: { [string]: boolean } = {}
	for id, placement in placements do
		if QualityTier.current().Name == "Low" then
			return
		end
		local name = placement.Template
		if
			not seen[name]
			and infos[id].Category == "Building"
			and Builder.near(Builder.meshName((Templates :: any)[name]))
		then
			seen[name] = true
			local model = CityWorld.building(cityMap :: CityWorld.MapInfo, placement, id, true)
			ContentProvider:PreloadAsync({ model })
			model:Destroy()
			task.wait()
		end
	end
end

function CityClient.init()
	-- A câmera e as colisões já podem observar as pastas enquanto o layout é calculado.
	local folder = Instance.new("Folder")
	folder.Name = "City"
	local buildings = Instance.new("Folder")
	buildings.Name = "Buildings"
	buildings.Parent = folder
	local wrecks = Instance.new("Folder")
	wrecks.Name = "Wrecks"
	wrecks.Parent = folder
	folder.Parent = Workspace

	CityWorld.pauseBudget = QualityConfig.LoadBudget
	localPlayer:GetAttributeChangedSignal("SkipLoading"):Connect(function()
		if ready then
			enter()
		end
	end)
	QualityTier.init()
	WreckPresenter.init()
	task.spawn(function()
		while true do
			task.wait(FACADE_REFRESH)
			refreshFacades()
			LodMeshes.refresh()
		end
	end)
	Remotes.event(Remotes.Names.Events.CityCause).OnClientEvent:Connect(onCause) -- antes do CityDelta (mesma ordem de chegada)
	Remotes.event(Remotes.Names.Events.CityDelta).OnClientEvent:Connect(onDelta)
	localPlayer.CharacterAdded:Connect(holdCharacter)
	if localPlayer.Character then
		task.spawn(holdCharacter, localPlayer.Character)
	end
	task.spawn(function()
		-- mapa E escala (atributos "geralmente" chegam em ordem; não dá para contar com isso)
		while
			ReplicatedStorage:GetAttribute("MatchMap") == nil or ReplicatedStorage:GetAttribute("MatchScale") == nil
		do
			task.wait(0.1)
		end
		local ok, err = pcall(build, folder, buildings, wrecks)
		if not ok then
			-- montagem quebrou: solta o personagem (holdCharacter espera `ready`) em vez de prender para sempre
			warn("[CityClient] falha ao montar a cidade:", err)
			ready = true
		end
		task.wait(0.5) -- a barra chega visivelmente a 100%
		enter()
		if ok and QualityTier.current().Name ~= "Low" then
			preloadSplit()
		end
	end)
end

return CityClient
