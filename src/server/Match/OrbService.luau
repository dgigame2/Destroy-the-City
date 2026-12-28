--!strict
-- Orbs de vento no SERVIDOR (números em Config/OrbConfig, regras em Logic/Orbs).
-- Cada jogador tem o próprio campo de orbs em volta dele. A cada Tick: pega as que o tornado encosta (dá XP),
-- tira as que ficaram longe e põe grupinhos novos no anel em volta (chão do mapa, fora da SAFE ZONE e de construção).
-- Remote Orbs: cliente -> servidor () = "estou pronto para desenhar" (só então o campo começa, para o
-- cliente não perder as primeiras); servidor -> cliente (novas {id, x, y, z, tipo, ...}, pegas {id}, sumidas {id}).
--
-- BUFFS: algumas orbs dos grupinhos são de buff (OrbConfig.Buff) e, a cada StormEvery s, nasce a STORM ORB perto do
-- jogador (aviso + setas pelo remote OrbAlert). Pegar dá o buff: atributos BuffXp/BuffBuild (multiplicador) e
-- BuffXpUntil/BuffBuildUntil (fim, em workspace:GetServerTimeNow()), lidos pelo TornadoService e pelo HUD.
-- As orbs de buff dos grupinhos e a Storm são grátis. Orb PAGA (tier.Paid): só oferece a compra (OrbOffer), toda vez;
-- só nasce com ProductId no ProductConfig. São as ORBS RARAS: RareCount no mapa, iguais para o servidor todo (id
-- negativo, fora do campo de cada um), com aviso para todos.
-- Compra (sessão monetizacao): Grants.give(player, { Kind = "OrbBuff", Id = "<nome do tipo>" }) ou
-- OrbService.grantBuff(player, "<nome do tipo>").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Orbs = require(Shared.Logic.Orbs)
local Tornado = require(Shared.Logic.Tornado)
local OrbConfig = require(Shared.Config.OrbConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local CityConfig = require(Shared.Config.CityConfig)
local Remotes = require(Shared.Remotes)

local CityService = require(script.Parent.CityService)
local TornadoService = require(script.Parent.TornadoService)
local Grants = require(script.Parent.Parent.Grants)
local Loop = require(script.Parent.Parent.Loop)

local OrbService = {}

local cfg = TornadoConfig :: Tornado.Config
local fields: { [Player]: Orbs.Field } = {} -- só de quem já avisou que está pronto
local bcfg = OrbConfig.Buff
-- estado de buff por jogador (só na sessão: não salva)
type BuffState = {
	Buffs: Orbs.Buffs,
	Given: { [string]: boolean }, -- amostra grátis já usada ("Buff" / "Storm"); "Paid" nasce usada: nunca tem amostra
	LastOffer: number,
	NextStorm: number,
	Storm: number?, -- id da Storm Orb no campo
	StormUntil: number,
}
local states: { [Player]: BuffState } = {}
-- Quem quer saber de orbs pegas (metas do dia): (jogador, quantas).
local takeListeners: { (Player, number) -> () } = {}
-- Quem quer saber de buff ganho (quest "Buff"): não dá para usar o atributo, que também muda quando a fila anda.
local buffListeners: { (Player) -> () } = {}
local rng = Random.new()
local weights: { number } = {}
local extra: { number } = {} -- metade do tamanho de cada tipo: orb maior é pega um pouco mais longe
for i, tier in OrbConfig.Tiers do
	weights[i] = tier.Weight
	extra[i] = tier.Size / 2
end

local function remote(): RemoteEvent
	return Remotes.event(Remotes.Names.Events.Orbs)
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function stateOf(player: Player): BuffState
	local st = states[player]
	if st == nil then
		st = {
			Buffs = {},
			Given = { Paid = true },
			LastOffer = -math.huge,
			NextStorm = now() + bcfg.StormFirst,
			StormUntil = 0,
		}
		states[player] = st
	end
	return st
end

type Rare = {
	Id: number, -- negativo: não colide com os ids do campo
	Tier: number,
	X: number,
	Y: number,
	Z: number,
	Until: number,
	Seen: { [Player]: boolean }, -- o cliente já tem a orb
	Blocked: { [Player]: boolean }, -- já encostou: só pega de novo depois de sair de cima
	Holder: Player?, -- está com a janela de compra aberta (a orb some do chão)
	HeldUntil: number,
}
local rares: { Rare } = {}
local rareCount = 0
local nextRare = workspace:GetServerTimeNow() + bcfg.RareFirst

local function tierIndex(name: string): number?
	for i, tier in OrbConfig.Tiers do
		if tier.Name == name then
			return i
		end
	end
	return nil
end

local function group(tier: OrbConfig.Tier): string
	return if tier.Paid then "Paid" elseif tier.Storm then "Storm" else "Buff"
end

-- Id do Developer Product do tipo (ProductConfig, Key = nome do tipo). 0 = ainda não criado.
local productIds: { [string]: number } = {}
for _, p in ProductConfig do
	productIds[p.Key] = p.ProductId
end
local function product(tier: OrbConfig.Tier): number
	return productIds[tier.Name] or 0
end

local function publishBuff(player: Player, kind: string, b: Orbs.Buff)
	player:SetAttribute("Buff" .. kind, b.Mult)
	player:SetAttribute("Buff" .. kind .. "Until", b.Until)
end

local function gotBuff(player: Player, kind: string, b: Orbs.Buff)
	publishBuff(player, kind, b)
	for _, listener in buffListeners do
		listener(player)
	end
end

-- Põe o buff do tipo `t` (índice em Tiers) no jogador e publica os atributos. Devolve o texto do buff.
local function applyBuff(player: Player, t: number, maxSeconds: number): string
	local tier = OrbConfig.Tiers[t]
	local kind, mult, seconds = tier.Kind, tier.Mult, tier.Seconds
	if kind == nil or mult == nil or seconds == nil then
		return ""
	end
	local time = (player:GetAttribute("PerkBuffTime") :: number?) or 1 -- VIP: buffs duram mais (e o teto também)
	local b = Orbs.addBuff(stateOf(player).Buffs, kind, mult, seconds * time, now(), maxSeconds * time)
	gotBuff(player, kind, b)
	return tier.Label or tier.Name
end

-- Compra confirmada (recibo): dá o buff do tipo `name` (ex.: "BuffXp30", "Storm"). Devolve o texto ou "" se não existe.
function OrbService.grantBuff(player: Player, name: string): string
	local t = tierIndex(name)
	if t == nil then
		return ""
	end
	for i, r in rares do
		if r.Holder == player and r.Tier == t then -- comprou a orb rara: some de vez
			table.remove(rares, i)
			nextRare = now() + bcfg.RareEvery
			break
		end
	end
	return applyBuff(player, t, bcfg.RewardMaxSeconds) -- teto alto: compra nunca perde tempo pago
end

-- Buff de prêmio (Daily / Free Gifts): força e duração da Config do prêmio; o VIP não estende (decisão 12/12).
function OrbService.grantReward(player: Player, mult: number, seconds: number)
	local b = Orbs.addBuff(stateOf(player).Buffs, "Xp", mult, seconds, now(), bcfg.RewardMaxSeconds)
	gotBuff(player, "Xp", b)
end

-- Buff que acabou: publica o próximo da fila (mais fraco) ou tira o atributo (multiplicador volta a 1).
local function expireBuffs(player: Player, st: BuffState)
	for kind in st.Buffs do
		local b = Orbs.currentBuff(st.Buffs, kind, now())
		if b then
			if player:GetAttribute("Buff" .. kind .. "Until") ~= b.Until then
				publishBuff(player, kind, b)
			end
		else
			st.Buffs[kind] = nil
			player:SetAttribute("Buff" .. kind, nil)
			player:SetAttribute("Buff" .. kind .. "Until", nil)
		end
	end
end

-- Quantas orbs do grupo ("Buff", "Storm" ou "Paid") estão no campo agora.
local function groupOnField(field: Orbs.Field, name: string): number
	local n = 0
	for _, t in field.Tier do
		local tier = OrbConfig.Tiers[t]
		if tier.Kind and group(tier) == name then
			n += 1
		end
	end
	return n
end

-- Tipo de uma orb nova do grupinho: às vezes de buff (se pode nascer), senão o sorteio comum.
local function pickOrbTier(field: Orbs.Field, st: BuffState): number
	if rng:NextNumber() < bcfg.Chance and groupOnField(field, "Buff") < bcfg.MaxOnField then
		local t = bcfg.BuffTiers[Orbs.pickTier(bcfg.BuffWeights :: any, rng:NextNumber())]
		local tier = OrbConfig.Tiers[t]
		if Orbs.canSpawnBuff(st.Given, group(tier), product(tier)) then
			return t
		end
	end
	return Orbs.pickTier(weights, rng:NextNumber())
end

-- Pegou uma orb de buff: a grátis aplica na hora; a paga só oferece a compra (sem spam).
local function takeBuff(player: Player, st: BuffState, t: number)
	local tier = OrbConfig.Tiers[t]
	if not tier.Paid then
		applyBuff(player, t, bcfg.MaxSeconds)
		return
	end
	local id = product(tier)
	if id ~= 0 and Orbs.canOffer(st.LastOffer, now(), bcfg.OfferCooldown) then
		st.LastOffer = now()
		Remotes.event(Remotes.Names.Events.OrbOffer):FireClient(player, tier.Name, tier.Label or tier.Name, id)
	end
end

-- Ponto livre para uma orb (chão do mapa, fora da SAFE ZONE e de construção)? Devolve a altura do chão ou nil.
local function free(x: number, z: number, size: number): number?
	local y = CityService.groundAt(x, z)
	if y and not CityService.inSafeZone(x, z) and #CityService.query(x, z, size, 1) == 0 then
		return y
	end
	return nil
end

-- Começo de uma fileira no anel em volta de (x, z): tenta até Tries vezes achar um ponto livre.
local function anchor(x: number, z: number, radius: number): (number?, number?)
	for _ = 1, OrbConfig.Tries do
		local ox, oz = Orbs.ringPoint(
			x,
			z,
			radius + OrbConfig.SpawnMin,
			radius + OrbConfig.SpawnMax,
			rng:NextNumber(),
			rng:NextNumber()
		)
		if free(ox, oz, OrbConfig.Tiers[1].Size) then
			return ox, oz
		end
	end
	return nil
end

local function rand(): number
	return rng:NextNumber()
end

-- Um grupinho novo (orbs soltas perto umas das outras, para pegar em sequência). Ponto ocupado fica sem orb.
local function push(added: { number }, id: number, x: number, y: number, z: number, t: number)
	table.insert(added, id)
	table.insert(added, math.round(x * 10) / 10)
	table.insert(added, y)
	table.insert(added, math.round(z * 10) / 10)
	table.insert(added, t)
end

local function spawnCluster(field: Orbs.Field, st: BuffState, x: number, z: number, radius: number, added: { number })
	local c = OrbConfig.Cluster
	local count = math.min(rng:NextInteger(c.Min, c.Max), OrbConfig.Count - field.Count)
	local ax, az = anchor(x, z, radius)
	if ax == nil or az == nil or count <= 0 then
		return
	end
	for _, p in Orbs.cluster(ax, az, count, c.Spread, c.MinDist, rand) do
		local t = pickOrbTier(field, st)
		local y = free(p[1], p[2], OrbConfig.Tiers[t].Size)
		if y then
			push(added, Orbs.add(field, p[1], p[2], t), p[1], y, p[2], t)
		end
	end
end

local function alert(player: Player, x: number?, z: number?)
	Remotes.event(Remotes.Names.Events.OrbAlert):FireClient(player, x, z) -- sem x/z = some a seta
end

-- Storm Orb: nasce no relógio (se pode), some se ninguém pegou a tempo. A Storm sumiu por fora (pega, longe): zera.
local function stormStep(
	player: Player,
	field: Orbs.Field,
	st: BuffState,
	pos: Vector3,
	added: { number },
	dropped: { number }
)
	if st.Storm and field.X[st.Storm] == nil then
		st.Storm = nil
		st.NextStorm = now() + bcfg.StormEvery
		alert(player)
	end
	if st.Storm and now() > st.StormUntil then
		if Orbs.remove(field, st.Storm) then
			table.insert(dropped, st.Storm)
		end
		st.Storm = nil
		st.NextStorm = now() + bcfg.StormEvery
		alert(player)
	end
	if st.Storm or now() < st.NextStorm then
		return
	end
	local t = bcfg.StormTier
	local tier = OrbConfig.Tiers[t]
	if not Orbs.canSpawnBuff(st.Given, "Storm", product(tier)) then
		st.NextStorm = now() + bcfg.StormEvery -- sem amostra e sem produto: nada a oferecer neste ciclo
		return
	end
	st.NextStorm = now() + bcfg.StormRetry -- se não achar lugar agora, tenta de novo logo
	for _ = 1, bcfg.StormTries do
		local x, z = Orbs.ringPoint(pos.X, pos.Z, bcfg.StormMin, bcfg.StormMax, rng:NextNumber(), rng:NextNumber())
		local y = free(x, z, tier.Size)
		if y then
			local id = Orbs.add(field, x, z, t)
			push(added, id, x, y, z, t)
			st.Storm, st.StormUntil = id, now() + bcfg.StormLife
			alert(player, x, z)
			return
		end
	end
end

local function clear(player: Player, field: Orbs.Field)
	local gone = Orbs.clear(field)
	if #gone > 0 then
		remote():FireClient(player, {}, {}, gone)
	end
	local st = states[player]
	if st and st.Storm then
		st.Storm = nil
		st.NextStorm = now() + bcfg.StormEvery
		alert(player)
	end
end

-- XP (e buff/oferta) das orbs que acabaram de ser pegas: o mesmo para o tornado e para as skills.
local function reward(player: Player, st: BuffState, level: number, taken: { number }, tiers: { number })
	if #taken == 0 then
		return
	end
	local bar = Tornado.orbBar(cfg, level)
	local gain = 0
	for _, t in tiers do
		local tier = OrbConfig.Tiers[t]
		gain += Orbs.xp(bar, tier.Share, tier.MinXp)
	end
	-- o buff de XP vale também para o XP das orbs (o de agora, antes de somar o buff que acabou de pegar)
	TornadoService.give(player, gain * Orbs.buffMult(st.Buffs, "Xp", now()))
	for _, t in tiers do
		if OrbConfig.Tiers[t].Kind then
			takeBuff(player, st, t)
		end
	end
	for _, listener in takeListeners do
		task.spawn(listener, player, #taken)
	end
end

-- Skill que recolhe orbs (SkillConfig.Orbs): pega as orbs do dono dentro do círculo (no máximo `limit` por chamada), com o
-- mesmo ganho de XP/buff de sempre, e avisa o cliente para sumirem. Só o servidor decide. Devolve quantas pegou.
function OrbService.collectAt(player: Player, x: number, z: number, reach: number, limit: number): number
	local field = fields[player]
	if field == nil or not player:GetAttribute("InMatch") or player:GetAttribute("Hp") == 0 then
		return 0
	end
	local taken, tiers = Orbs.takeUpTo(field, x, z, reach, extra, limit)
	if #taken == 0 then
		return 0
	end
	reward(player, stateOf(player), (player:GetAttribute("TornadoLevel") :: number?) or 1, taken, tiers)
	remote():FireClient(player, {}, taken, {})
	return #taken
end

local paid: { [number]: boolean } = {} -- orb paga nunca vem no PULL: a oferta só abre para quem encosta nela
for i, tier in OrbConfig.Tiers do
	paid[i] = tier.Paid == true or nil
end

-- PULL: puxa até `limit` orbs do dono que `inside` aceita. Mesmo ganho de encostar nelas; o cliente faz o voo.
function OrbService.pull(player: Player, inside: (number, number) -> boolean, limit: number)
	local field = fields[player]
	if field == nil or not player:GetAttribute("InMatch") or player:GetAttribute("Hp") == 0 then
		return
	end
	local taken, tiers = Orbs.takeWhere(field, inside, paid, limit)
	if #taken > 0 then
		reward(player, stateOf(player), (player:GetAttribute("TornadoLevel") :: number?) or 1, taken, tiers)
		remote():FireClient(player, {}, taken, {})
	end
end

-- Some com as raras que venceram e, no relógio, põe outra num ponto qualquer do mapa até ter RareCount.
local function rareStep()
	for i = #rares, 1, -1 do
		local r = rares[i]
		if r.Holder and (r.Holder.Parent == nil or now() > r.HeldUntil) then
			r.Holder = nil
		end
		if r.Holder == nil and now() > r.Until then
			for player in r.Seen do
				remote():FireClient(player, {}, {}, { r.Id })
			end
			table.remove(rares, i)
			nextRare = now() + bcfg.RareEvery
		end
	end
	if #rares >= bcfg.RareCount or now() < nextRare then
		return
	end
	local t = bcfg.RareTiers[rareCount % #bcfg.RareTiers + 1] -- alterna os tipos
	local tier = OrbConfig.Tiers[t]
	local layout = CityService.layout()
	if product(tier) == 0 or layout == nil then
		return
	end
	local playing = false
	for player in fields do
		playing = playing or player:GetAttribute("InMatch") == true
	end
	if not playing then
		return
	end
	local halfX = layout.Grid.Width * CityConfig.CellSize / 2
	local halfZ = layout.Grid.Depth * CityConfig.CellSize / 2
	for _ = 1, bcfg.RareTries do
		local x, z = rng:NextNumber(-halfX, halfX), rng:NextNumber(-halfZ, halfZ)
		local y = free(x, z, tier.Size)
		for _, other in rares do
			if (x - other.X) ^ 2 + (z - other.Z) ^ 2 < bcfg.RareApart ^ 2 then
				y = nil
			end
		end
		if y then
			rareCount += 1
			table.insert(rares, {
				Id = -rareCount,
				Tier = t,
				X = x,
				Y = y,
				Z = z,
				Until = now() + bcfg.RareLife,
				Seen = {},
				Blocked = {},
				Holder = nil,
				HeldUntil = 0,
			})
			nextRare = now() + bcfg.RareStagger
			Remotes.event(Remotes.Names.Events.OrbAlert):FireAllClients(x, z, t)
			return
		end
	end
end

-- O jogador encosta numa rara: ela some do chão enquanto a janela de compra está aberta.
local function touchRare(
	player: Player,
	st: BuffState,
	r: Rare,
	pos: Vector3,
	radius: number,
	level: number,
	added: { number },
	taken: { number }
)
	if r.Holder then
		return
	end
	if not r.Seen[player] then
		r.Seen[player] = true
		push(added, r.Id, r.X, r.Y, r.Z, r.Tier)
	end
	local magnet = (player:GetAttribute("PerkOrbReach") :: number?) or 0
	local reach = radius + OrbConfig.Reach + magnet + extra[r.Tier]
	if (pos.X - r.X) ^ 2 + (pos.Z - r.Z) ^ 2 > reach * reach then
		r.Blocked[player] = nil
	elseif not r.Blocked[player] and player:GetAttribute("Hp") ~= 0 then
		r.Blocked[player] = true
		r.Holder, r.HeldUntil = player, now() + bcfg.RareHold
		for other in r.Seen do
			if other ~= player then
				remote():FireClient(other, {}, {}, { r.Id })
			end
		end
		table.clear(r.Seen) -- quando voltar, todos recebem de novo (sem aviso)
		st.LastOffer = -math.huge -- a rara sempre oferece, mesmo com oferta recente
		reward(player, st, level, { r.Id }, { r.Tier })
		table.insert(taken, r.Id)
	end
end

local function step()
	rareStep()
	for player, field in fields do
		if player.Parent == nil then
			fields[player] = nil
			continue
		end
		if not player:GetAttribute("InMatch") then
			clear(player, field)
			for _, r in rares do
				if r.Seen[player] then -- volta a desenhar quando voltar à partida
					r.Seen[player] = nil
					remote():FireClient(player, {}, {}, { r.Id })
				end
			end
			continue
		end
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil then
			continue
		end
		local st = stateOf(player)
		expireBuffs(player, st)
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local radius = Tornado.radius(cfg, level)
		local pos = root.Position
		local taken: { number } = {}
		if player:GetAttribute("Hp") ~= 0 then -- morto (PvP) não pega nada até renascer
			local tiers
			local magnet = (player:GetAttribute("PerkOrbReach") :: number?) or 0 -- VIP: ímã de orbs
			taken, tiers = Orbs.take(field, pos.X, pos.Z, radius + OrbConfig.Reach + magnet, extra)
			reward(player, st, level, taken, tiers)
		end
		local dropped = Orbs.prune(field, pos.X, pos.Z, radius + OrbConfig.Despawn)
		local added: { number } = {}
		stormStep(player, field, st, pos, added, dropped)
		for _, r in rares do
			touchRare(player, st, r, pos, radius, level, added, taken)
		end
		for _ = 1, OrbConfig.ClustersPerTick do
			if field.Count + OrbConfig.Cluster.Min > OrbConfig.Count then
				break
			end
			spawnCluster(field, st, pos.X, pos.Z, radius, added)
		end
		if #added > 0 or #taken > 0 or #dropped > 0 then
			remote():FireClient(player, added, taken, dropped)
		end
	end
end

-- Quem quer saber de orbs pegas (metas do dia): (jogador, quantas). (a lista fica no topo: step() usa)
function OrbService.onTake(callback: (Player, number) -> ())
	table.insert(takeListeners, callback)
end

function OrbService.onBuff(callback: (Player) -> ())
	table.insert(buffListeners, callback)
end

function OrbService.start()
	remote().OnServerEvent:Connect(function(player: Player)
		if fields[player] == nil then -- pedido repetido não reinicia (nem ganha orbs extras)
			fields[player] = Orbs.new()
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		fields[player] = nil
		states[player] = nil
		for _, r in rares do
			r.Seen[player] = nil
			r.Blocked[player] = nil
			if r.Holder == player then
				r.Holder = nil
			end
		end
	end)
	Remotes.event(Remotes.Names.Events.OrbDecline).OnServerEvent:Connect(function(player: Player)
		for _, r in rares do
			if r.Holder == player then
				r.Holder = nil
			end
		end
	end)
	Grants.register("OrbBuff", function(player: Player, grant: Grants.Reward): string
		return OrbService.grantBuff(player, grant.Id or "")
	end)
	Loop.every("OrbService", OrbConfig.Tick, step)
end

return OrbService
