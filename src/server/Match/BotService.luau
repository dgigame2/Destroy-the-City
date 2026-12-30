--!strict
-- Bots de tornado: completam BotConfig.Rivals tornados além do jogador; cada jogador real que entra tira um.
-- O servidor manda em tudo: a raiz de cada bot é uma peça solta com dono de rede do servidor (o Roblox interpola no
-- cliente) movida por LinearVelocity. Vida, dano e morte são os do PvpService; o desenho é o mesmo dos jogadores
-- (TornadoClient, pela lista Shared/Tornadoes). Andam como um jogador: vão de construção em
-- construção pela cidade inteira, espalhados (cfg.Apart), às vezes um vai atrás de um jogador (cfg.Hunt), revidam em quem
-- bate neles. O farm não dá XP: o nível acompanha o do jogador (Bots.follow). Nunca teleportam. Não têm save e não usam skill nem objeto.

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
	Owner: Player, -- jogador de quem ele acompanha o nível
	Prey: Player?, -- quem ele está perseguindo agora
	Dir: Vector3, -- direção x velocidade do último Tick: a curva é suave
	PauseUntil: number,
	Goal: Vector3?,
	Target: number?, -- construção que ele está derrubando (Goal = onde ela fica)
	Skip: number?, -- a que ele largou por demorar
	Since: number, -- quando escolheu o Goal
	NextPull: number, -- próximo PULL do farm
	Hunting: boolean, -- o Goal é um jogador
	NextHunt: number,
	NextAttack: number,
	Push: Vector3,
	PushUntil: number,
}

local bots: { [number]: Bot } = {}
local respawnAt: { [number]: number } = {}
local folder: Folder
local calmUntil: { [Player]: number } = {} -- acabou de ser perseguido: descanso (cfg.Hunt.Grace)
local lastMove: { [Player]: { Pos: Vector3, At: number } } = {}
local names: { [number]: string } = {} -- por vaga: quem morre volta com o mesmo nome

local function open(x: number, z: number): number?
	return if CityService.inSafeZone(x, z) then nil else CityService.groundAt(x, z)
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

local function nearestBot(x: number, z: number, except: Bot?): number
	local best = math.huge
	for _, other in bots do
		if other ~= except then
			local p = other.Root.Position
			best = math.min(best, math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2))
		end
	end
	return best
end

-- Construção sorteada no mapa inteiro que este nível quebra, longe dos outros bots (Bots.spread) e fora da vista dos
-- jogadores. `from` = de onde o bot vai andando (nil = nascendo). nil = não achou desta vez.
local function farSpot(level: number, from: Vector3?, bot: Bot?): Vector3?
	local layout, state = CityService.layout(), CityService.state()
	if layout == nil or state == nil then
		return nil
	end
	local form = Tornado.form(tcfg, level)
	local best, bestScore = nil, -math.huge
	for _ = 1, cfg.Spawn.Tries do
		local id = math.random(#layout.Placements)
		local p, info, template = layout.Placements[id], CityService.info(id), CityService.templateOf(id)
		if p.Removed or state.Dead[id] or info == nil or template == nil then
			continue
		end
		if not FarmSpot.breakable(MatchConfig.Resistance, TutorialConfig.Spawn, info, template, level, form) then
			continue
		end
		local y = open(p.X, p.Z)
		if y and not playerNear(p.X, p.Z, cfg.Spawn.Min) then
			local travel = if from then math.sqrt((from.X - p.X) ^ 2 + (from.Z - p.Z) ^ 2) else 0
			local score = Bots.spread(cfg, nearestBot(p.X, p.Z, bot), travel)
			if score > bestScore then
				best, bestScore = Vector3.new(p.X, y + TornadoConfig.RootToGround, p.Z), score
			end
		end
	end
	return best
end

local function pickName(slot: number): string
	local name = names[slot]
	while name == nil do
		local pick = cfg.Names[math.random(#cfg.Names)]
		if not table.find(names, pick) then
			name = pick
			names[slot] = pick
		end
	end
	return name :: string
end

local function huntPause(): number
	return cfg.Hunt.Every.Min + math.random() * (cfg.Hunt.Every.Max - cfg.Hunt.Every.Min)
end

local function remove(slot: number, dead: boolean?)
	local bot = bots[slot]
	if bot then
		bots[slot] = nil
		PvpService.removeBot(bot.Model :: any)
		if dead then -- o cliente ainda precisa achar o corpo para o KillFx engolir
			bot.Root.Anchored = true
			task.delay(cfg.BodySeconds, function()
				bot.Model:Destroy()
			end)
		else
			bot.Model:Destroy()
		end
	end
end

-- Rebirths que o bot mostra: os do jogador, ou os que o nível dele exige (o forte passa do teto de quem não fez rebirth).
local function rebirthsOf(owner: Player, level: number): number
	return math.max((owner:GetAttribute("Rebirths") :: number?) or 0, Tornado.rebirthsFor(tcfg, level))
end

local function wantedLevel(role: Bots.Role, owner: Player): number
	return Bots.level(cfg, role, PvpService.levelOf(owner), tcfg.Infinite.MaxLevel)
end

local function spawn(slot: number, owner: Player, at: Vector3, level: number)
	local role = cfg.Roles[slot] :: Bots.Role
	local model = Instance.new("Model")
	model.Name = pickName(slot)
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
	model:SetAttribute("Rebirths", rebirthsOf(owner, level))
	model:SetAttribute("TornadoLevel", level)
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
		Mind = { Mode = "Wander", Since = 0, RestUntil = 0 } :: Bots.Mind,
		Owner = owner,
		Prey = nil,
		Dir = Vector3.zero,
		PauseUntil = 0,
		Goal = nil,
		Target = nil,
		Skip = nil,
		Since = 0,
		NextPull = 0,
		Hunting = false,
		NextHunt = os.clock() + huntPause(),
		NextAttack = 0,
		Push = Vector3.zero,
		PushUntil = 0,
	}
end

-- Segundos sem andar nem usar o PULL.
local function stillFor(player: Player, position: Vector3): number
	local now, seen = os.clock(), lastMove[player]
	if seen == nil or (position - seen.Pos).Magnitude > cfg.Hunt.IdleStuds then
		seen = { Pos = position, At = now }
		lastMove[player] = seen
	end
	return now - (seen :: any).At
end

-- Um caçador de cada vez: outro bot já está atrás deste jogador?
local function hunted(player: Player, by: Bot): boolean
	for _, other in bots do
		if other ~= by and (other.Hunting or other.Prey == player) then
			return true
		end
	end
	return false
end

-- Alvo: fraco foge do jogador mais perto; os outros atacam quem bateu neles há pouco (a briga do PvpService) ou quem
-- pode ser caçado (Bots.canHunt), um bot por jogador. O forte só revida: com 20 níveis a mais ele esmagaria.
local function targetOf(bot: Bot): (Player?, number?)
	local best, bestDist = nil, math.huge
	for _, player in Players:GetPlayers() do
		local root = if PvpService.alive(player) then PvpService.rootOf(player) else nil
		if root == nil then
			continue
		end
		local still = stillFor(player, root.Position)
		local fightUntil = (bot.Model:GetAttribute(Pvp.fightKey(player.UserId)) :: number?) or 0
		local allowed = bot.Role == "Weak"
			or (
				not PvpService.shielded(player)
				and (fightUntil > Workspace:GetServerTimeNow() or bot.Prey == player or (bot.Role ~= "Strong" and Bots.canHunt(
					cfg,
					PvpService.levelOf(player),
					still
				) and os.clock() >= (calmUntil[player] or 0) and not hunted(player, bot)))
				and PvpService.fair(player, bot.Model :: any)
			)
		if allowed then
			local d = ((root :: BasePart).Position - bot.Root.Position) * Vector3.new(1, 0, 1)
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

-- Construção mais perto que este nível quebra, longe de jogadores e dos outros bots.
local function farmTarget(bot: Bot, pos: Vector3, level: number): (number?, Vector3?)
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
		if
			not CityService.inSafeZone(p.X, p.Z)
			and not playerNear(p.X, p.Z, cfg.Farm.Avoid)
			and nearestBot(p.X, p.Z, bot) >= cfg.Apart
		then
			return id, Vector3.new(p.X, pos.Y, p.Z)
		end
	end
	return nil, nil
end

-- Direção e velocidade (fração da do jogador) de quem está farmando.
-- `prey` = posição de um jogador que ele pode caçar.
local function farm(
	bot: Bot,
	pos: Vector3,
	level: number,
	radius: number,
	now: number,
	prey: Vector3?
): (Vector3, number)
	local function rest()
		bot.PauseUntil = now + cfg.Pause.Min + math.random() * (cfg.Pause.Max - cfg.Pause.Min)
	end
	local state = CityService.state()
	local id = bot.Target
	if id and ((state and state.Dead[id]) or now - bot.Since > cfg.Farm.GiveUp) then
		bot.Skip = id
		bot.Target, bot.Goal, id = nil, nil, nil
		rest()
	elseif
		id == nil
		and bot.Goal
		and (((bot.Goal - pos) * Vector3.new(1, 0, 1)).Magnitude < 15 or now - bot.Since > cfg.Travel)
	then
		bot.Goal, bot.Hunting = nil, false
		rest()
	end
	if now < bot.PauseUntil then
		return Vector3.zero, 0
	end
	if bot.Goal == nil then
		if prey and now >= bot.NextHunt then
			bot.NextHunt = now + huntPause()
			bot.Goal, bot.Hunting = prey, true -- chega andando; quando enxerga o jogador, persegue
		else
			bot.Target, bot.Goal = farmTarget(bot, pos, level)
		end
		if bot.Goal == nil then -- nada por perto, ou outro bot farma aqui: vai para outra parte do mapa
			bot.Goal = farSpot(level, pos, bot)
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

local function drive(bot: Bot, now: number, dt: number)
	local owner, model: Player = bot.Owner, bot.Model :: any
	local pos = bot.Root.Position
	local level = PvpService.levelOf(model)
	local ownerLevel = PvpService.levelOf(owner)
	local radius = Tornado.radius(tcfg, level)
	local sight = Bots.sight(cfg, radius)
	local target, distance = targetOf(bot)
	local mode = Bots.think(cfg, bot.Role, bot.Mind, now, distance, sight)
	local prey = if mode == "Chase" then target else nil
	if bot.Prey and bot.Prey ~= prey then
		calmUntil[bot.Prey] = now + cfg.Hunt.Grace
	end
	bot.Prey = prey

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
		local hunt = bot.Role ~= "Weak" and now >= bot.Mind.RestUntil and distance and distance <= cfg.Hunt.Range
		dir, share = farm(bot, pos, level, radius, now, if hunt and targetRoot then targetRoot.Position else nil)
		speed = walk * share
		if
			bot.Target
			and now >= bot.NextPull
			and ((bot.Goal :: Vector3) - pos).Magnitude < radius * 2
			and not playerNear(pos.X, pos.Z, Pvp.pullReach(pcfg, radius, 0) + Tornado.radius(tcfg, ownerLevel))
		then
			bot.NextPull = now + cfg.Farm.Pull
			strike = pcfg.Burst.CitySeconds
			PvpService.botPull(model, dir.X, dir.Z)
		end
	end
	local clear = steer(pos, dir, 10 + radius)
	if dir ~= Vector3.zero and clear == Vector3.zero then
		bot.Goal, bot.Target, bot.Hunting = nil, nil, false
	end
	dir = clear
	local push = if now < bot.PushUntil then bot.Push else Vector3.zero
	local floor = (CityService.groundAt(pos.X, pos.Z) or pos.Y - TornadoConfig.RootToGround)
		+ TornadoConfig.RootToGround
	bot.Dir = bot.Dir:Lerp(dir * speed, cfg.Turn)
	bot.Motor.VectorVelocity = bot.Dir + push + Vector3.new(0, math.clamp((floor - pos.Y) * 6, -40, 40), 0)
	local rebirths = (model:GetAttribute("Rebirths") :: number?) or 0
	TornadoService.wreck(pos.X, pos.Z, level, rebirths, cfg.Farm.Rate * dt + strike)
end

-- O jogador mudou de nível ou deu rebirth: os bots acompanham no lugar onde estão, um de cada vez e com uma espera antes
-- de cada um. Quem está fugindo ou perseguindo fica para depois.
local growAt: number? = nil
local function grow(now: number)
	local late: { Bot } = {}
	local behind = 0
	for _, bot in bots do
		local level = PvpService.levelOf(bot.Model :: any)
		local wanted = wantedLevel(bot.Role, bot.Owner)
		if bot.Mind.Mode == "Wander" and bot.Owner.Parent and level ~= wanted then
			table.insert(late, bot)
			behind = math.max(behind, math.abs(wanted - level))
		end
	end
	if #late == 0 then
		growAt = nil
	elseif growAt == nil then
		growAt = now + Bots.growWait(cfg, behind, math.random())
	elseif now >= growAt then
		growAt = nil
		local bot = late[math.random(#late)]
		local model = bot.Model :: any
		local level = Bots.follow(PvpService.levelOf(model), wantedLevel(bot.Role, bot.Owner))
		model:SetAttribute("Rebirths", rebirthsOf(bot.Owner, level))
		PvpService.levelBot(model, level)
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
	for slot = 1, #cfg.Roles do
		local bot = bots[slot]
		if slot > want then
			remove(slot)
			continue
		end
		local owner = ready[(slot - 1) % math.max(#ready, 1) + 1] -- nil = todos mortos ou carregando: quem já está segue
		if bot and owner and bot.Owner.Parent == nil then
			bot.Owner = owner -- o dele saiu do jogo
		end
		if bot and ((bot.Model:GetAttribute("Hp") :: number?) or 0) <= 0 then
			remove(slot, true)
			respawnAt[slot] = now + cfg.Respawn
		elseif bot then
			drive(bot, now, dt)
		elseif owner and now >= (respawnAt[slot] or 0) then
			local level = wantedLevel(cfg.Roles[slot] :: Bots.Role, owner)
			local spot = farSpot(level)
			if spot then
				spawn(slot, owner, spot, level)
			end
		end
	end
	grow(now)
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
	Players.PlayerRemoving:Connect(function(player)
		lastMove[player] = nil
		calmUntil[player] = nil
	end)
	PvpService.onBotKnock(function(model, vx, vz, seconds)
		for _, bot in bots do
			if bot.Model == model :: any then
				bot.Push = Vector3.new(vx, 0, vz)
				bot.PushUntil = os.clock() + math.max(seconds, cfg.Tick)
			end
		end
	end)
	Loop.every("BotService", cfg.Tick, step)
end

return BotService
