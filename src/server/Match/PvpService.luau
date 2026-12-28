--!strict
-- PvP entre tornados (o servidor decide tudo). Números em Config/PvpConfig, fórmulas em Logic/Pvp.
--   * Vida própria (atributos Hp/MaxHp; não usa a vida do Humanoid) que regenera fora de combate.
--   * PULL (clique; antes BLAST): círculo em volta do tornado. PullCharge ao apertar marca a hora do servidor (atributo
--     PullHold, os clientes desenham por ele); enquanto segura, cada tique puxa e dá um pouco de dano (holdTick); Burst ao
--     soltar puxa e, PullSeconds depois, solta a micro explosão. Carga, alcance, recarga e quem é puxado: tudo no
--     servidor (Logic/Pvp: pullCharge, pullReach, burstHits, canPullPlayer, pullStuds).
--   * Skills (Q) ficam no SkillService, que usa PvpService.knock para mover outros jogadores.
--   * Derrota por jogador: perde DeathXpLoss do XP da barra (nunca nível). O tornado se dispersa, recompõe e ganha escudo de
--     Shield.Spawn s (ShieldUntil, hora do servidor); protegido não ataca jogadores. Recompensa: ver PvpReward.
--     Morte sem jogador (/kill, reset) segue a regra antiga (applyDeath).
--   * Só luta quem tem até LevelGap níveis e RebirthGap rebirths de diferença (aviso para quem tenta); briga em andamento continua.
--   * Escudo de Shield.Evolve s no EVOLVE: não leva nem dá dano/empurrão em jogadores, não cura.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pvp = require(Shared.Logic.Pvp)
local PvpReward = require(Shared.Logic.PvpReward)
local PvpConfig = require(Shared.Config.PvpConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local CityService = require(script.Parent.CityService)
local TornadoService = require(script.Parent.TornadoService)
local OrbService = require(script.Parent.OrbService)
local Leaderboards = require(script.Parent.Parent.Leaderboards)
local ReviveState = require(script.Parent.Parent.ReviveState)
local PlayerData = require(script.Parent.Parent.PlayerData)
local Loop = require(script.Parent.Parent.Loop)

local PvpService = {}

local pcfg = PvpConfig :: Pvp.Config
local tcfg = TornadoConfig :: Tornado.Config

type State = {
	LastHit: number,
	NextBurst: number,
	EvolveUntil: number,
	NextNotice: number,
	ChargeAt: number?, -- hora do servidor em que a carga começou (nil = não está segurando)
	PullImmuneUntil: number, -- não pode ser puxado de novo até esta hora
	Loaded: boolean, -- false = ainda carregando a cidade (parado): protegido, e o escudo de Spawn não começou
}

local states: { [Player]: State } = {}

-- Quem quer saber de cada PULL aceito (quests): (jogador).
local pullListeners: { (Player) -> () } = {}
function PvpService.onPull(callback: (Player) -> ())
	table.insert(pullListeners, callback)
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

function PvpService.rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end
local rootOf = PvpService.rootOf

-- Vida máxima do nível + bônus dos Objetos no Vento (atributo WindHp, posto pelo WindService).
local function maxHpOf(player: Player, level: number): number
	return Pvp.maxHp(pcfg, level) * (1 + ((player:GetAttribute("WindHp") :: number?) or 0))
end

function PvpService.levelOf(player: Player): number
	return (player:GetAttribute("TornadoLevel") :: number?) or 1
end
local levelOf = PvpService.levelOf

function PvpService.alive(player: Player): boolean
	return states[player] ~= nil
		and player:GetAttribute("InMatch") == true
		and ((player:GetAttribute("Hp") :: number?) or 0) > 0
		and rootOf(player) ~= nil
end
local alive = PvpService.alive

local defeats: { [number]: number } = {} -- derrotas por UserId (id único de cada uma)
local ledger = PvpReward.newLedger() -- só deste servidor: trocar de servidor zera o intervalo da dupla

local function shielded(player: Player): boolean
	local state = states[player]
	if state and not state.Loaded then
		return true
	end
	return ((player:GetAttribute("ShieldUntil") :: number?) or 0) > now()
end

local function shield(player: Player, seconds: number)
	local current = (player:GetAttribute("ShieldUntil") :: number?) or 0
	player:SetAttribute("ShieldUntil", math.max(current, now() + seconds))
end

-- Cliente terminou de carregar (uma vez por entrada; repetir o remote não renova o escudo).
local function onLoaded(player: Player)
	local state = states[player]
	if state == nil or state.Loaded then
		return
	end
	state.Loaded = true
	if player.Character then -- sem personagem ainda: o onCharacter dá o escudo
		shield(player, pcfg.Shield.Spawn)
	end
end

-- Na animação do EVOLVE: protegido, mas sem atacar jogadores.
local function evolving(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.EvolveUntil > now()
end

-- Aviso para quem tentou atacar (no máximo um a cada NoticeEvery).
local function notice(attacker: Player, text: string)
	local state = states[attacker]
	if state and now() >= state.NextNotice then
		state.NextNotice = now() + pcfg.NoticeEvery
		Remotes.event(Remotes.Names.Events.Notice):FireClient(attacker, text)
	end
end

local function inSafeZone(player: Player): boolean
	local root = rootOf(player)
	return root ~= nil and CityService.inSafeZone(root.Position.X, root.Position.Z)
end

-- Ponto único de dano e empurrão entre jogadores (damage e knock): safe zone, tutorial e diferença de nível.
local function canFight(victim: Player, attacker: Player): boolean
	if inSafeZone(victim) or inSafeZone(attacker) then
		return false
	end
	local learning =
		Pvp.learning(attacker:GetAttribute("TutorialDone") :: boolean?, victim:GetAttribute("TutorialDone") :: boolean?)
	if learning then
		if learning == "victim" then
			notice(attacker, "That player is still learning!")
		end
		return false
	end
	local fightUntil = (attacker:GetAttribute(Pvp.fightKey(victim.UserId)) :: number?) or 0
	local rebirthsA = (attacker:GetAttribute("Rebirths") :: number?) or 0
	local rebirthsV = (victim:GetAttribute("Rebirths") :: number?) or 0
	if Pvp.canFight(pcfg, levelOf(attacker), levelOf(victim), fightUntil - now(), rebirthsA, rebirthsV) then
		return true
	end
	-- só o motivo que barrou (o cliente pinta pelo começo do texto: InterfaceController)
	local gap = if math.abs(rebirthsA - rebirthsV) > pcfg.RebirthGap
		then `{pcfg.RebirthGap} rebirths`
		else `{pcfg.LevelGap} levels`
	notice(attacker, `You can't attack players more than {gap} away from you!`)
	return false
end

local function endFight(a: Player, b: Player)
	a:SetAttribute(Pvp.fightKey(b.UserId), nil)
	b:SetAttribute(Pvp.fightKey(a.UserId), nil)
end

local function applyDeath(player: Player): (number?, number?)
	player:SetAttribute("Hp", 0)
	local entry = PlayerData.get(player)
	if entry then
		local level, xp = entry.Level, entry.Xp
		local root = rootOf(player)
		if root then
			ReviveState.record(player, { CFrame = root.CFrame, Level = level, Xp = xp, Rebirths = entry.Rebirths })
		end
		PlayerData.setTornado(player, Pvp.levelAfterDeath(level, xp), 0, entry.Rebirths)
		return level, xp
	end
	return nil, nil
end

-- Derrota por outro jogador: perde DeathXpLoss do XP já acumulado na barra do nível (nunca cai de nível, forma nem
-- rebirth). A morte é registrada no ReviveState (Revive Here / Revive & Evolve). A recompensa de quem derrubou passa
-- por PvpReward.claim (id por derrota + intervalo da dupla); fora dela, nem bônus nem placar.
local function kill(victim: Player, killer: Player)
	endFight(victim, killer) -- morreu: a briga acabou
	victim:SetAttribute("Hp", 0) -- já morto: damage()/knock() recusam a partir daqui (sem morte dupla)
	local entry = PlayerData.get(victim)
	local level, before = nil, nil
	if entry then
		level, before = entry.Level, entry.Xp
		local root = rootOf(victim)
		if root then
			ReviveState.record(victim, { CFrame = root.CFrame, Level = level, Xp = before, Rebirths = entry.Rebirths })
		end
		PlayerData.setTornado(victim, level, (Pvp.xpAfterDeath(pcfg, before)), entry.Rebirths)
	end
	defeats[victim.UserId] = (defeats[victim.UserId] or 0) + 1
	local t = now()
	local boost = 0
	if
		PvpReward.claim(
			ledger,
			pcfg,
			killer.UserId,
			victim.UserId,
			PvpReward.defeatId(victim.UserId, defeats[victim.UserId]),
			t
		)
	then
		boost = TornadoService.grantDestroyBoost(killer)
		Leaderboards.addKill(killer)
	end
	Remotes.event(Remotes.Names.Events.Died)
		:FireClient(victim, killer.DisplayName, level, before, levelOf(killer), killer.UserId)
	Remotes.event(Remotes.Names.Events.Killed):FireClient(killer, victim.DisplayName, boost)
	Remotes.event(Remotes.Names.Events.KillFeed):FireAllClients(killer.DisplayName, victim.DisplayName)
	local humanoid = victim.Character and victim.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = 0 -- o MatchService renasce no ponto de nascimento
	end
end

-- Dano de PvP. Recusa se alguém está morto, se a vítima tem escudo ou se quem ataca está evoluindo.
local function damage(victim: Player, attacker: Player, amount: number)
	-- protegido (nascer/recompor/EVOLVE) nem leva nem dá dano em jogador; a cidade continua destrutível
	if
		victim == attacker
		or not alive(victim)
		or not alive(attacker)
		or shielded(victim)
		or shielded(attacker)
		or evolving(attacker)
	then
		return
	end
	if not canFight(victim, attacker) then
		return
	end
	local fightUntil = now() + pcfg.FightSeconds
	attacker:SetAttribute(Pvp.fightKey(victim.UserId), fightUntil)
	victim:SetAttribute(Pvp.fightKey(attacker.UserId), fightUntil)
	states[victim].LastHit = now()
	local bonus = (attacker:GetAttribute("PerkDamage") :: number?) or 1 -- compras (PerkService)
	local hp = (victim:GetAttribute("Hp") :: number) - amount * bonus
	if hp <= 0 then
		kill(victim, attacker)
	else
		victim:SetAttribute("Hp", hp)
	end
end

-- Segurando o PULL há mais que Pull.SlowAfter: anda mais devagar (TornadoService.applySpeed lê PullSpeed).
local function setCharging(player: Player, on: boolean)
	local speed = if on then pcfg.Pull.HoldSpeed else nil
	if player:GetAttribute("PullSpeed") ~= speed then
		player:SetAttribute("PullSpeed", speed)
		TornadoService.applySpeed(player)
	end
end

-- Empurra/puxa a vítima: o cliente dela move o próprio tornado (dono da física). Escudo protege.
-- Devolve true se o empurrão foi mandado.
function PvpService.knock(victim: Player, attacker: Player, vx: number, vz: number, seconds: number): boolean
	if
		alive(victim)
		and not shielded(victim)
		and not shielded(attacker)
		and not evolving(attacker)
		and canFight(victim, attacker)
	then
		Remotes.event(Remotes.Names.Events.Knock):FireClient(victim, vx, vz, seconds)
		return true
	end
	return false
end

-- Começo da carga (nil = soltou). O atributo leva a hora para os clientes (PullFx, CrowdClient).
local function setCharge(player: Player, at: number?)
	states[player].ChargeAt = at
	player:SetAttribute("PullHold", at)
end

-- Puxa os tornados iguais ou menores do círculo (curto, com `immune` segundos de pausa); os maiores não se mexem.
local function pullPlayers(player: Player, pos: Vector3, charge: number, immune: number)
	if evolving(player) then
		return
	end
	local t, level = now(), levelOf(player)
	local radius = Tornado.radius(tcfg, level)
	for _, other in Players:GetPlayers() do
		local r = if other ~= player then rootOf(other) else nil
		local otherState = states[other]
		if r == nil or otherState == nil then
			continue
		end
		local ox, oz = r.Position.X - pos.X, r.Position.Z - pos.Z
		local dist = math.sqrt(ox * ox + oz * oz)
		local victimRadius = Tornado.radius(tcfg, levelOf(other))
		if
			dist > 1e-3
			and Pvp.burstHits(pcfg, pos.X, pos.Z, r.Position.X, r.Position.Z, radius, victimRadius, charge)
			and Pvp.canPullPlayer(level, levelOf(other), otherState.PullImmuneUntil - t)
		then
			local speed = Pvp.pullStuds(pcfg, dist, radius) / pcfg.Pull.PullSeconds
			if
				speed > 0
				and PvpService.knock(other, player, -ox / dist * speed, -oz / dist * speed, pcfg.Pull.PullSeconds)
			then
				otherState.PullImmuneUntil = t + immune -- só gasta a imunidade se puxou
			end
		end
	end
end

-- Dano do PULL no círculo: tornados (hpShare da vida máxima de quem ataca), construções (`seconds` do dano passivo) e orbs.
local function hitAround(player: Player, pos: Vector3, charge: number, hpShare: number, seconds: number, orbs: number)
	local level = levelOf(player)
	local radius = Tornado.radius(tcfg, level)
	local reach = Pvp.pullReach(pcfg, radius, charge, true)
	for _, other in Players:GetPlayers() do
		local r = if other ~= player then rootOf(other) else nil
		if
			r
			and Pvp.burstHits(
				pcfg,
				pos.X,
				pos.Z,
				r.Position.X,
				r.Position.Z,
				radius,
				Tornado.radius(tcfg, levelOf(other)),
				charge
			)
		then
			damage(other, player, hpShare * Pvp.maxHp(pcfg, level))
		end
	end
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local windBlast = (player:GetAttribute("WindBlast") :: number?) or 0
	TornadoService.hitCity(player, pos.X, pos.Z, reach, Tornado.dps(tcfg, level, rebirths) * seconds * (1 + windBlast))
	OrbService.pull(player, function(ox, oz)
		return (ox - pos.X) ^ 2 + (oz - pos.Z) ^ 2 <= reach * reach
	end, orbs)
end

-- Um tique segurando o PULL há `held` segundos.
local function holdTick(player: Player, held: number, dt: number)
	local root = rootOf(player)
	if root == nil then
		return
	end
	local hold = pcfg.Pull.Hold
	local charge = Pvp.pullCharge(pcfg, held)
	pullPlayers(player, root.Position, charge, hold.ImmuneSeconds)
	hitAround(player, root.Position, charge, hold.HpShare * dt, hold.City * dt, hold.Orbs)
end

local nextPrune = 0

local function step(dt: number)
	local t = now()
	if t >= nextPrune then
		nextPrune = t + pcfg.PairCooldown
		PvpReward.prune(ledger, t)
	end
	for _, player in Players:GetPlayers() do
		local chargeAt = states[player].ChargeAt
		if chargeAt and (not alive(player) or t - chargeAt > pcfg.Pull.MaxCharging) then
			-- morreu, ou soltar nunca chegou: não puxa para sempre, e paga a recarga
			setCharge(player, nil)
			states[player].NextBurst = t + pcfg.Burst.Cooldown
			chargeAt = nil
		end
		if not alive(player) then
			continue
		end
		-- lento só depois de SlowAfter segurando (Logic/Pvp.pullSpeed); toque rápido nunca chega a isso
		setCharging(player, chargeAt ~= nil and Pvp.pullSpeed(pcfg, t - chargeAt) < 1)
		if chargeAt and Pvp.pullHolding(pcfg, t - chargeAt) then
			holdTick(player, t - chargeAt, math.min(dt, 0.5))
		end
		local hp = player:GetAttribute("Hp") :: number
		local elapsed = t - states[player].LastHit
		local healed = Pvp.regen(pcfg, hp, maxHpOf(player, levelOf(player)), elapsed, dt)
		if healed ~= hp then
			player:SetAttribute("Hp", healed)
		end
	end
end

local function onPullCharge(player: Player)
	local state = states[player]
	if state == nil or not alive(player) or state.ChargeAt ~= nil then
		return
	end
	setCharge(player, math.max(now(), state.NextBurst)) -- apertou na recarga: a carga só conta quando ela acaba
end

-- Micro explosão do PULL ao soltar: o golpe base em volta do tornado, no alcance da carga.
local function explode(player: Player, charge: number)
	local root = rootOf(player)
	if root == nil or not alive(player) then
		return
	end
	local pos = root.Position
	hitAround(player, pos, charge, pcfg.Burst.HpShare, pcfg.Burst.CitySeconds, pcfg.Pull.Orbs)
	if ((player:GetAttribute("WindBlast") :: number?) or 0) > 0 then -- Sorveteria: a explosão solta bolas de sorvete
		local half = Pvp.pullReach(pcfg, Tornado.radius(tcfg, levelOf(player)), charge, true) * 0.5
		Remotes.unreliable(Remotes.Names.Unreliable.WindFx)
			:FireAllClients(player.UserId, "IceCreamStand", pos.X, pos.Z, half)
	end
end

local function onBurst(player: Player, dx: any, dz: any)
	local state = states[player]
	if state == nil then
		return
	end
	local t = now()
	local chargeAt = state.ChargeAt
	setCharge(player, nil)
	setCharging(player, false)
	if not alive(player) or t < state.NextBurst then
		return
	end
	state.NextBurst = t + pcfg.Burst.Cooldown
	for _, listener in pullListeners do
		task.spawn(listener, player)
	end
	local root = rootOf(player) :: BasePart
	local x, z = Pvp.direction(dx, dz)
	if x == nil or z == nil then
		local look = root.CFrame.LookVector
		x, z = Pvp.direction(look.X, look.Z)
		if x == nil or z == nil then
			return
		end
	end
	-- carga pela hora do SERVIDOR (sem PullCharge = toque); Logic limita ao máximo
	local charge = Pvp.pullCharge(pcfg, if chargeAt then t - chargeAt else 0)
	-- fase 1: puxa; fase 2: micro explosão
	pullPlayers(player, root.Position, charge, pcfg.Pull.ImmuneSeconds)
	Remotes.unreliable(Remotes.Names.Unreliable.BurstFx):FireAllClients(player.UserId, x, z, charge)
	task.delay(pcfg.Pull.PullSeconds, explode, player, charge)
end

local function onPlayer(player: Player)
	states[player] = {
		LastHit = -math.huge,
		NextBurst = 0,
		EvolveUntil = 0,
		NextNotice = 0,
		ChargeAt = nil,
		PullImmuneUntil = 0,
		Loaded = false,
	}
	local lastLevel = levelOf(player)
	local function onCharacter(character: Model)
		local maxHp = maxHpOf(player, levelOf(player))
		player:SetAttribute("MaxHp", maxHp)
		player:SetAttribute("Hp", maxHp)
		if states[player].Loaded then
			player:SetAttribute("ShieldUntil", now() + pcfg.Shield.Spawn)
		else
			task.delay(pcfg.Shield.LoadMax, onLoaded, player)
		end
		states[player].LastHit = -math.huge
		setCharge(player, nil) -- renasceu: solta a carga (e a lentidão)
		setCharging(player, false)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Once(function()
			-- Mortes sem atacante (por exemplo /kill). PvP já aplicou a regra e marcou Hp = 0.
			if character == player.Character and ((player:GetAttribute("Hp") :: number?) or 0) > 0 then
				applyDeath(player)
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	-- vida máxima mudou (nível ou Objetos no Vento): mantém a mesma porcentagem de vida
	local function refreshMax()
		local newMax = maxHpOf(player, levelOf(player))
		local oldMax = (player:GetAttribute("MaxHp") :: number?) or newMax
		local hp = (player:GetAttribute("Hp") :: number?) or newMax
		player:SetAttribute("MaxHp", newMax)
		if hp > 0 then
			player:SetAttribute("Hp", Pvp.rescale(hp, oldMax, newMax))
		end
	end
	player:GetAttributeChangedSignal("WindHp"):Connect(refreshMax)
	player:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		local level = levelOf(player)
		refreshMax()
		if level > lastLevel then
			local seconds = Tornado.evolveSeconds(tcfg, lastLevel, level)
			states[player].EvolveUntil = now() + seconds
			shield(player, pcfg.Shield.Evolve)
		end
		lastLevel = level
	end)
end

-- Comando de teste (/cd): zera a recarga da rajada (a do Q é do SkillService).
function PvpService.resetCooldowns(player: Player)
	local state = states[player]
	if state then
		state.NextBurst = 0
	end
end

function PvpService.start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		for _, other in Players:GetPlayers() do
			other:SetAttribute(Pvp.fightKey(player.UserId), nil)
		end
	end)
	Remotes.event(Remotes.Names.Events.Burst).OnServerEvent:Connect(onBurst)
	Remotes.event(Remotes.Names.Events.PullCharge).OnServerEvent:Connect(onPullCharge)
	Remotes.event(Remotes.Names.Events.Loaded).OnServerEvent:Connect(onLoaded)
	Loop.every("PvpService", TornadoConfig.Tick, step)
end

return PvpService
