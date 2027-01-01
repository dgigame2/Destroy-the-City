--!strict
-- Objetos no Vento no SERVIDOR (regras em Logic/Wind, números em Config/WindConfig):
--   * cada construção que cai: Scrap (pela parte do XP), chance do objeto cair, missão diária das peças;
--   * buffs fixos viram atributos lidos por quem aplica: WindSpeed (TornadoService), WindXp (TornadoService),
--     WindHp e WindBlast (PvpService), WindHeal (aqui);
--   * buffs com gatilho rodam aqui: Scrap (Caixa de correio), Burst (Barril, Vaca), Auto (Guindaste, Tubarão),
--     Skill (Jato, ao usar o Q). Active (Hidrante, Avião...) só sai pela tecla G (useSkill). Efeito automático NÃO dispara outro efeito (sem reação em cadeia).
--   * remotes: WindCrate (comprar caixa com Scrap), WindEquip (equipar/tirar) e WindStar (Gears: +1★ direto).
-- O cliente desenha a órbita e os efeitos (client/City/WindClient) pelo evento WindFx.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Wind = require(Shared.Logic.Wind)
local WindMotion = require(Shared.Logic.WindMotion)
local Rewards = require(Shared.Logic.Rewards)
local Retention = require(Shared.Logic.Retention)
local Onboarding = require(Shared.Logic.Onboarding)
local Tornado = require(Shared.Logic.Tornado)
local MatchCity = require(Shared.Logic.MatchCity)
local FarmSpot = require(Shared.Logic.FarmSpot)
local Pvp = require(Shared.Logic.Pvp)
local MatchConfig = require(Shared.Config.MatchConfig)
local RateLimit = require(Shared.Logic.RateLimit)
local StarterCluster = require(Shared.Logic.StarterCluster)
local WindConfig = require(Shared.Config.WindConfig)
local ObjectFxConfig = require(Shared.Config.ObjectFxConfig)
local OrbitVisualConfig = require(Shared.Config.OrbitVisualConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Remotes = require(Shared.Remotes)

local CityService = require(script.Parent.CityService)
local TornadoService = require(script.Parent.TornadoService)
local SkillService = require(script.Parent.SkillService)
local PvpService = require(script.Parent.PvpService)
local OrbService = require(script.Parent.OrbService)
local PlayerData = require(script.Parent.Parent.PlayerData)
local Loop = require(script.Parent.Parent.Loop)
local AdminEvents = require(script.Parent.Parent.AdminEvents)
local PaidRandom = require(script.Parent.Parent.PaidRandom)
local PerkService = require(script.Parent.Parent.PerkService)

local WindService = {}

local cfg = (WindConfig :: any) :: Wind.Config
local tcfg = TornadoConfig :: Tornado.Config
local AUTO_TICK = 0.5 -- segundos entre as checagens dos buffs Auto

type Runtime = {
	Kills: number,
	Bursts: { [string]: number },
	NextAuto: { [string]: number },
	NextHealFx: number,
	NextClutch: number,
	NextSkill: number, -- recarga da skill do objeto: uma só, trocar de objeto não zera
	LastDirectKill: number,
	Income: Wind.IncomeClock?,
}
local runtime: { [Player]: Runtime } = {}
local busy: { [Player]: boolean } = {} -- dano de um objeto em andamento: as quedas dele não disparam outro efeito
local rng = Random.new()

local function rt(player: Player): Runtime
	local r = runtime[player]
	if r == nil then
		r = {
			Kills = 0,
			Bursts = {},
			NextAuto = {},
			NextHealFx = 0,
			NextClutch = 0,
			NextSkill = 0,
			LastDirectKill = -math.huge,
			Income = nil,
		}
		runtime[player] = r
	end
	return r
end

local function say(player: Player, text: string, icon: string?)
	Remotes.event(Remotes.Names.Events.Notice):FireClient(player, text, icon)
end

local function fx(player: Player, id: string, x: number, z: number, radius: number)
	Remotes.unreliable(Remotes.Names.Unreliable.WindFx):FireAllClients(player.UserId, id, x, z, radius)
end

local function nameOf(id: string): string
	local object = Wind.find(cfg, id) :: any
	return if object then object.Name else id
end

-- Objetos abertos para este jogador (nível 5 ou rebirth: Wind.open)?
local function rankOf(player: Player): number -- Wind.rank, publicado pelo PlayerData
	return (player:GetAttribute("ObjectRank") :: number?) or 0
end

local function unlocked(player: Player): boolean
	return Wind.unlocked(cfg, rankOf(player))
end

-- Recalcula os atributos dos buffs fixos (chamado quando a coleção/equipados ou os rebirths mudam).
-- Travado (antes do rebirth 1): nenhum buff vale.
local function applyBonus(player: Player)
	local w = PlayerData.wind(player)
	if w == nil then
		return
	end
	local b = if unlocked(player) then Wind.bonus(cfg, w) else { Speed = 0, Xp = 0, Hp = 0, Blast = 0, Heal = 0 }
	player:SetAttribute("WindSpeed", b.Speed)
	player:SetAttribute("WindXp", b.Xp)
	player:SetAttribute("WindHp", b.Hp)
	player:SetAttribute("WindBlast", b.Blast)
	player:SetAttribute("WindHeal", b.Heal)
	TornadoService.applySpeed(player)
end

local function dpsOf(player: Player): number
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	return Tornado.dps(tcfg, level, rebirths)
end

local function radiusOf(player: Player): number
	return Tornado.radius(tcfg, (player:GetAttribute("TornadoLevel") :: number?) or 1)
end

-- Dano de um objeto: as construções que caírem dão XP/Scrap normalmente, mas não disparam outro efeito.
local function strike(
	player: Player,
	x: number,
	z: number,
	radius: number,
	seconds: number,
	limit: number?,
	hitIds: { number }?,
	targets: { number }?,
	cause: { Owner: number, Start: number }? -- Mini Black Hole: as que caírem entram nele
): number
	busy[player] = true
	local report = TornadoService.reportHits(player)
	local ok, count = pcall(
		TornadoService.hitCity,
		player,
		x,
		z,
		radius,
		dpsOf(player) * seconds,
		limit,
		cause,
		function(id: number, damage: number, killed: boolean)
			if hitIds then
				table.insert(hitIds, id)
			end
			report(id, damage, killed)
		end,
		true,
		targets
	)
	busy[player] = nil
	PvpService.objectHit(player, x, z, radius)
	return if ok then count else 0
end

local function aliveInMatch(player: Player): boolean
	return player:GetAttribute("InMatch") == true and ((player:GetAttribute("Hp") :: number?) or 0) > 0
end

local function objectStrike(
	player: Player,
	id: string,
	x: number,
	z: number,
	radius: number,
	seconds: number,
	limit: number?,
	fxRadius: number,
	targets: { number }? -- só estas construções (skill do objeto)
)
	-- skill do objeto (G): o que ela derruba também cai no lugar; o ataque automático segue como era
	local skillCause = if targets then { Owner = player.UserId, Start = Workspace:GetServerTimeNow() } else nil
	local timing = ObjectFxConfig.Strikes[id]
	local layout = CityService.layout()
	if timing and layout then
		-- efeito grande: o cliente começa já; cada alvo só leva o dano quando o objeto chega nele
		local origin = if player.Character then player.Character:GetPivot().Position else Vector3.new(x, 0, z)
		local list = targets or CityService.query(x, z, radius, limit or tcfg.MaxTargets)
		local stops = WindMotion.stops(list, origin.X, origin.Z, function(target)
			return (CityService.info(target) :: MatchCity.Info).Box
		end, function(target)
			return (CityService.info(target) :: MatchCity.Info).Height
		end, timing.Stops, if timing.Across then ObjectFxConfig.Cross else nil)
		local cause = if id == "MiniBlackHole"
			then { Owner = player.UserId, Start = Workspace:GetServerTimeNow() }
			else nil
		local roofs = {}
		for i, stop in stops do
			local info = CityService.info(stop.Id) :: MatchCity.Info
			local placement = layout.Placements[stop.Id]
			local cx, cz = (info.Box[1] + info.Box[3]) / 2, (info.Box[2] + info.Box[4]) / 2
			table.insert(roofs, Vector3.new(cx, (placement and placement.Y or 0) + info.Height, cz))
			task.delay(timing.Lead + (i - 1) * timing.Gap, function()
				if player.Parent and aliveInMatch(player) then
					strike(player, cx, cz, radius, seconds, limit, nil, stop.With, cause or skillCause)
				end
			end)
		end
		if #roofs == 0 then
			roofs[1] = Vector3.new(x, origin.Y, z) -- nada em volta: o golpe é no lugar da construção que acabou de cair
		end
		Remotes.unreliable(Remotes.Names.Unreliable.WindFx)
			:FireAllClients(player.UserId, id, x, z, fxRadius, roofs, cause and cause.Start)
		return
	end
	local contact = ObjectFxConfig.Contact[id]
	if contact and targets then
		-- o objeto voa até cada alvo: o efeito sai já e o dano entra quando ele chega
		for _, target in targets do
			local box = (CityService.info(target) :: MatchCity.Info).Box
			fx(player, id, (box[1] + box[3]) / 2, (box[2] + box[4]) / 2, fxRadius)
		end
		task.delay(contact, function()
			if player.Parent and aliveInMatch(player) then
				strike(player, x, z, radius, seconds, limit, nil, targets, skillCause)
			end
		end)
		return
	end
	-- Only record existing successful hits for visual placement; the strike is unchanged.
	local clips = ReplicatedStorage:FindFirstChild("WindMotionClips")
	local ids: { number }? = if WindMotion.supported(id) and clips and clips:FindFirstChild(id) then {} else nil
	strike(player, x, z, radius, seconds, limit, ids, targets, skillCause)
	if not ids then
		if not targets then
			fx(player, id, x, z, fxRadius)
			return
		end
		for _, target in targets do -- skill sem animação própria: um efeito em cada construção
			local box = (CityService.info(target) :: MatchCity.Info).Box
			fx(player, id, (box[1] + box[3]) / 2, (box[2] + box[4]) / 2, fxRadius)
		end
		return
	end
	local contacts = {}
	local origin = if player.Character then player.Character:GetPivot().Position else Vector3.new(x, 0, z)
	for _, target in ids do
		if #contacts >= OrbitVisualConfig.ObjectMotion.ContactCap then
			break
		end
		local info = CityService.info(target)
		local placement = layout and layout.Placements[target]
		if placement and info then
			local px, pz = WindMotion.face(info.Box, origin.X, origin.Z)
			local floor = placement.Y or 0
			table.insert(contacts, Vector3.new(px, floor + math.clamp(origin.Y - floor, 0, info.Height), pz))
		end
	end
	if #contacts == 0 then
		fx(player, id, x, z, fxRadius)
		return
	end
	Remotes.unreliable(Remotes.Names.Unreliable.WindFx):FireAllClients(player.UserId, id, x, z, fxRadius, contacts)
end

-- Construções vivas que o nível do jogador quebra, da mais perto para a mais longe.
local function breakables(player: Player, x: number, z: number, range: number): { Wind.Target }
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local form = Tornado.form(tcfg, level)
	local layout = CityService.layout()
	local items = {}
	for _, target in CityService.query(x, z, range, math.huge) do
		local info = CityService.info(target)
		if
			info
			and FarmSpot.breaks(MatchConfig.Resistance, info, level, form)
			and not CityService.inSafeZone((info.Box[1] + info.Box[3]) / 2, (info.Box[2] + info.Box[4]) / 2)
		then
			local placement = layout and layout.Placements[target]
			table.insert(items, {
				Id = target,
				Box = info.Box,
				Prop = placement ~= nil
					and not StarterCluster.structure(info, placement.Template, TutorialConfig.Spawn),
			})
		end
	end
	return items
end

local function announce(player: Player, id: string, result: string)
	local w = PlayerData.wind(player)
	local owned = w and w.Owned[id]
	local name = string.upper(nameOf(id))
	if result == "new" then
		say(player, `NEW OBJECT: {name}!`)
	elseif result == "star" and owned then
		say(player, `{name} → {owned.Stars}`, "StarFull")
	end -- "piece" (+1 peça) não tem aviso: o cliente desenha o "+1 NOME PIECE" ao ver a peça no estado (WindClient)
end

-- Multiplicador comprado (PerkService); 1 = nada.
local function perk(player: Player, attribute: string): number
	local event = if attribute == "PerkScrap" then AdminEvents.mult("Scrap") else 1 -- evento ADMIN comprado (Shop)
	return ((player:GetAttribute(attribute) :: number?) or 1) * event
end

-- Require the live server-side character, outside the protected plaza, for new Object triggers.
local function activeRoot(player: Player): BasePart?
	if not aliveInMatch(player) then
		return nil
	end
	local char = player.Character
	if not char then
		return nil
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	local p = root.Position
	return if CityService.inSafeZone(p.X, p.Z) then nil else root
end

-- Centro do alvo de um golpe automático: na frente de quem anda, fora do funil (Wind.autoTarget). nil = nada perto.
local function aimed(player: Player, reach: number?): (number?, number?)
	local root = activeRoot(player)
	if root == nil then
		return nil, nil
	end
	local pos, look, radius = root.Position, root.CFrame.LookVector, radiusOf(player)
	local dx, dz = Pvp.direction(look.X, look.Z)
	local range = radius * math.max(reach or 0, cfg.Aim.Range)
	local target =
		Wind.autoTarget(cfg, breakables(player, pos.X, pos.Z, range), pos.X, pos.Z, dx or 0, dz or 1, range, radius)
	if target == nil then
		return nil, nil
	end
	return (target.Box[1] + target.Box[3]) / 2, (target.Box[2] + target.Box[4]) / 2
end

local function incomeTick(player: Player, data: Wind.Data, r: Runtime, root: BasePart?, now: number)
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local id, rate = Wind.activeIncome(data, cfg, level)
	local policy = cfg.ObjectEconomy
	local active = root ~= nil and now - r.LastDirectKill <= policy.ActiveGrace
	local award
	r.Income, award = Wind.advanceIncome(r.Income, now, root, id, rate, active, policy)
	if award > 0 and id and root then
		data.Scrap += award * perk(player, "PerkScrap")
		player:SetAttribute("Scrap", math.floor(data.Scrap))
		fx(player, id, root.Position.X, root.Position.Z, 0)
	end
end

-- Cada construção que caiu com parte deste jogador.
-- Lição do Scrap deste jogador agora (Onboarding.scrapLesson, com os dados do servidor).
function WindService.scrapLesson(player: Player): ("save" | "buy")?
	local entry = PlayerData.get(player)
	local w = PlayerData.wind(player)
	if
		entry == nil
		or w == nil
		or Tornado.canRebirth(TornadoConfig :: Tornado.Config, entry.Level, entry.Xp, entry.Rebirths)
	then
		return nil
	end
	local crate = cfg.Crates[1]
	return Onboarding.scrapLesson(
		entry.Level,
		TutorialConfig.ScrapLevel,
		entry.Rebirths,
		entry.Onboarding.ScrapCrate == true,
		not PaidRandom.cratesBlocked(player),
		Wind.isFreeCrate(w, crate.Id, 1),
		w.Scrap,
		crate.Price
	)
end

local function onKill(player: Player, _id: number, info: MatchCity.Info, share: number, fromObject: boolean?)
	local w = PlayerData.wind(player)
	if w == nil or not unlocked(player) then
		return
	end
	local changed = false
	if info.Class >= 1 then
		local gain = info.Class * WindConfig.ScrapPerClass * share * perk(player, "PerkScrap")
		if WindService.scrapLesson(player) == "save" then
			gain = Onboarding.lessonScrap(gain, TutorialConfig.ScrapLessonShare, w.Scrap, cfg.Crates[1].Price)
		end
		w.Scrap += gain
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		if Wind.gearsUnlocked(cfg, rebirths) and rng:NextNumber() < cfg.GearsDrop then
			local gears = perk(player, "PerkGears")
			w.Gears += gears -- o "+N GEARS" é desenhado pelo cliente ao ver o atributo Gears subir (TornadoJuice)
			changed = true
		end
	end
	local hpBeforeHeal = (player:GetAttribute("Hp") :: number?) or 0
	local heal = (player:GetAttribute("WindHeal") :: number?) or 0
	if heal > 0 and info.Class >= 1 and aliveInMatch(player) then
		local hp = player:GetAttribute("Hp") :: number
		local max = (player:GetAttribute("MaxHp") :: number?) or hp
		player:SetAttribute("Hp", math.min(max, hp + max * heal))
		-- o efeito da cura aparece no máximo 1x por segundo, e só quando curou de verdade
		local r = rt(player)
		if hp < max and os.clock() >= r.NextHealFx then
			r.NextHealFx = os.clock() + 1
			fx(player, "FoodCart", 0, 0, 0)
		end
	end
	if not busy[player] and not fromObject then
		local r = rt(player)
		local root = activeRoot(player)
		local now = os.clock()
		local eligible = Wind.qualifyingBuilding(info.Class, share, root ~= nil, false)
		if eligible then
			r.LastDirectKill = now
		end
		r.Kills += 1
		local cx, cz = (info.Box[1] + info.Box[3]) / 2, (info.Box[2] + info.Box[4]) / 2
		for _, t in Wind.triggers(w, cfg) do
			local buff = t.Buff
			if buff.Kind == "ScrapPerKill" and eligible then
				w.Scrap += Wind.mailboxScrap(buff, t.Stars, cfg.MaxStars, share) * perk(player, "PerkScrap")
				fx(player, t.Id, cx, cz, 0)
			elseif buff.Kind == "ClutchHeal" and eligible then
				local hp = (player:GetAttribute("Hp") :: number?) or 0
				local maxHp = (player:GetAttribute("MaxHp") :: number?) or 0
				local gain = Wind.clutchHeal(buff, t.Stars, cfg.MaxStars, hpBeforeHeal, maxHp, now, r.NextClutch)
				if gain > 0 then
					r.NextClutch = now + (buff.Cooldown or 0)
					player:SetAttribute("Hp", math.min(maxHp, hp + gain))
					fx(player, t.Id, cx, cz, 0)
				end
			elseif buff.Kind == "Scrap" and r.Kills % (buff.Every or 10) == 0 then
				local amount = Wind.value(buff.From or 0, buff.To or 0, t.Stars, cfg.MaxStars)
				w.Scrap += amount * perk(player, "PerkScrap")
				fx(player, t.Id, cx, cz, 0)
			elseif buff.Kind == "Burst" and info.Class >= 1 and aliveInMatch(player) then
				local n = (r.Bursts[t.Id] or 0) + 1
				local every = math.round(Wind.value(buff.EveryFrom or 8, buff.EveryTo or 5, t.Stars, cfg.MaxStars))
				if n >= every then
					n = 0
					local radius = radiusOf(player) * (buff.Radius or 1)
					local ax, az = aimed(player) -- vai para a frente; sem alvo, onde a construção caiu
					objectStrike(player, t.Id, ax or cx, az or cz, radius, buff.Seconds or 1, nil, radius)
				end
				r.Bursts[t.Id] = n
			end
		end
	end
	player:SetAttribute("Scrap", math.floor(w.Scrap))
	if changed then
		PlayerData.publishWind(player) -- muda "Wind": applyBonus roda pelo atributo
	end
end

-- Auto: acerta uma construção à frente (Wind.autoTarget) quando o tempo do objeto passa (só se houver alvo).
local function autoTick()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local w = PlayerData.wind(player)
		local r = rt(player)
		if w == nil or #w.Equipped == 0 or not aliveInMatch(player) or not unlocked(player) then
			r.Income = nil
			continue
		end
		incomeTick(player, w, r, activeRoot(player), now)
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil then
			continue
		end
		for _, t in Wind.triggers(w, cfg) do
			local buff = t.Buff
			if buff.Kind ~= "Auto" or now < (r.NextAuto[t.Id] or 0) then
				continue
			end
			local cx, cz = aimed(player, buff.Range)
			if cx and cz then
				local period = Wind.value(buff.PeriodFrom or 12, buff.PeriodTo or 8, t.Stars, cfg.MaxStars)
				r.NextAuto[t.Id] = now + period
				objectStrike(player, t.Id, cx, cz, 1, buff.Seconds or 1, 1, 0)
			end
		end
	end
end

-- Q usado: objeto com buff Skill (Jato) acerta construções à frente.
local function onSkillUsed(player: Player, x: number, z: number, dx: number, dz: number, radius: number)
	local w = PlayerData.wind(player)
	if w == nil or not unlocked(player) then
		return
	end
	for _, t in Wind.triggers(w, cfg) do
		local buff = t.Buff
		if buff.Kind == "Skill" then
			local n = math.round(Wind.value(buff.TargetsFrom or 1, buff.TargetsTo or 3, t.Stars, cfg.MaxStars))
			local ax, az = x + dx * radius * 2, z + dz * radius * 2
			objectStrike(player, t.Id, ax, az, radius * 2, buff.Seconds or 1, n, radius * 2)
		end
	end
end

local buckets: { [Player]: RateLimit.Bucket } = {}
local function allowed(player: Player): boolean
	local bucket = buckets[player] or RateLimit.new(4, 8, os.clock())
	buckets[player] = bucket
	return RateLimit.take(bucket, os.clock())
end

-- Quem quer saber (métricas): ("Crate", id da caixa), ("Equip", id) e ("Upgrade", id).
local actListeners: { (Player, string, string) -> () } = {}
function WindService.onAct(callback: (Player, string, string) -> ())
	table.insert(actListeners, callback)
end

local function acted(player: Player, action: string, id: string)
	for _, callback in actListeners do
		task.spawn(callback, player, action, id)
	end
end

-- Ainda não comprou nenhuma caixa com Scrap: a 1ª traz o Cone (Wind.openCrates).
local function firstScrap(player: Player): boolean
	local entry = PlayerData.get(player)
	return entry ~= nil and entry.Onboarding.ScrapCrate ~= true
end

local function crate(player: Player, id: unknown, count: unknown): (boolean, any)
	local w = PlayerData.wind(player)
	if w == nil or type(id) ~= "string" or type(count) ~= "number" or not allowed(player) then
		return false, "Try again"
	end
	if not unlocked(player) then
		return false, `Unlocks at level {cfg.Gift.Level}`
	end
	if PaidRandom.cratesBlocked(player) then
		return false, WindConfig.CrateBlocked -- política do Roblox: conta restrita com Scrap de Robux
	end
	local rolls = {}
	for i = 1, cfg.BuyMany do
		rolls[i] = math.random()
	end
	local free = Wind.isFreeCrate(w, id, count)
	local ok, result = Wind.openCrates(cfg, w, id, count, rolls, rankOf(player), firstScrap(player))
	if ok then
		if not free then
			PlayerData.markOnboarding(player, "ScrapCrate")
		end
		PlayerData.publishWind(player)
		task.spawn(PlayerData.save, player)
		acted(player, "Crate", id)
	end
	return ok, result
end

local autoCrates: { [Player]: string } = {} -- AUTO OPEN ligado: caixa escolhida (só nesta sessão)
local autoAmounts: { [Player]: number } = {} -- quantas por vez (1 ou BuyMany: o botão BUY que ligou)

local function setAutoCrate(player: Player, id: string?)
	autoCrates[player] = id
	player:SetAttribute("AutoCrate", id)
end

-- Um lote por vez (1 ou BuyMany) de cada jogador com o AUTO ligado; sem Scrap para o lote, espera juntar. Sem save aqui: o autosave (30 s) grava Scrap e objeto juntos.
local function autoOpen(player: Player, id: string)
	local w = PlayerData.wind(player)
	if w == nil then
		return
	end
	local rebirths = rankOf(player)
	local state = if PerkService.hasPass(player, "AutoCrate") then Wind.autoCrateState(cfg, w, id, rebirths) else "stop"
	if state == "open" then
		local rolls = {}
		for i = 1, cfg.BuyMany do
			rolls[i] = math.random()
		end
		local free = Wind.isFreeCrate(w, id, autoAmounts[player] or 1)
		local ok, result = Wind.openCrates(cfg, w, id, autoAmounts[player] or 1, rolls, rebirths, firstScrap(player))
		if ok then
			if not free then
				PlayerData.markOnboarding(player, "ScrapCrate")
			end
			PlayerData.publishWind(player)
			Remotes.event(Remotes.Names.Events.AutoCrateOpened):FireClient(player, id, result)
			acted(player, "Crate", id)
		else
			state = "wait" -- não dá para pagar o lote (BUY 3): é falta de Scrap
		end
	end
	if state ~= "open" then -- sem Scrap também desliga: não fica ligado parado na tela
		setAutoCrate(player, nil)
		if state == "wait" then
			say(player, "AUTO OPEN OFF: not enough Scrap")
		end
	end
end

local function autoCrateTick()
	for player, id in autoCrates do
		autoOpen(player, id)
	end
end

local function autoCrate(player: Player, id: unknown, amount: unknown): (boolean, string)
	if not allowed(player) then
		return false, "Try again"
	end
	if id == false then
		setAutoCrate(player, nil)
		return true, "OK"
	end
	local w = PlayerData.wind(player)
	if w == nil or type(id) ~= "string" then
		return false, "Try again"
	end
	if not PerkService.hasPass(player, "AutoCrate") then
		return false, "AUTO OPEN pass needed"
	end
	if PaidRandom.cratesBlocked(player) then
		return false, WindConfig.CrateBlocked
	end
	local state = Wind.autoCrateState(cfg, w, id, rankOf(player))
	if state == "stop" then
		return false, "Crate locked"
	end
	autoAmounts[player] = if amount == cfg.BuyMany then cfg.BuyMany else 1
	setAutoCrate(player, id)
	task.defer(autoOpen, player, id) -- a 1ª caixa já, sem esperar o ciclo
	return true, "OK"
end

local function equip(player: Player, id: unknown): (boolean, string)
	local w = PlayerData.wind(player)
	if w == nil or type(id) ~= "string" or not allowed(player) then
		return false, "Try again"
	end
	if not Wind.usable(cfg, id, rankOf(player)) then
		return false, `Unlocks at level {cfg.Gift.Level}`
	end
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local previousIncome = Wind.activeIncome(w, cfg, level)
	local ok, reason = Wind.equip(cfg, w, id) -- o cliente já perguntou se troca a skill (Ui/SkillSwap)
	if ok then
		if table.find(w.Equipped, id) and PlayerData.markOnboarding(player, "EquippedObject") then
			task.defer(PlayerData.save, player)
		end
		if previousIncome ~= Wind.activeIncome(w, cfg, level) then
			rt(player).Income = nil
		end
		PlayerData.publishWind(player)
		if table.find(w.Equipped, id) then
			acted(player, "Equip", id)
		end
	end
	return ok, reason
end

-- Skill do objeto (G): direção do cliente; objeto, recarga e alvos no servidor. Devolve (true, recarga) ou (false, motivo?).
local function useSkill(player: Player, dx: unknown, dz: unknown): (boolean, (number | string)?)
	local w = PlayerData.wind(player)
	local x, z = Pvp.direction(dx, dz)
	local root = activeRoot(player)
	if w == nil or x == nil or z == nil or root == nil or not allowed(player) then
		return false, nil
	end
	local id = Wind.skillObject(cfg, w)
	local buff = id and Wind.activeBuff(cfg, id)
	local r = rt(player)
	local now = os.clock()
	if id == nil or buff == nil or not Wind.usable(cfg, id, rankOf(player)) or now < r.NextSkill then
		return false, nil
	end
	local radius, stars = radiusOf(player), w.Owned[id].Stars
	local pos = root.Position
	local area = Wind.skillArea(cfg, buff, radius)
	local items = breakables(player, pos.X, pos.Z, Wind.skillRange(cfg, buff, radius) + (area or 0))
	local targets = Wind.skillTargets(cfg, buff, stars, items, pos.X, pos.Z, x, z, radius)
	local cooldown = if player:GetAttribute("NoCooldown") == true
		then 0
		else Wind.value(buff.PeriodFrom or 12, buff.PeriodTo or 8, stars, cfg.MaxStars) * perk(
			player,
			"PerkCooldown"
		)
	r.NextSkill = now + cooldown
	if #targets == 0 then
		-- nada na mira: a animação sai no chão à frente, sem dano nenhum
		local far = Wind.skillRange(cfg, buff, radius) * ObjectFxConfig.EmptyAim
		local ax, az = pos.X + x * far, pos.Z + z * far
		local contacts = if ObjectFxConfig.Strikes[id] then { Vector3.new(ax, pos.Y, az) } else nil
		Remotes.unreliable(Remotes.Names.Unreliable.WindFx)
			:FireAllClients(player.UserId, id, ax, az, area or radius, contacts)
		return true, cooldown
	end
	local box = (CityService.info(targets[1]) :: MatchCity.Info).Box
	objectStrike(
		player,
		id,
		(box[1] + box[3]) / 2,
		(box[2] + box[4]) / 2,
		radius,
		buff.Seconds or 1,
		nil,
		area or radius,
		targets
	)
	if PlayerData.markOnboarding(player, "ObjectSkill") then
		PlayerData.publishWind(player) -- o passo a passo do nível 5 segue para o INDEX
	end
	return true, cooldown
end

-- Quem não pode abrir caixa (política do Roblox) recebe o objeto com skill direto, jogando e antes do 1º rebirth. Nível e rebirths do save, não dos atributos.
local GIFT_DELAY = 2.5
local function gift(player: Player)
	local w, entry = PlayerData.wind(player), PlayerData.get(player)
	if not PaidRandom.cratesBlocked(player) then
		return
	end
	if w and entry and aliveInMatch(player) and Wind.giftDue(cfg, w, entry.Level, entry.Rebirths) then
		announce(player, cfg.Gift.Id, (Wind.addCopy(cfg, w, cfg.Gift.Id)))
		PlayerData.publishWind(player)
	end
end

local function star(player: Player, id: unknown): (boolean, string, Wind.Owned?)
	local w = PlayerData.wind(player)
	if w == nil or type(id) ~= "string" or not allowed(player) then
		return false, "Try again"
	end
	if not Wind.gearsUnlocked(cfg, (player:GetAttribute("Rebirths") :: number?) or 0) then
		return false, `Gears unlock at Rebirth {cfg.GearsUnlock}`
	end
	local ok, reason = Wind.forceStar(cfg, w, id)
	if not ok then
		return false, reason
	end
	-- The final stars may also include automatic promotions from already collected pieces.
	local upgraded = w.Owned[id]
	local snapshot = { Stars = upgraded.Stars, Pieces = upgraded.Pieces }
	rt(player).NextAuto[id] = os.clock() + cfg.UpgradeStrike -- a melhoria aparece logo: ataca assim que a janela fecha
	PlayerData.markOnboarding(player, "GearUpgrade")
	PlayerData.publishWind(player)
	task.spawn(PlayerData.save, player)
	acted(player, "Upgrade", id)
	return true, reason, snapshot
end

-- Comandos de teste e entrega de compra: dá uma cópia (ou estrelas) e publica.
function WindService.give(player: Player, id: string, stars: number?): boolean
	local w = PlayerData.wind(player)
	if w == nil or Wind.find(cfg, id) == nil then
		return false
	end
	Wind.addCopy(cfg, w, id)
	if stars then
		w.Owned[id].Stars = math.clamp(math.floor(stars), 1, cfg.MaxStars)
	end
	PlayerData.publishWind(player)
	return true
end

-- Daily (1x por dia): somente o CLAIM explícito chama isto na jogabilidade normal.
local function dailyWind(player: Player): Wind.Data?
	local entry = PlayerData.get(player)
	if not player.Parent or entry == nil or not entry.Tutorial then
		return nil
	end
	return entry.Wind
end

function WindService.claimLogin(player: Player): (number?, { [string]: any }?)
	if not dailyWind(player) then
		return nil
	end
	-- VIP ganha o login em dobro: espera a checagem dos game passes (PerkService põe PassesReady), no máximo 20 s
	local waited = 0
	while player:GetAttribute("PassesReady") ~= true and player.Parent and waited < 20 do
		waited += task.wait(0.5)
	end
	-- Desconectar/perder o perfil durante a espera não consome a recompensa.
	local w = dailyWind(player)
	if w == nil then
		return nil
	end
	local day = math.floor(os.time() / 86400)
	local mult = (player:GetAttribute("PerkLogin") :: number?) or 1 -- VIP dobra só o Scrap
	local view = Retention.loginView(w.Streak, w.LoginDay, day, cfg.LoginMaxStreak, mult)
	local prize = Wind.loginPrize(cfg, view.Day, mult)
	-- Caixas e Scrap também valem no lobby; buff precisa poder começar agora, sem perder o dia esperando.
	if not Rewards.dailyCanClaim(view.Claimed, prize.Buff ~= nil, aliveInMatch(player)) then
		return nil
	end
	local streak = Wind.login(w, day, cfg.LoginMaxStreak)
	if streak == nil then
		return nil
	end
	local crates = {}
	if prize.Crate then -- grátis: não passa pela compra (sem cobrar, sem exigir Rebirth 1; fica guardado)
		for _ = 1, prize.Count do
			local got = Wind.freeCrate(cfg, w, prize.Crate, math.random())
			if got then
				local name = string.upper(nameOf(got.Id))
				local what = if got.Result == "new"
					then `NEW {name}`
					elseif got.Result == "star" then `{name} STAR UP`
					elseif got.Result == "piece" then `+1 {name} PIECE`
					else `{name} MAX` -- grátis no 5★: sem crédito, sem "+1" falso
				table.insert(crates, what)
			end
		end
	end
	if prize.Scrap > 0 then
		w.Scrap += prize.Scrap
		player:SetAttribute("Scrap", math.floor(w.Scrap))
	end
	local buff = prize.Buff
	if buff then
		-- A partida viva foi verificada imediatamente antes de consumir o dia; concede agora.
		OrbService.grantReward(player, buff.Mult, buff.Seconds)
	end
	task.spawn(PlayerData.save, player)
	PlayerData.publishWind(player)
	return streak,
		{
			Scrap = if prize.Scrap > 0 then prize.Scrap else nil,
			Buff = buff,
			Got = if #crates > 0 then table.concat(crates, " · ") else nil,
		}
end

local function onPlayer(player: Player)
	player:GetAttributeChangedSignal("Wind"):Connect(function()
		applyBonus(player)
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		applyBonus(player)
	end)
	player:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		task.delay(GIFT_DELAY, gift, player) -- depois do "LEVEL UP!": os dois avisos saem no mesmo lugar
	end)
	player:GetAttributeChangedSignal("InMatch"):Connect(function()
		gift(player)
	end)
	player:GetAttributeChangedSignal("Hp"):Connect(function()
		if not aliveInMatch(player) then
			local r = rt(player)
			r.Income = nil
			r.LastDirectKill = -math.huge
		end
	end)
	player.CharacterAdded:Connect(function()
		local r = rt(player)
		r.Income = nil
		r.LastDirectKill = -math.huge
		task.defer(applyBonus, player)
	end)
	applyBonus(player)
end

function WindService.start()
	Remotes.func(Remotes.Names.Functions.WindCrate).OnServerInvoke = crate
	Remotes.func(Remotes.Names.Functions.AutoCrate).OnServerInvoke = autoCrate
	Remotes.func(Remotes.Names.Functions.WindEquip).OnServerInvoke = equip
	Remotes.func(Remotes.Names.Functions.WindSkill).OnServerInvoke = useSkill
	Remotes.func(Remotes.Names.Functions.WindStar).OnServerInvoke = star
	TornadoService.onKill(onKill)
	SkillService.onUse(onSkillUsed)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		runtime[player] = nil
		busy[player] = nil
		buckets[player] = nil
		autoCrates[player] = nil
		autoAmounts[player] = nil
	end)
	Loop.every("WindService.autoCrate", WindConfig.AutoCrateSeconds, autoCrateTick)
	Loop.every("WindService.auto", AUTO_TICK, autoTick)
end

return WindService
