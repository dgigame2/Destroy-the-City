--!strict
-- O jogador é um tornado: o servidor confere a cada TornadoConfig.Tick o que está dentro do raio dele,
-- dá dano (autoridade do servidor, via CityService) e paga XP por objeto destruído. O XP sobe o nível,
-- e o nível dá tamanho, dano e velocidade (Logic/Tornado).
-- Progresso salvo no PlayerData (que publica os atributos TornadoLevel, TornadoXp, Rebirths para o cliente).
-- Rebirth: o cliente pede (remote Rebirth), o servidor confere o nível máximo e aplica.
-- O visual (corpo escondido + tornado) é do cliente (client/City/TornadoClient).

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MatchCity = require(Shared.Logic.MatchCity)
local Resistance = require(Shared.Logic.Resistance)
local Tornado = require(Shared.Logic.Tornado)
local Tutorial = require(Shared.Logic.Tutorial)
local Onboarding = require(Shared.Logic.Onboarding)
local OnboardingConfig = require(Shared.Config.OnboardingConfig)
local Prices = require(Shared.Logic.Prices)
local PvpReward = require(Shared.Logic.PvpReward)
local Wind = require(Shared.Logic.Wind)
local MatchConfig = require(Shared.Config.MatchConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)
local Crowd = require(Shared.Logic.Crowd)
local CrowdConfig = require(Shared.Config.CrowdConfig)

local CityService = require(script.Parent.CityService)
local PlayerData = require(script.Parent.Parent.PlayerData)
local Loop = require(script.Parent.Parent.Loop)
local AdminEvents = require(script.Parent.Parent.AdminEvents)
local Grants = require(script.Parent.Parent.Grants)
local ReviveState = require(script.Parent.Parent.ReviveState)
local MatchService = require(script.Parent.MatchService)

local TornadoService = {}

local cfg = TornadoConfig :: Tornado.Config
local rcfg = MatchConfig.Resistance

-- Grupos de colisão: o tornado atravessa construções, destroços e os outros tornados, mas pisa no chão.
-- O servidor põe o corpo de cada jogador no grupo "Tornado" (replica para todos); o cliente põe a cidade em
-- "CityBuildings" (a cidade só existe no cliente).
local function registerCollisionGroups()
	for _, name in { "Tornado", "CityBuildings" } do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	PhysicsService:CollisionGroupSetCollidable("Tornado", "CityBuildings", false)
	PhysicsService:CollisionGroupSetCollidable("Tornado", "Tornado", false)
end

local evolvingUntil: { [Player]: number } = {} -- animação do EVOLVE em andamento

local function levelOf(player: Player): number
	return (player:GetAttribute("TornadoLevel") :: number?) or 1
end

-- Velocidade do nível + bônus dos Objetos no Vento (atributo WindSpeed, posto pelo WindService).
local function applySpeed(player: Player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and os.clock() >= (evolvingUntil[player] or 0) then -- no EVOLVE a velocidade volta sozinha
		local bonus = (player:GetAttribute("WindSpeed") :: number?) or 0
		local turbo = (player:GetAttribute("PerkSpeed") :: number?) or 0
		local dev = (player:GetAttribute("DevSpeed") :: number?) or 1 -- só o comando /spd (teste) mexe
		local dash = (player:GetAttribute("SkillSpeed") :: number?) or 1 -- skill de corrida (Dust Dash)
		local pull = (player:GetAttribute("PullSpeed") :: number?) or 1 -- segurando o PULL (PvpService)
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		humanoid.WalkSpeed = Tornado.walkSpeed(cfg, levelOf(player), rebirths)
			* (1 + bonus)
			* (1 + turbo)
			* dev
			* dash
			* pull
	end
end
TornadoService.applySpeed = applySpeed

-- Quem quer saber de cada construção que caiu (Objetos no Vento): (jogador, id, info, parte do jogador).
type KillListener = (Player, number, MatchCity.Info, number, boolean?) -> ()
local killListeners: { KillListener } = {}
function TornadoService.onKill(callback: KillListener)
	table.insert(killListeners, callback)
end

-- Quem quer saber de pessoas engolidas (quests): só as que o servidor aceitou.
local eatListeners: { (player: Player, count: number) -> () } = {}
function TornadoService.onEat(callback: (player: Player, count: number) -> ())
	table.insert(eatListeners, callback)
end

-- Soma o XP como veio. O bônus de rebirth é só da destruição (hitCity): o XP por matar já é parte da barra da vítima.
function TornadoService.give(player: Player, gain: number)
	local entry = PlayerData.get(player)
	if entry == nil then
		return -- save ainda não carregou
	end
	local xp = Tornado.addXp(entry.Xp, gain)
	if xp == entry.Xp then
		return
	end
	PlayerData.setTornado(player, entry.Level, xp, entry.Rebirths)
end

-- Bônus de XP de destruição por derrubar um tornado (`share` < 1 = bot: dura menos). Devolve os segundos concedidos (0 = não deu: já ativo ou no teto).
function TornadoService.grantDestroyBoost(player: Player, share: number): number
	local entry = PlayerData.get(player)
	if entry == nil then
		return 0
	end
	local now = Workspace:GetServerTimeNow()
	local capped = PvpReward.capped(cfg, entry.Level, entry.Xp, entry.Rebirths)
	local untilAt =
		PvpReward.boostUntil(PvpConfig, (player:GetAttribute("DestroyBoostUntil") :: number?) or 0, now, capped)
	if untilAt == nil then
		return 0
	end
	player:SetAttribute("DestroyBoostUntil", now + (untilAt - now) * share)
	return (untilAt - now) * share
end

-- EVOLVE: sobe os níveis pagos (o cliente só pede; o servidor confere). Segue andando na velocidade antiga até o fim da animação.
local function evolve(player: Player): boolean
	local entry = PlayerData.get(player)
	if entry == nil or player:GetAttribute("Hp") == 0 or os.clock() < (evolvingUntil[player] or 0) then
		return false
	end
	local from = entry.Level
	local level, xp = Tornado.evolve(cfg, entry.Level, entry.Xp, entry.Rebirths)
	if level == nil or xp == nil then
		return false
	end
	local seconds = Tornado.evolveSeconds(cfg, from, level, player:GetAttribute("FastEvolve") == true)
	evolvingUntil[player] = os.clock() + seconds
	PlayerData.setTornado(player, level, xp, entry.Rebirths)
	applySpeed(player)
	task.delay(seconds, applySpeed, player) -- applySpeed acima foi bloqueado pelo evolvingUntil
	return true
end

-- SKIP LVL (compra, com `reward`): sobe 1 nível, guardando o XP. REVIVE & EVOLVE (sem `reward`): vai para a próxima
-- forma. No limite do rebirth, os dois enchem a barra do nível para não perder a compra.
local function skipEvolve(player: Player, reward: Grants.Reward?): string
	local entry = PlayerData.get(player)
	if entry == nil then
		return "" -- save não carregou: o Roblox tenta de novo
	end
	-- compra: a faixa paga tem que servir para o nível (produto mais barato forçado pelo cliente vira Scrap)
	if
		reward
		and reward.Kind == "SkipEvolve"
		and not Prices.skipAllowed(MonetizationConfig.SkipTiers, entry.Level, reward.Id)
	then
		return Grants.compensate(player)
	end
	local plan = Tornado.skipPlan(cfg, entry.Level, entry.Xp, entry.Rebirths, reward == nil)
	if plan.Kind == "None" then
		return Grants.compensate(player) -- nada a pular e a barra já está cheia: paga em Scrap, nunca entrega zero
	elseif plan.Kind == "Fill" then
		PlayerData.setTornado(player, entry.Level, plan.Xp :: number, entry.Rebirths)
		return "Full XP Bar"
	end
	local target = plan.Target :: number
	local from = entry.Level
	local seconds = Tornado.evolveSeconds(cfg, from, target, player:GetAttribute("FastEvolve") == true)
	evolvingUntil[player] = os.clock() + seconds
	PlayerData.setTornado(player, target, entry.Xp, entry.Rebirths)
	applySpeed(player)
	task.delay(seconds, applySpeed, player)
	return if reward then `Level {target}` else cfg.Forms[Tornado.form(cfg, target)].Name
end

-- +1 rebirth com os prêmios (Scrap, Gears e caixa), terminando em `level` com `xp`. false = save não carregou.
local function addRebirth(player: Player, entry: any, level: number, xp: number): boolean
	local rebirths = entry.Rebirths + 1
	local bars = math.max(1, entry.Xp / Tornado.xpToNext(cfg, entry.Level)) -- XP acumulado além da barra vira mais Gears
	local w = PlayerData.wind(player)
	if not w then
		return false
	end
	local scrap, gears = Onboarding.rebirthReward(
		entry.Rebirths,
		rebirths,
		OnboardingConfig.FirstRebirthScrap,
		OnboardingConfig.FirstRebirthGears
	)
	local double = (player:GetAttribute("PerkGears") :: number?) or 1
	local crate = Wind.rebirthCrate(WindConfig :: any, rebirths)
	if crate then
		w.FreeCrates[crate.Id] = true
	end
	w.Scrap += scrap
	w.Gears += gears or Wind.gearsForRebirth(WindConfig :: any, rebirths, bars) * double
	-- Balance and rebirth change together in the same profile before any save can yield.
	-- Saldo antes do Rebirths: a dica do cliente nasce no Rebirths e nunca pode ver o Scrap/Gears antigos.
	PlayerData.publishWind(player)
	PlayerData.setTornado(player, level, xp, rebirths)
	applySpeed(player)
	return true
end

-- SKIP REBIRTH (compra): +1 rebirth no lugar, sem voltar de nível nem para o spawn.
local function skipRebirth(player: Player): string
	local entry = PlayerData.get(player)
	if entry == nil then
		return "" -- save não carregou: o Roblox tenta de novo
	end
	if not Tornado.canSkipRebirth(cfg, entry.Level, entry.Rebirths) then
		return Grants.compensate(player) -- fez o rebirth com a compra aberta, ou forçada fora do último nível
	end
	return if addRebirth(player, entry, entry.Level, entry.Xp) then `Rebirth {entry.Rebirths}` else ""
end

-- Volta ao nível de Tornado.returnLevel com +1 rebirth (+1 no nível máximo). Só no máximo com a barra cheia.
local function rebirth(player: Player): boolean
	local entry = PlayerData.get(player)
	local hp = player:GetAttribute("Hp") :: number?
	if entry == nil or (hp ~= nil and hp <= 0) or os.clock() < (evolvingUntil[player] or 0) then
		return false -- morto (PvP) não faz rebirth, igual ao EVOLVE
	end
	if not Tornado.canRebirth(cfg, entry.Level, entry.Xp, entry.Rebirths) then
		return false
	end
	if not addRebirth(player, entry, Tornado.returnLevel(cfg, entry.Rebirths + 1), 0) then
		return false
	end
	MatchService.toSpawn(player) -- recomeça do ponto de nascimento
	task.spawn(PlayerData.save, player) -- rebirth é marco importante: salva já
	return true
end

-- XP de uma construção que caiu, dividido pelas partes (cada um com o próprio bônus de rebirth e o bônus de XP
-- dos Objetos no Vento, atributo WindXp).
local function pay(
	gains: { [Player]: number },
	id: number,
	info: MatchCity.Info,
	shares: { [Player]: number },
	fromObject: boolean?
)
	for who, share in shares do
		if who.Parent ~= nil then
			-- o cliente usa: primeira destruição mais forte (TornadoJuice)
			who:SetAttribute("SessionDestroyed", true)
			if
				info.Xp > 0
				and share > 0
				and who:GetAttribute("TutorialDone") ~= true
				and not who:GetAttribute("TutorialFirstDestroy")
			then
				PlayerData.markOnboarding(who, "FirstDestroy")
			end
			local rebirths = (who:GetAttribute("Rebirths") :: number?) or 0
			local wind = (who:GetAttribute("WindXp") :: number?) or 0
			local perk = (who:GetAttribute("PerkXp") :: number?) or 1 -- compras (PerkService)
			perk *= (who:GetAttribute("FriendXp") :: number?) or 1 -- amigos no servidor (FriendBoost)
			local event = AdminEvents.mult("Xp") -- evento ADMIN comprado (Shop)
			event *= (who:GetAttribute("BuffXp") :: number?) or 1 -- orb de buff / Storm Orb (Match/OrbService)
			-- bônus de XP de destruição por derrubar um tornado (PvP): só nesta fonte, nunca em Scrap/Gears/outras
			local boostUntil = (who:GetAttribute("DestroyBoostUntil") :: number?) or 0
			event *= PvpReward.multiplier(PvpConfig, boostUntil, Workspace:GetServerTimeNow())
			local mult = Tornado.xpMult(cfg, rebirths, wind, perk, event)
			gains[who] = (gains[who] or 0) + info.Xp * share * mult
			for _, listener in killListeners do
				task.spawn(listener, who, id, info, share, fromObject)
			end
		end
	end
end

local function giveAll(gains: { [Player]: number })
	for who, gain in gains do
		TornadoService.give(who, gain)
	end
end

-- Multiplicador de dano comprado (PerkService).
local function damageBonus(player: Player): number
	local perk = (player:GetAttribute("PerkDamage") :: number?) or 1
	return perk * ((player:GetAttribute("BuffBuild") :: number?) or 1) -- orb de buff: só construções (PvP não passa aqui)
end

-- Atacante dentro da praça segura (posição do corpo no servidor): sem dano nem XP na cidade, venha de onde vier.
local function attackerSafe(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and CityService.inSafeZone(root.Position.X, root.Position.Z)
end

-- Dano na cidade num círculo; construção acima da forma recebe só parte (Logic/Resistance).
-- O XP do que cair é dividido pelo dano de cada um que ajudou (CityService + Logic/Assist), cada um com o
-- próprio bônus de rebirth (também usado pela rajada do PvP e pelas skills).
-- Devolve quantas construções caíram (as skills usam para a explosão final). `limit` = no máximo tantas (padrão MaxTargets).
-- `cause` = (skill) dono + início dela: as construções que caírem aqui saem marcadas no CityCause (só aparência).
function TornadoService.hitCity(
	player: Player,
	x: number,
	z: number,
	radius: number,
	damage: number,
	limit: number?,
	cause: { Owner: number, Start: number }?,
	onHit: ((number, number, boolean) -> ())?, -- (construção, dano que entrou, caiu?)
	fromObject: boolean?,
	targets: { number }? -- só estas construções (nil = as do círculo)
): number
	if attackerSafe(player) then
		return 0
	end
	local level = levelOf(player)
	local form = Tornado.form(cfg, level)
	local gains: { [Player]: number } = {}
	local count = 0
	damage *= damageBonus(player)
	for _, id in (targets or CityService.query(x, z, radius, limit or cfg.MaxTargets)) do
		local info = CityService.info(id) :: MatchCity.Info
		local dealt, killed, shares =
			CityService.hit(id, damage * Resistance.factor(rcfg, info.Class, form, level, info.MinLevel), player)
		if onHit and dealt > 0 then
			onHit(id, dealt, killed)
		end
		if killed then
			count += 1
			if cause then
				CityService.cause(id, cause.Owner, cause.Start)
			end
			pay(gains, id, info, shares or { [player] = 1 }, fromObject)
		end
	end
	giveAll(gains)
	return count
end

-- Aviso ao dono do que um ataque dele acertou (número, reação e barra no cliente, City/TargetBars): soma por construção e
-- manda em lotes, para o dano contínuo das skills não virar uma mensagem por tique. Dano negativo = caiu.
local HIT_CAP = 10 -- construções por aviso; o dano das outras entra na última
local hits: { [Player]: { Dealt: { [number]: number }, Fell: { [number]: boolean } } } = {}

function TornadoService.reportHits(player: Player): (number, number, boolean) -> ()
	return function(id: number, dealt: number, killed: boolean)
		local h = hits[player] or { Dealt = {}, Fell = {} }
		hits[player] = h
		h.Dealt[id] = (h.Dealt[id] or 0) + dealt
		h.Fell[id] = h.Fell[id] or killed
	end
end

local function flushHits()
	for player, h in hits do
		hits[player] = nil
		local ids = {}
		for id in h.Dealt do
			table.insert(ids, id)
		end
		table.sort(ids, function(a, b)
			return h.Dealt[a] > h.Dealt[b]
		end)
		local sent, dealt = {}, {}
		for i, id in ids do
			if i <= HIT_CAP then
				sent[i], dealt[i] = id, h.Dealt[id]
			else
				dealt[HIT_CAP] += h.Dealt[id]
			end
		end
		for i, id in sent do
			dealt[i] = math.max(math.round(dealt[i]), 1) * (if h.Fell[id] then -1 else 1)
		end
		if player.Parent then
			Remotes.unreliable(Remotes.Names.Unreliable.ObjectHit):FireClient(player, sent, dealt)
		end
	end
end

-- Bot farmando: `seconds` do dano de contato. Jogador que já tinha batido recebe o XP cheio; se só o bot bateu,
-- ninguém ganha XP.
function TornadoService.wreck(x: number, z: number, level: number, rebirths: number, seconds: number)
	local form = Tornado.form(cfg, level)
	local damage = Tornado.dps(cfg, level, rebirths) * seconds
	local gains: { [Player]: number } = {}
	for _, id in CityService.query(x, z, Tornado.radius(cfg, level), cfg.MaxTargets) do
		local info = CityService.info(id) :: MatchCity.Info
		local _, killed, shares =
			CityService.hit(id, damage * Resistance.factor(rcfg, info.Class, form, level, info.MinLevel))
		if killed and shares then
			pay(gains, id, info, shares)
		end
	end
	giveAll(gains)
end

-- 1º dano da sessão (só métrica: server/Analytics).
local function markDamage(player: Player)
	if player:GetAttribute("SessionDamaged") ~= true then
		player:SetAttribute("SessionDamaged", true)
	end
end

-- Contato de todos os tornados no mesmo tick entra JUNTO (CityService.hitShared): quem encosta no mesmo objeto
-- divide o XP, em vez de o primeiro da lista de jogadores levar tudo o que cai num golpe só.
-- Skill rodando: até SkillUntil nenhum destroço vai para o tornado do dono (só aparência; client/City/WreckPresenter).
function TornadoService.skillStarted(player: Player, seconds: number)
	player:SetAttribute("SkillUntil", Workspace:GetServerTimeNow() + seconds + MatchConfig.SkillFallAfter)
end

local skillContacts: { [Player]: { Root: BasePart, Since: { [number]: number } } } = {}

local function step()
	local now = os.clock()
	local parts: { [number]: { [Player]: number } } = {}
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("InMatch") or player:GetAttribute("Hp") == 0 then
			skillContacts[player] = nil
			continue -- morto (PvP) não destrói nada até renascer
		end
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil or CityService.inSafeZone(root.Position.X, root.Position.Z) then
			skillContacts[player] = nil
			continue
		end
		local level = levelOf(player)
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		local form = Tornado.form(cfg, level)
		local damage = Tornado.dps(cfg, level, rebirths) * cfg.Tick * damageBonus(player)
		local pos = root.Position
		local track = rebirths == 0
			and level <= TutorialConfig.SkillMaxLevel
			and player:GetAttribute("TutorialSkillContact") ~= true
		local contacts: { number }? = if track then {} else nil
		for _, id in CityService.query(pos.X, pos.Z, Tornado.radius(cfg, level), cfg.MaxTargets) do
			local info = CityService.info(id) :: MatchCity.Info
			local p = parts[id] or {}
			parts[id] = p
			local dealt = damage * Resistance.factor(rcfg, info.Class, form, level, info.MinLevel)
			p[player] = (p[player] or 0) + dealt
			markDamage(player)
			if contacts and dealt > 0 and info.Xp > 0 then
				table.insert(contacts, id)
			end
		end
		if contacts and #contacts > 0 then
			local previous = skillContacts[player]
			local since, ready = Tutorial.skillContact(
				if previous and previous.Root == root then previous.Since else nil,
				contacts,
				now,
				TutorialConfig.SkillContactSeconds
			)
			if ready then
				player:SetAttribute("TutorialSkillContact", true)
				skillContacts[player] = nil
			else
				skillContacts[player] = { Root = root, Since = since }
			end
		else
			skillContacts[player] = nil
		end
	end
	local gains: { [Player]: number } = {}
	for id, p in parts do
		local _, killed, shares = CityService.hitShared(id, p)
		if killed and shares then
			pay(gains, id, CityService.info(id) :: MatchCity.Info, shares)
		end
	end
	giveAll(gains)
end

-- Corpo invisível para todos (no servidor replica; no cliente o Roblox reseta a transparência local) e no grupo
-- "Tornado" (um tornado atravessa o outro).
local function hide(d: Instance)
	if d:IsA("BasePart") then
		d.Transparency = 1
		d.CollisionGroup = "Tornado"
	elseif d:IsA("Decal") then
		d.Transparency = 1
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		for _, d in character:GetDescendants() do
			hide(d)
		end
		character.DescendantAdded:Connect(hide)
		task.defer(applySpeed, player)
	end)
	player:GetAttributeChangedSignal("PerkSpeed"):Connect(function()
		applySpeed(player)
	end)
	-- nível/rebirth mudou (XP, morte no PvP, comandos): recalcula. Durante o EVOLVE fica bloqueado e o delay do evolve recalcula.
	player:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		applySpeed(player)
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		applySpeed(player)
	end)
end

function TornadoService.start()
	registerCollisionGroups()
	Loop.every("TornadoHits", 0.12, flushHits)
	Remotes.func(Remotes.Names.Functions.Rebirth).OnServerInvoke = rebirth
	Remotes.func(Remotes.Names.Functions.Evolve).OnServerInvoke = evolve
	Grants.register("SkipEvolve", skipEvolve)
	Grants.register("SkipRebirth", skipRebirth)
	-- REVIVE & EVOLVE: renasce onde morreu com o XP de volta e já pula para a próxima forma
	Grants.register("ReviveEvolve", function(player: Player): string
		local revived = ReviveState.revive(player)
		if revived ~= "Revived" and revived ~= "XP restored" and revived ~= ReviveState.NOTHING then
			return revived -- "" = save não carregou: o Roblox tenta de novo
		end -- sem morte registrada: ainda entrega a parte do EVOLVE (não cobra sem entregar)
		return skipEvolve(player)
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		evolvingUntil[player] = nil
		skillContacts[player] = nil
	end)
	local eaten: { [Player]: { Tokens: number, At: number } } = setmetatable({}, { __mode = "k" }) :: any
	Remotes.event(Remotes.Names.Events.PeopleEaten).OnServerEvent:Connect(function(player: Player, count: unknown)
		local now = os.clock()
		local state = eaten[player] or { Tokens = CrowdConfig.Xp.Burst, At = now }
		local granted, tokens = Crowd.eatGrant(CrowdConfig.Xp, state.Tokens, now - state.At, count)
		eaten[player] = { Tokens = tokens, At = now }
		if granted > 0 and not attackerSafe(player) then
			TornadoService.give(player, granted * CrowdConfig.Xp.Per)
			for _, listener in eatListeners do
				task.spawn(listener, player, granted)
			end
		end
	end)
	Loop.every("TornadoService", cfg.Tick, step)
end

return TornadoService
