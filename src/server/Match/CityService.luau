--!strict
-- Cidade da partida no SERVIDOR: só dados (sem montar peças de construção).
--   CityState (vida, destruição, progresso) + SpatialGrid (quem está numa área) + lote de mudanças.
-- A cada MatchConfig.DeltaInterval as mudanças saem num buffer só (Protocol.Delta) para todos.
-- Quem entra, reconecta ou perde um lote pede o snapshot (CitySnapshot) e fica igual aos outros.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityGen = require(Shared.Logic.CityGen)
local CityState = require(Shared.Logic.CityState)
local SpatialGrid = require(Shared.Logic.SpatialGrid)
local Protocol = require(Shared.Logic.Protocol)
local MatchCity = require(Shared.Logic.MatchCity)
local MatchConfig = require(Shared.Config.MatchConfig)
local CityConfig = require(Shared.Config.CityConfig)
local ModelCatalog = require(Shared.Config.ModelCatalog)
local Templates = require(Shared.Buildings.Templates)
local CityWorld = require(Shared.City.CityWorld)
local Remotes = require(Shared.Remotes)
local RateLimit = require(Shared.Logic.RateLimit)
local Assist = require(Shared.Logic.Assist)

local Players = game:GetService("Players")

local CityService = {}

local state: CityState.State? = nil
local grid: SpatialGrid.Grid? = nil
local infos: { MatchCity.Info } = {}
local layout: any = nil
local seq = 0
-- regeneração: construções destruídas, em ordem de quando voltam
local regen: { { Id: number, At: number } } = {}
local regenHead = 1
local damagedAt: { [number]: number } = {} -- construção viva machucada -> último dano (cura depois de um tempo)
local nextHeal = 0
-- dano que entrou de cada jogador em cada construção viva: o XP é dividido entre quem ajudou (Logic/Assist).
-- Zera quando a construção cai ou cura inteira.
local credit: { [number]: { [Player]: number } } = {}
-- construção que caiu por um Black Hole: dono e hora de início do Q (o cliente sabe qual buraco a sugou). Vai no lote seguinte.
local causes: { [number]: { Owner: number, Start: number } } = {}

local occupancyVersion = 0
function CityService.occupancyVersion(): number
	return occupancyVersion
end

function CityService.load(map: CityWorld.MapInfo, mapScale: number)
	occupancyVersion += 1
	layout = CityWorld.layout(map, mapScale, true) -- em partes: de uma vez, servidor lento estoura o tempo limite de script
	infos = MatchCity.infos(layout.Placements, Templates :: any, ModelCatalog :: any, MatchConfig)
	state = CityState.new(infos)
	local g = SpatialGrid.new(MatchConfig.GridCell)
	for id, info in infos do
		local b = info.Box
		SpatialGrid.insert(g, id, b[1], b[2], b[3], b[4])
	end
	grid = g
	seq = 0
	table.clear(regen)
	table.clear(damagedAt)
	table.clear(credit)
	table.clear(causes)
	regenHead = 1
end

function CityService.state(): CityState.State?
	return state
end

function CityService.info(id: number): MatchCity.Info?
	return infos[id]
end

-- Nome do modelo (Templates) da construção `id` (Objetos no Vento: qual objeto caiu).
function CityService.templateOf(id: number): string?
	local p = layout and layout.Placements[id]
	return p and p.Template
end

function CityService.inSafeZone(x: number, z: number): boolean
	return CityGen.inSafeZone(layout and layout.SafeZone, x, z)
end

function CityService.layout(): any
	return layout
end

function CityService.groundAt(x: number, z: number): number?
	if layout == nil then
		return nil
	end
	return MatchCity.groundAt(layout.Grid, CityConfig.CellSize, x, z)
end

-- Construções vivas que cruzam o círculo (as mais perto primeiro).
function CityService.query(x: number, z: number, radius: number, limit: number): { number }
	if grid == nil then
		return {}
	end
	return SpatialGrid.queryCircle(grid, x, z, radius, limit)
end

-- Dano com autoridade do servidor. `parts` = dano pedido por jogador (o crédito de cada um no XP, Logic/Assist).
-- Devolve (dano que entrou, destruiu agora?, fração do XP de cada um que ajudou — só quando destruiu).
local function apply(id: number, damage: number, parts: { [Player]: number }?): (number, boolean, { [Player]: number }?)
	local s = state
	if s == nil then
		return 0, false, nil
	end
	local dealt, killed = CityState.hit(s, id, damage)
	if parts and dealt > 0 then
		local c = credit[id] or {}
		credit[id] = c
		Assist.add(c, parts, dealt)
	end
	if killed then
		occupancyVersion += 1
		SpatialGrid.remove(grid :: SpatialGrid.Grid, id)
		local tier = (Templates :: any)[CityService.templateOf(id)].Tier
		MatchCity.queueRegen(regen, regenHead, id, os.clock() + MatchCity.regenSeconds(tier, MatchConfig.RegenSeconds))
		damagedAt[id] = nil
		local c = credit[id]
		credit[id] = nil
		return dealt, true, if c then Assist.shares(c) else nil
	elseif dealt > 0 then
		damagedAt[id] = os.clock()
	end
	return dealt, killed, nil
end

-- Marca a construção `id` (que acabou de cair) como derrubada pelo Q `start` de `owner`. Só aparência no cliente.
function CityService.cause(id: number, owner: number, start: number)
	causes[id] = { Owner = owner, Start = start }
end

-- Vários jogadores no mesmo tick: entra a soma, e quem bateu junto não perde a parte no golpe que mata.
function CityService.hitShared(id: number, parts: { [Player]: number }): (number, boolean, { [Player]: number }?)
	local damage = 0
	for _, asked in parts do
		if asked > 0 then
			damage += asked
		end
	end
	return apply(id, damage, parts)
end

-- Uma fonte só. `by` = jogador que bateu; sem `by` (ex.: fim da cidade), ninguém ganha crédito.
function CityService.hit(id: number, damage: number, by: Player?): (number, boolean, { [Player]: number }?)
	return apply(id, damage, if by then { [by] = damage } else nil)
end

local function flush()
	local s = state
	if s == nil or next(s.Dirty) == nil then
		return
	end
	local ids = CityState.takeDirty(s)
	-- lote muito grande (raro: fim da cidade) vai em pedaços de até 4000 ids
	for start = 1, #ids, 4000 do
		seq += 1
		local chunk = table.move(ids, start, math.min(start + 3999, #ids), 1, {})
		local groups: { [string]: { Owner: number, Start: number, Ids: { number } } } = {}
		local any = false
		for _, id in chunk do
			local c = causes[id]
			if c then
				causes[id] = nil
				local key = c.Owner .. ":" .. c.Start
				local g = groups[key] or { Owner = c.Owner, Start = c.Start, Ids = {} }
				groups[key] = g
				table.insert(g.Ids, id)
				any = true
			end
		end
		if any then -- uma mensagem por lote, antes do CityDelta do mesmo Seq
			local list = {}
			for _, g in groups do
				table.insert(list, g)
			end
			Remotes.event(Remotes.Names.Events.CityCause):FireAllClients({ Seq = seq, Groups = list })
		end
		Remotes.event(Remotes.Names.Events.CityDelta)
			:FireAllClients(Protocol.encodeDelta(seq, s, chunk, MatchConfig.HpLevels))
	end
end

-- Volta as construções cujo tempo passou (a fila está em ordem: todas esperam o mesmo tempo).
local function regenerate()
	local s, g = state, grid
	if s == nil or g == nil then
		return
	end
	local now = os.clock()
	while regenHead <= #regen and regen[regenHead].At <= now do
		local id = regen[regenHead].Id
		regenHead += 1
		if CityState.revive(s, id) then
			occupancyVersion += 1
			local b = infos[id].Box
			SpatialGrid.insert(g, id, b[1], b[2], b[3], b[4])
		end
	end
	if regenHead > 512 then -- compacta a fila de vez em quando
		regen = table.move(regen, regenHead, #regen, 1, {})
		regenHead = 1
	end
end

-- Construção que ficou um tempo sem levar dano recupera a vida aos poucos (ninguém derruba gigante de pouquinho).
local function heal()
	local s, now = state, os.clock()
	if s == nil or now < nextHeal then
		return
	end
	local cfg = MatchConfig.Resistance.Heal
	nextHeal = now + cfg.Every
	for id, at in damagedAt do
		if now - at >= cfg.Delay then
			local before = s.Hp[id]
			local full = CityState.heal(s, id, s.MaxHp[id] * cfg.Share)
			local c = credit[id]
			if full then
				damagedAt[id] = nil
				credit[id] = nil -- curou inteira: quem bateu antes não ganha parte
			elseif c then
				Assist.heal(c, s.Hp[id] - before, s.MaxHp[id] - before)
			end
		end
	end
end

-- Comando de teste (/regen): tudo que está destruído volta agora. Devolve quantas voltaram.
function CityService.reviveAll(): number
	local s, g = state, grid
	if s == nil or g == nil then
		return 0
	end
	local count = 0
	for id = 1, s.Count do
		if CityState.revive(s, id) then
			occupancyVersion += 1
			local b = infos[id].Box
			SpatialGrid.insert(g, id, b[1], b[2], b[3], b[4])
			count += 1
		end
	end
	table.clear(regen)
	regenHead = 1
	return count
end

function CityService.flushNow()
	flush()
end

function CityService.start()
	local buckets: { [Player]: RateLimit.Bucket } = {}
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
		for _, c in credit do
			c[player] = nil -- quem saiu não recebe parte (e não fica preso na memória)
		end
	end)
	Remotes.func(Remotes.Names.Functions.CitySnapshot).OnServerInvoke = function(player: Player)
		local bucket = buckets[player] or RateLimit.new(1, 3, os.clock())
		buckets[player] = bucket
		if not RateLimit.take(bucket, os.clock()) then
			return nil -- pedido demais: o cliente tenta de novo depois
		end
		local s = state
		if s == nil then
			return nil
		end
		flush() -- o snapshot sai com o seq mais novo: o cliente não reaplica lote antigo
		return Protocol.encodeSnapshot(seq, s, MatchConfig.HpLevels)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= MatchConfig.DeltaInterval then
			acc = 0
			regenerate()
			heal()
			flush()
		end
	end)
end

return CityService
