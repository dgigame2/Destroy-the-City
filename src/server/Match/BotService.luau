--!strict
-- Bots de tornado: completam BotConfig.Rivals tornados além do jogador; cada jogador real que entra tira um.
-- O servidor manda em tudo: a raiz de cada bot é uma peça solta com dono de rede do servidor (o Roblox interpola no
-- cliente) movida por LinearVelocity. Vida, dano e morte são os do PvpService; o desenho é o mesmo dos jogadores
-- (TornadoClient, pela lista Shared/Tornadoes). Farmam como um jogador: vão de construção
-- em construção, usam o PULL, ganham XP e sobem de nível (até Bots.cap). Não têm save e não usam skill nem objeto.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bots = require(Shared.Logic.Bots)
local BotConfig = require(Shared.Config.BotConfig)
local FarmSpot = require(Shared.Logic.FarmSpot)
local MatchConfig = require(Shared.Config.MatchConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Pvp = require(Shared.Logic.Pvp)
local PvpConfig = require(Shared.Config.PvpConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Tornadoes = require(Shared.Tornadoes)

local CityService = require(script.Parent.CityService)
local PvpService = require(script.Parent.PvpService)
local TornadoService = require(script.Parent.TornadoService)
local Loop = require(script.Parent.Parent.Loop)

local BotService = {}

local cfg = BotConfig
local tcfg = TornadoConfig :: Tornado.Config
local pcfg = PvpConfig :: Pvp.Config
local TURNS = { 0, 40, -40, 80, -80, 130, -130, 180 } -- graus: desvio da borda do mapa e da SAFE ZONE

type Bot = {
	Slot: number,
	Role: Bots.Role,
	Model: Model,
	Root: BasePart,
	Motor: LinearVelocity,
	Mind: Bots.Mind,
	Prey: Player?, -- quem ele está perseguindo agora
	Goal: Vector3?,
	Target: number?, -- construção que ele está derrubando (Goal = onde ela fica)
	Skip: number?, -- a que ele largou por demorar
	Since: number, -- quando escolheu o Goal
	NextPull: number, -- próximo PULL do farm
	Xp: number,
	NextAttack: number,
	Push: Vector3,
	PushUntil: number,
}

local bots: { [number]: Bot } = {}
local respawnAt: { [number]: number } = {}
local folder: Folder
local calmUntil: { [Player]: number } = {} -- acabou de ser perseguido: descanso (cfg.Grace)
local lastMove: { [Player]: { Pos: Vector3, At: number } } = {}

local function open(x: number, z: number): number?
	return if CityService.inSafeZone(x, z) then nil else CityService.groundAt(x, z)
end

-- Ponto livre a uma distância do jogador (nil = não achou desta vez).
local function spotNear(center: Vector3): Vector3?
	for _ = 1, cfg.Spawn.Tries do
		local a = math.random() * math.pi * 2
		local d = cfg.Spawn.Min + math.random() * (cfg.Spawn.Max - cfg.Spawn.Min)
		local x, z = center.X + math.cos(a) * d, center.Z + math.sin(a) * d
		local y = open(x, z)
		if y then
			return Vector3.new(x, y + TornadoConfig.RootToGround, z)
		end
	end
	return nil
end

local function remove(slot: number)
	local bot = bots[slot]
	if bot then
		bots[slot] = nil
		PvpService.removeBot(bot.Model :: any)
		bot.Model:Destroy()
	end
end

local function spawn(slot: number, owner: Player, at: Vector3, mind: Bots.Mind?)
	local role = cfg.Roles[slot] :: Bots.Role
	local model = Instance.new("Model")
	model.Name = cfg.Names[slot]
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CollisionGroup = "Tornado"
	root.CFrame = CFrame.new(at)
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local motor = Instance.new("LinearVelocity")
	motor.Attachment0 = attachment
	motor.RelativeTo = Enum.ActuatorRelativeTo.World
	motor.MaxForce = math.huge
	motor.VectorVelocity = Vector3.zero
	motor.Parent = root
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("BotId", slot) -- pequeno e positivo: nunca é o UserId de quem joga
	model:SetAttribute("Rebirths", (owner:GetAttribute("Rebirths") :: number?) or 0)
	model:SetAttribute("TornadoLevel", Bots.level(cfg, role, PvpService.levelOf(owner), math.random()))
	model:SetAttribute("TutorialDone", true)
	model:SetAttribute("InMatch", true)
	PvpService.addBot(model :: any, cfg.Shield)
	model.Parent = folder
	root:SetNetworkOwner(nil)
	bots[slot] = {
		Slot = slot,
		Role = role,
		Model = model,
		Root = root,
		Motor = motor,
		Mind = mind or { Mode = "Wander", Since = 0, RestUntil = 0 } :: Bots.Mind,
		Prey = nil,
		Goal = nil,
		Target = nil,
		Skip = nil,
		Since = 0,
		NextPull = 0,
		Xp = 0,
		NextAttack = 0,
		Push = Vector3.zero,
		PushUntil = 0,
	}
end

-- Jogadores vivos com há quanto tempo estão parados.
local function watchPlayers(now: number): { [Player]: number }
	local still = {}
	for _, player in Players:GetPlayers() do
		local root = if PvpService.alive(player) then PvpService.rootOf(player) else nil
		if root then
			local seen = lastMove[player]
			if seen == nil or (root.Position - seen.Pos).Magnitude > cfg.IdleStuds then
				seen = { Pos = root.Position, At = now }
				lastMove[player] = seen
			end
			still[player] = now - (seen :: any).At
		end
	end
	return still
end

-- Um bot de cada vez: outro já está perseguindo este jogador?
local function hunted(player: Player, by: Bot): boolean
	for _, other in bots do
		if other ~= by and other.Prey == player then
			return true
		end
	end
	return false
end

-- Alvo: fraco foge do jogador mais perto; os outros só olham para quem pode ser atacado (Logic/Bots e a trava do PvP).
local function targetOf(bot: Bot, still: { [Player]: number }): (Player?, number?)
	local best, bestDist = nil, math.huge
	for player, seconds in still do
		local allowed = bot.Role == "Weak"
			or (
				Bots.canTarget(cfg, PvpService.levelOf(player), PvpService.shielded(player), seconds)
				and (bot.Prey == player or os.clock() >= (calmUntil[player] or 0))
				and not hunted(player, bot)
				and PvpService.fair(player, bot.Model :: any)
			)
		if allowed then
			local d = ((PvpService.rootOf(player) :: BasePart).Position - bot.Root.Position) * Vector3.new(1, 0, 1)
			if d.Magnitude < bestDist then
				best, bestDist = player, d.Magnitude
			end
		end
	end
	return best, if best then bestDist else nil
end

local function steer(from: Vector3, dir: Vector3, ahead: number): Vector3
	for _, turn in TURNS do
		local d = CFrame.Angles(0, math.rad(turn), 0) * dir
		if open(from.X + d.X * ahead, from.Z + d.Z * ahead) then
			return d
		end
	end
	return Vector3.zero
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

local function playerNear(x: number, z: number, reach: number): boolean
	for _, player in Players:GetPlayers() do
		local root = PvpService.rootOf(player)
		if root and (root.Position.X - x) ^ 2 + (root.Position.Z - z) ^ 2 < reach * reach then
			return true
		end
	end
	return false
end

-- Construção mais perto que este nível quebra, longe de jogadores e que nenhum outro bot escolheu.
local function farmTarget(bot: Bot, pos: Vector3, level: number, home: Vector3): (number?, Vector3?)
	local layout = CityService.layout()
	if layout == nil then
		return nil, nil
	end
	local form = Tornado.form(tcfg, level)
	for _, id in CityService.query(pos.X, pos.Z, cfg.Farm.Look, cfg.Farm.Max) do
		local info, template = CityService.info(id), CityService.templateOf(id)
		if id == bot.Skip or info == nil or template == nil then
			continue
		end
		if not FarmSpot.breakable(MatchConfig.Resistance, TutorialConfig.Spawn, info, template, level, form) then
			continue
		end
		local p = layout.Placements[id]
		local taken = false
		for _, other in bots do
			taken = taken or (other ~= bot and other.Target == id)
		end
		if
			not taken
			and not CityService.inSafeZone(p.X, p.Z)
			and (p.X - home.X) ^ 2 + (p.Z - home.Z) ^ 2 < (cfg.Leash * 0.8) ^ 2
			and not playerNear(p.X, p.Z, cfg.Farm.Avoid)
		then
			return id, Vector3.new(p.X, pos.Y, p.Z)
		end
	end
	return nil, nil
end

-- Direção e velocidade (fração da do jogador) de quem está farmando.
local function farm(
	bot: Bot,
	pos: Vector3,
	level: number,
	radius: number,
	home: Vector3?,
	now: number
): (Vector3, number)
	local state = CityService.state()
	local id = bot.Target
	if id and ((state and state.Dead[id]) or now - bot.Since > cfg.Farm.GiveUp) then
		bot.Skip = id
		bot.Target, bot.Goal, id = nil, nil, nil
	elseif id == nil and bot.Goal and ((bot.Goal - pos).Magnitude < 15 or now - bot.Since > cfg.Farm.GiveUp) then
		bot.Goal = nil
	end
	if bot.Goal == nil and home then
		bot.Target, bot.Goal = farmTarget(bot, pos, level, home)
		if bot.Goal == nil then -- nada para quebrar por perto: anda até outro ponto
			bot.Goal = spotNear(home)
		end
		bot.Since = now
	end
	local goal = bot.Goal
	if goal == nil then
		return Vector3.zero, 0
	end
	local to = (goal - pos) * Vector3.new(1, 0, 1)
	if bot.Target and to.Magnitude < radius * 0.6 then -- em cima dela: roda em volta até cair
		return flat(Vector3.new(-to.Z, 0, to.X)), cfg.Farm.Orbit
	end
	return flat(to), cfg.Speed.Wander
end

local function drive(bot: Bot, owner: Player, still: { [Player]: number }, now: number, dt: number)
	local model: Player = bot.Model :: any
	local pos = bot.Root.Position
	local ownerRoot = PvpService.rootOf(owner)
	local level = PvpService.levelOf(model)
	local ownerLevel = PvpService.levelOf(owner)
	local radius = Tornado.radius(tcfg, level)
	local sight = Bots.sight(cfg, radius)
	local target, distance = targetOf(bot, still)
	local mode = Bots.think(cfg, bot.Role, bot.Mind, now, distance, sight)
	local prey = if mode == "Chase" then target else nil
	if bot.Prey and bot.Prey ~= prey then
		calmUntil[bot.Prey] = now + cfg.Grace
	end
	bot.Prey = prey

	if ownerRoot then
		local away = (ownerRoot.Position - pos).Magnitude
		-- o jogador mudou de nível ou deu rebirth: sem ninguém por perto, o bot acompanha
		local wanted = Bots.level(cfg, bot.Role, ownerLevel, 0)
		local rebirths = (owner:GetAttribute("Rebirths") :: number?) or 0
		local stale = math.abs(level - wanted) > 1 or rebirths ~= model:GetAttribute("Rebirths")
		if away > cfg.Leash or (stale and mode == "Wander" and away > sight) then
			local spot = spotNear(ownerRoot.Position)
			if spot then
				remove(bot.Slot)
				spawn(bot.Slot, owner, spot, bot.Mind) -- o descanso depois de uma perseguição continua valendo
			end
			return
		end
	end

	local walk = Tornado.walkSpeed(tcfg, ownerLevel, (owner:GetAttribute("Rebirths") :: number?) or 0)
	local strike = 0 -- segundos de dano extra do PULL na cidade
	local dir, speed = Vector3.zero, walk * cfg.Speed[bot.Role]
	local targetRoot = target and PvpService.rootOf(target)
	if mode ~= "Wander" and target and targetRoot and distance then
		local to = flat(targetRoot.Position - pos)
		if mode == "Flee" then
			dir = -to
		else
			-- colado: dá a volta em vez de ficar parado dentro do jogador
			dir = if distance > radius then to else Vector3.new(-to.Z, 0, to.X)
			local theirs = Tornado.radius(tcfg, PvpService.levelOf(target))
			if
				now >= bot.NextAttack
				and Pvp.burstHits(pcfg, pos.X, pos.Z, targetRoot.Position.X, targetRoot.Position.Z, radius, theirs, 0)
			then
				bot.NextAttack = now + cfg.Attack[bot.Role]
				PvpService.botPull(model, to.X, to.Z)
			end
		end
	else
		local share
		dir, share = farm(bot, pos, level, radius, if ownerRoot then ownerRoot.Position else nil, now)
		speed = walk * share
		if
			bot.Target
			and now >= bot.NextPull
			and ((bot.Goal :: Vector3) - pos).Magnitude < radius * 2
			and not playerNear(pos.X, pos.Z, sight)
		then
			bot.NextPull = now + cfg.Farm.Pull
			strike = pcfg.Burst.CitySeconds
			PvpService.botPull(model, dir.X, dir.Z)
		end
	end
	local clear = steer(pos, dir, 10 + radius)
	if dir ~= Vector3.zero and clear == Vector3.zero then
		bot.Goal, bot.Target = nil, nil
	end
	dir = clear
	local push = if now < bot.PushUntil then bot.Push else Vector3.zero
	local floor = (CityService.groundAt(pos.X, pos.Z) or pos.Y - TornadoConfig.RootToGround)
		+ TornadoConfig.RootToGround
	bot.Motor.VectorVelocity = dir * speed + push + Vector3.new(0, math.clamp((floor - pos.Y) * 6, -40, 40), 0)
	local rebirths = (model:GetAttribute("Rebirths") :: number?) or 0
	bot.Xp += TornadoService.wreck(pos.X, pos.Z, level, rebirths, cfg.Farm.Rate * dt + strike)
	local cap = math.max(level, Bots.cap(cfg, bot.Role, ownerLevel))
	local grown, rest = Bots.grow(level, bot.Xp, cap, function(at)
		return Tornado.xpToNext(tcfg, at)
	end)
	bot.Xp = rest
	if grown ~= level then
		PvpService.levelBot(model, grown)
	end
end

local function step(dt: number)
	local now = os.clock()
	local ready = {} -- quem já está jogando (na tela de carregamento não conta)
	for _, player in Players:GetPlayers() do
		if PvpService.alive(player) and PvpService.loaded(player) then
			table.insert(ready, player)
		end
	end
	local want = Bots.count(cfg, #Players:GetPlayers())
	if #ready == 0 then
		if #Players:GetPlayers() == 0 then
			want = 0
		else -- todos mortos ou carregando: os bots param onde estão
			for _, bot in bots do
				bot.Motor.VectorVelocity = Vector3.zero
			end
			return
		end
	end
	local still = watchPlayers(now)
	for slot = 1, #cfg.Roles do
		local bot = bots[slot]
		if slot > want then
			remove(slot)
			continue
		end
		local owner = ready[(slot - 1) % #ready + 1]
		if bot and ((bot.Model:GetAttribute("Hp") :: number?) or 0) <= 0 then
			remove(slot)
			respawnAt[slot] = now + cfg.Respawn
		elseif bot then
			drive(bot, owner, still, now, dt)
		elseif now >= (respawnAt[slot] or 0) then
			local root = PvpService.rootOf(owner)
			local spot = root and spotNear(root.Position)
			if spot then
				spawn(slot, owner, spot)
			end
		end
	end
end

function BotService.start()
	folder = Instance.new("Folder")
	folder.Name = Tornadoes.Folder
	folder.Parent = Workspace
	PvpService.onPull(function(player)
		local seen = lastMove[player]
		if seen then
			seen.At = os.clock() -- usou o PULL: não está parado
		end
	end)
	PvpService.onBotKnock(function(model, vx, vz, seconds)
		for _, bot in bots do
			if bot.Model == model :: any then
				bot.Push = Vector3.new(vx, 0, vz)
				bot.PushUntil = os.clock() + math.max(seconds, cfg.Tick)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastMove[player] = nil
		calmUntil[player] = nil
	end)
	Loop.every("BotService", cfg.Tick, step)
end

return BotService
