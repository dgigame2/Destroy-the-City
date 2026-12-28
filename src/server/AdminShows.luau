--!strict
-- Shows dos eventos ADMIN COW PARTY, SHARK ATTACK, METEOR STORM e SHARK & COW PARTY (números em MonetizationConfig.Admin).
-- O servidor sorteia onde cai, derruba/paga e avisa o cliente (AdminFx) só para desenhar.
-- Os pontos saem em construções sorteadas pelo mapa inteiro; todos os jogadores veem os mesmos.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminDrop = require(Shared.Logic.AdminDrop)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Wind = require(Shared.Logic.Wind)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)

local CityService = require(script.Parent.Match.CityService)
local PlayerData = require(script.Parent.PlayerData)

local AdminShows = {}
local drop = MonetizationConfig.EventDrop

-- ligados pelo init.server (requerer TornadoService/OrbService aqui fecharia um ciclo com AdminEvents)
AdminShows.giveXpBar = nil :: ((Player, number) -> number)?
AdminShows.giveXpBuff = nil :: ((Player, number, number) -> ())?

local TICK = 0.25 -- s entre as voltas do laço das poças
local SHARK_HITS = 4 -- construções derrubadas quando o tubarão cai
local METEOR_HITS = 4 -- idem por meteoro (são muitos: não limpar a cidade dos jogadores)
local KILL_DAMAGE = 1e9 -- derruba qualquer construção (evento pago; sem XP para ninguém)

local rng = Random.new()

type Def = { [string]: any }

local function fire(kind: string, x: number, z: number, x2: number, z2: number, seconds: number)
	Remotes.event(Remotes.Names.Events.AdminFx):FireAllClients(kind, x, z, x2, z2, seconds)
end

local function players(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InMatch") == true and player.Character then
			table.insert(list, player)
		end
	end
	return list
end

local function rootOf(player: Player): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function groundY(x: number, z: number): number
	return CityService.groundAt(x, z) or 0
end

local function smash(x: number, z: number, radius: number, limit: number)
	for _, id in CityService.query(x, z, radius, limit) do
		CityService.hit(id, KILL_DAMAGE, nil)
	end
end

-- Cada show roda até acabar o tempo do evento (`untilAt()`, os.time; comprar de novo estende).
local function loop(def: Def, untilAt: () -> number, step: (Def, () -> number) -> ())
	task.spawn(function()
		while os.time() < untilAt() do
			step(def, untilAt)
			task.wait(def.Every)
		end
	end)
end

-- construção sorteada fora da zona segura (nil se o mapa não carregou)
local function cityPoint(): Vector3?
	local layout = CityService.layout()
	if layout == nil or #layout.Placements == 0 then
		return nil
	end
	for _ = 1, 20 do
		local place = layout.Placements[rng:NextInteger(1, #layout.Placements)]
		if not CityService.inSafeZone(place.X, place.Z) then
			return Vector3.new(place.X, groundY(place.X, place.Z), place.Z)
		end
	end
	return nil
end

-- ponto longe (`apart`) dos já escolhidos; depois de 20 tentativas aceita o que vier
local function spread(taken: { Vector3 }, apart: number): Vector3?
	local at: Vector3? = nil
	for _ = 1, 20 do
		at = cityPoint()
		local near = false
		for _, other in taken do
			near = near or (at ~= nil and (other - at).Magnitude < apart)
		end
		if not near then
			break
		end
	end
	if at then
		table.insert(taken, at)
	end
	return at
end

-- Um prêmio para quem foi atingido (`id` = "Cow", "Shark" ou "Meteor").
local function award(player: Player, id: string)
	local w = PlayerData.wind(player)
	if w == nil then
		return
	end
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local kind = AdminDrop.reward(
		function()
			return rng:NextNumber()
		end,
		drop,
		w.Owned[id] ~= nil,
		Wind.unlocked(WindConfig :: any, (player:GetAttribute("ObjectRank") :: number?) or 0),
		Wind.gearsUnlocked(WindConfig :: any, rebirths)
	)
	local text = ""
	if kind == "Object" then
		Wind.addCopy(WindConfig :: any, w, id)
		PlayerData.publishWind(player)
		task.spawn(PlayerData.save, player) -- item permanente: salva já
		Remotes.event(Remotes.Names.Events.RewardGranted):FireClient(
			player,
			`You got {string.upper(id)}!`,
			if id == "Cow" then "🐮" elseif id == "Shark" then "🦈" else "☄️"
		)
		return
	elseif kind == "Gears" then
		w.Gears += drop.Gears
		PlayerData.publishWind(player)
		text = `+{drop.Gears} GEARS`
	elseif kind == "Scrap" then
		w.Scrap += drop.Scrap
		PlayerData.publishWind(player)
		text = `+{drop.Scrap} SCRAP`
	elseif kind == "XpBar" and AdminShows.giveXpBar then
		text = `+{AdminShows.giveXpBar(player, drop.XpBar)} XP`
	elseif kind == "XpBuff" and AdminShows.giveXpBuff then
		AdminShows.giveXpBuff(player, drop.XpMult, drop.XpSeconds)
		text = `XP x{drop.XpMult} FOR {drop.XpSeconds}s`
	end
	if text ~= "" then
		Remotes.event(Remotes.Names.Events.AdminReward):FireClient(player, text)
	end
end

local function inside(player: Player, x: number, z: number, radius: number): boolean
	local pos = rootOf(player)
	return pos ~= nil and (Vector2.new(pos.X, pos.Z) - Vector2.new(x, z)).Magnitude <= radius
end

local function cow(def: Def, untilAt: () -> number)
	local taken: { Vector3 } = {}
	for _ = 1, def.Count do
		local at = spread(taken, drop.CowRadius * 2)
		if at == nil then
			return
		end
		fire("Cow", at.X, at.Z, at.Y, untilAt() - os.time(), drop.Fall) -- a vaca fica até o fim do evento
		task.delay(drop.Fall, function()
			for _, player in players() do
				if inside(player, at.X, at.Z, drop.CowRadius) then
					award(player, "Cow")
				end
			end
		end)
	end
end

local function meteor(def: Def)
	local taken: { Vector3 } = {}
	for i = 1, def.Count do
		local at = spread(taken, drop.MeteorRadius * 2)
		if at == nil then
			return
		end
		-- escalonados para chover em vez de cair tudo junto
		task.delay((i - 1) * def.Every / def.Count, function()
			fire("Meteor", at.X, at.Z, at.Y, 0, drop.MeteorFall)
			task.delay(drop.MeteorFall, function()
				for _, player in players() do
					if inside(player, at.X, at.Z, drop.MeteorRadius) then
						award(player, "Meteor")
					end
				end
				smash(at.X, at.Z, def.Radius, METEOR_HITS)
			end)
		end)
	end
end

-- Poças de tubarão: andam pela cidade em trechos retos; o cliente desenha a partir do atributo "AdminSharkPools".
type Pool = {
	Id: number,
	From: Vector3,
	To: Vector3,
	Start: number, -- GetServerTimeNow
	Duration: number,
	Radius: number,
	UntilAt: () -> number,
	Born: number, -- início do anel (GetServerTimeNow)
	Turn: number, -- volta do anel já conferida
}
local pools: { Pool } = {}
local ticking = false
local lastPoolId = 0

local function centerOf(pool: Pool): Vector3
	return pool.From:Lerp(pool.To, AdminDrop.progress(pool.Start, pool.Duration, Workspace:GetServerTimeNow()))
end

local function publishPools()
	local list = {}
	for _, pool in pools do
		local a, b = pool.From, pool.To
		table.insert(list, { pool.Id, a.X, a.Y, a.Z, b.X, b.Y, b.Z, pool.Start, pool.Duration, pool.Born })
	end
	ReplicatedStorage:SetAttribute("AdminSharkPools", HttpService:JSONEncode(list))
end

-- novo trecho, de onde a poça está até outro ponto da cidade
local function steer(pool: Pool)
	local from = centerOf(pool)
	local to = cityPoint() or from
	pool.From, pool.To = from, to
	pool.Start = Workspace:GetServerTimeNow()
	pool.Duration = math.max((to - from).Magnitude / drop.PoolSpeed, 1)
end

local function addPools(def: Def, untilAt: () -> number)
	local taken: { Vector3 } = {}
	for _, pool in pools do
		table.insert(taken, centerOf(pool))
	end
	for _ = 1, def.Pools do
		local at = spread(taken, drop.SharkRadius * 2)
		if at == nil then
			break
		end
		lastPoolId += 1
		local pool: Pool = {
			Id = lastPoolId,
			From = at,
			To = at,
			Start = 0,
			Duration = 0,
			Radius = def.Radius,
			UntilAt = untilAt,
			Born = Workspace:GetServerTimeNow(),
			Turn = 0,
		}
		steer(pool)
		table.insert(pools, pool)
	end
	publishPools()
end

-- O anel fechou: o tubarão pula no meio da poça e quem estava dentro ganha um prêmio.
local function jump(pool: Pool)
	local at = centerOf(pool)
	local winners: { Player } = {}
	for _, player in players() do
		if inside(player, at.X, at.Z, drop.SharkRadius) then
			table.insert(winners, player)
		end
	end
	fire("SharkJump", at.X, at.Z, at.Y, 0, drop.Jump)
	task.delay(drop.Jump, function()
		smash(at.X, at.Z, pool.Radius, SHARK_HITS)
		for _, player in winners do
			if player.Parent then
				award(player, "Shark")
			end
		end
	end)
end

local function tickSharks()
	while #pools > 0 do
		task.wait(TICK)
		local changed = false
		for i = #pools, 1, -1 do
			local pool = pools[i]
			local now = Workspace:GetServerTimeNow()
			if os.time() >= pool.UntilAt() then
				table.remove(pools, i)
				changed = true
				continue
			end
			local turn = AdminDrop.cycle(pool.Born, drop.Charge, now)
			if turn > pool.Turn then
				pool.Turn = turn
				jump(pool)
			end
			if AdminDrop.progress(pool.Start, pool.Duration, now) >= 1 then
				steer(pool)
				changed = true
			end
		end
		if changed then
			publishPools()
		end
	end
	ticking = false
end

local STEPS: { [string]: (Def, () -> number) -> () } = { Cow = cow, Meteor = meteor, Party = cow }

-- Chamado por AdminEvents quando um evento novo liga; `untilAt()` = fim do evento (os.time).
function AdminShows.start(def: Def, untilAt: () -> number)
	if def.Pools then
		addPools(def, untilAt)
		if not ticking and #pools > 0 then
			ticking = true
			task.spawn(tickSharks)
		end
	end
	local step = STEPS[def.Kind]
	if step then
		loop(def, untilAt, step)
	end
end

return AdminShows
