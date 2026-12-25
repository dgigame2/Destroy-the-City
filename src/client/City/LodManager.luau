--!strict
-- LOD por chunk da cidade no CLIENTE (AUDITORIA §8.4). A cidade é dividida em chunks de ChunkSize studs;
-- a cada LodInterval s calcula a faixa de cada chunk em volta do jogador (Logic/Quality.band, com histerese)
-- e troca só os chunks que mudaram de faixa, os mais perto primeiro e no máximo ChunksPerStep por vez:
--   Near: construção inteira;
--   Mid:  sem os detalhes pequenos (peças com volume <= DetailVolume); props pequenos (poste, arbusto,
--         carro, banco...) nem são montados;
--   Far:  o modelo nem existe (é desmontado e liberado da memória); só 1 caixa (impostor) no lugar das
--         construções altas. Props pequenos somem.
-- O modelo só é MONTADO quando o chunk chega perto (Build) e é destruído quando fica longe: mapa grande sem
-- ter todas as construções na memória. A montagem respeita um orçamento por quadro (BuildBudget).
-- Destroços: pilha perto/médio; longe são apagados (não voltam).
-- Distâncias vêm do Tier (client/City/QualityTier).
-- Os modelos do Blender (Etapa 3) trazem LOD1 próprio; aqui o "Mid" é provisório (tira os detalhes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QualityConfig = require(Shared.Config.QualityConfig)
local Quality = require(Shared.Logic.Quality)

local QualityTier = require(script.Parent.QualityTier)

local LodManager = {}

type Detail = { Part: BasePart, Parent: Instance }

export type Record = {
	Id: number,
	Model: Model?,
	Build: (() -> Model)?, -- monta o modelo (nil depois de cair)
	Small: boolean, -- prop pequeno: só existe na faixa Near
	Details: { Detail },
	DetailsOn: boolean,
	Impostor: BasePart?,
	MakeImpostor: (() -> BasePart?)?,
	Wreck: Instance?,
	WreckBox: BasePart?,
	Dead: boolean,
	Chunk: number,
}

type Chunk = { Key: number, Cx: number, Cz: number, Band: Quality.Band?, Ids: { number } }

local localPlayer = Players.LocalPlayer
local records: { [number]: Record } = {}
local chunks: { [number]: Chunk } = {}
local chunkList: { Chunk } = {}
local buildingsFolder: Instance? = nil
local wreckFolder: Instance? = nil
local farFolder: Instance? = nil
local running = false
local stepping = false
local SIZE = QualityConfig.ChunkSize
local HALF = SIZE * math.sqrt(2) / 2

local function focus(): Vector3?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	local camera = Workspace.CurrentCamera
	return if camera then camera.Focus.Position else nil
end

local function chunkBand(chunk: Chunk, at: Vector3, current: Quality.Band?): Quality.Band
	local tier = QualityTier.current()
	local d = Quality.chunkDistance(chunk.Cx, chunk.Cz, at.X, at.Z, SIZE)
	return Quality.band(d, current, tier.Near, tier.Mid, QualityConfig.Hysteresis, HALF)
end

local function collectDetails(rec: Record, model: Model)
	table.clear(rec.Details)
	for _, part in model:GetDescendants() do
		if
			part:IsA("BasePart")
			and Quality.isDetail(part.Size.X, part.Size.Y, part.Size.Z, QualityConfig.DetailVolume)
		then
			table.insert(rec.Details, { Part = part, Parent = part.Parent :: Instance })
		end
	end
	rec.DetailsOn = true
end

-- Desmonta o modelo (e os detalhes soltos da faixa Mid, que não são filhos dele).
local function unload(rec: Record)
	local model = rec.Model
	if model == nil then
		return
	end
	if not rec.DetailsOn then
		for _, d in rec.Details do
			d.Part:Destroy()
		end
	end
	table.clear(rec.Details)
	model:Destroy()
	rec.Model = nil
end

-- Mostra um registro na faixa dada.
local function apply(rec: Record, band: Quality.Band)
	if rec.Dead then
		if rec.WreckBox then
			rec.WreckBox:Destroy()
			rec.WreckBox = nil
		end
		if rec.Wreck then
			if band == "Far" then
				rec.Wreck:Destroy() -- longe: destroço não existe
				rec.Wreck = nil
			else
				rec.Wreck.Parent = wreckFolder
			end
		end
		return
	end
	local show = band == "Near" or (band == "Mid" and not rec.Small)
	if not show then
		unload(rec)
		if band == "Far" and rec.Impostor == nil and rec.MakeImpostor then
			rec.Impostor = rec.MakeImpostor()
		end
		if rec.Impostor then
			rec.Impostor.Parent = if band == "Far" then farFolder else nil
		end
		return
	end
	if rec.Model == nil and rec.Build then
		local built = (rec.Build :: () -> Model)()
		rec.Model = built
		collectDetails(rec, built)
	end
	local model = rec.Model
	if model == nil then
		return
	end
	local wantDetails = band == "Near"
	if rec.DetailsOn ~= wantDetails then
		rec.DetailsOn = wantDetails
		for _, d in rec.Details do
			d.Part.Parent = if wantDetails then d.Parent else nil
		end
	end
	model.Parent = buildingsFolder
	if rec.Impostor then
		rec.Impostor.Parent = nil
	end
end

local function chunkFor(x: number, z: number): Chunk
	local cx, cz = Quality.chunkOf(x, z, SIZE)
	local key = Quality.chunkKey(cx, cz)
	local chunk = chunks[key]
	if chunk == nil then
		chunk = { Key = key, Cx = cx, Cz = cz, Band = nil, Ids = {} }
		chunks[key] = chunk
		table.insert(chunkList, chunk)
	end
	return chunk
end

-- Registra uma construção. build monta o modelo (sem pai) quando o chunk chegar perto.
-- makeImpostor: cria a caixa de longe só quando precisar (nil = some de longe). small: prop pequeno.
function LodManager.add(
	id: number,
	build: () -> Model,
	x: number,
	z: number,
	makeImpostor: (() -> BasePart?)?,
	small: boolean
)
	local chunk = chunkFor(x, z)
	local rec: Record = {
		Id = id,
		Model = nil,
		Build = build,
		Small = small,
		Details = {},
		DetailsOn = true,
		Impostor = nil,
		MakeImpostor = makeImpostor,
		Wreck = nil,
		WreckBox = nil,
		Dead = false,
		Chunk = chunk.Key,
	}
	records[id] = rec
	table.insert(chunk.Ids, id)
	local at = focus()
	if chunk.Band == nil then
		chunk.Band = if at then chunkBand(chunk, at, nil) else "Near"
	end
	apply(rec, chunk.Band :: Quality.Band)
end

-- Faixa atual da construção (para decidir se anima o desabamento).
function LodManager.band(id: number): Quality.Band
	local rec = records[id]
	local chunk = rec and chunks[rec.Chunk]
	return if chunk and chunk.Band then chunk.Band else "Near"
end

-- A construção caiu: o modelo sai do LOD (quem chamou cuida dele), entram a pilha e a caixa de longe.
-- reveal = false: guarda escondido até LodManager.reveal (depois da animação do desabamento).
function LodManager.markDead(id: number, wreck: Instance?, wreckBox: BasePart?, reveal: boolean)
	local rec = records[id]
	if rec == nil then
		return
	end
	rec.Dead = true
	if rec.Impostor then
		rec.Impostor:Destroy()
		rec.Impostor = nil
	end
	rec.MakeImpostor = nil
	rec.Build = nil
	rec.Model = nil
	if not rec.DetailsOn then
		-- detalhes soltos (faixa Mid) não são filhos do modelo: destruir junto, senão vazam
		for _, d in rec.Details do
			d.Part:Destroy()
		end
	end
	table.clear(rec.Details)
	rec.Wreck = wreck
	rec.WreckBox = wreckBox
	if reveal then
		apply(rec, LodManager.band(id))
	end
end

-- A construção voltou (regeneração): some com os destroços e o modelo novo entra no LOD.
function LodManager.revive(
	id: number,
	build: () -> Model,
	x: number,
	z: number,
	makeImpostor: (() -> BasePart?)?,
	small: boolean
)
	local rec = records[id]
	if rec then
		if rec.Wreck then
			rec.Wreck:Destroy()
		end
		if rec.WreckBox then
			rec.WreckBox:Destroy()
		end
		local chunk = chunks[rec.Chunk]
		local index = chunk and table.find(chunk.Ids, id)
		if chunk and index then
			table.remove(chunk.Ids, index)
		end
		records[id] = nil
	end
	LodManager.add(id, build, x, z, makeImpostor, small)
end

function LodManager.reveal(id: number)
	local rec = records[id]
	if rec then
		apply(rec, LodManager.band(id))
	end
end

-- Modelo montado da construção (nil depois de cair ou enquanto está longe e desmontada).
function LodManager.model(id: number): Model?
	local rec = records[id]
	return if rec then rec.Model else nil
end

-- Já caiu (no cliente)?
function LodManager.dead(id: number): boolean
	local rec = records[id]
	return rec ~= nil and rec.Dead
end

local function updateChunks(at: Vector3)
	-- chunks que mudaram de faixa, mais perto primeiro
	local changed: { { Chunk: Chunk, Band: Quality.Band, D: number } } = {}
	for _, chunk in chunkList do
		local band = chunkBand(chunk, at, chunk.Band)
		if band ~= chunk.Band then
			table.insert(changed, {
				Chunk = chunk,
				Band = band,
				D = Quality.chunkDistance(chunk.Cx, chunk.Cz, at.X, at.Z, SIZE),
			})
		end
	end
	table.sort(changed, function(a, b)
		return a.D < b.D
	end)
	-- montar modelos custa: no máximo BuildBudget segundos por quadro, o resto no quadro seguinte
	local started = os.clock()
	for i = 1, math.min(#changed, QualityConfig.ChunksPerStep) do
		local c = changed[i]
		c.Chunk.Band = c.Band
		for _, id in table.clone(c.Chunk.Ids) do
			local rec = records[id]
			if rec and c.Chunk.Band == c.Band then
				apply(rec, c.Band)
			end
			if os.clock() - started > QualityConfig.BuildBudget then
				task.wait()
				started = os.clock()
			end
		end
	end
end

local function step()
	local at = focus()
	if at == nil or stepping then
		return
	end
	stepping = true
	-- erro num modelo não pode deixar `stepping` preso: a cidade pararia de carregar até sair do jogo
	local ok, err = pcall(updateChunks, at)
	stepping = false
	if not ok then
		warn("[LodManager]", err)
	end
end

-- Quantas peças cada faixa está mostrando agora (DevBench / medição).
function LodManager.stats(): { [string]: number }
	local out = { Near = 0, Mid = 0, Far = 0, Chunks = #chunkList }
	for _, chunk in chunkList do
		local band = chunk.Band or "Near"
		out[band] += #chunk.Ids
	end
	return out
end

function LodManager.init(buildings: Instance, wrecks: Instance, city: Instance)
	buildingsFolder = buildings
	wreckFolder = wrecks
	local far = Instance.new("Folder")
	far.Name = "Far"
	far.Parent = city
	farFolder = far
	if running then
		return
	end
	running = true
	QualityTier.onChanged(function()
		step()
	end)
	task.spawn(function()
		while true do
			task.wait(QualityConfig.LodInterval)
			step()
		end
	end)
end

return LodManager
