--!strict
-- Skills (Q) dos tornados: uma por forma (Config/SkillConfig, zonas em Logic/Skills). O servidor decide tudo:
--   * Q (remote Special, direção e ponto mirado): confere vida, forma, recarga e alcance; cria a skill ativa.
--   * A cada Tick: cada zona dá dano na cidade (paga XP) e pode puxar/empurrar/arrastar tornados
--     (PvpService.knock: o cliente da vítima move o próprio tornado). Rastro de fogo dura TrailSeconds.
--   * No fim: explosão que cresce com o que a skill destruiu (até o limite).
--   * Efeito para todos: SkillFx (início; cada cliente calcula as zonas igual) e SkillEndFx (explosão).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pvp = require(Shared.Logic.Pvp)
local Skills = require(Shared.Logic.Skills)
local SkillConfig = require(Shared.Config.SkillConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)
local Tornadoes = require(Shared.Tornadoes)

local OrbService = require(script.Parent.OrbService)
local PvpService = require(script.Parent.PvpService)
local TornadoService = require(script.Parent.TornadoService)
local Loop = require(script.Parent.Parent.Loop)

local SkillService = {}

local tcfg = TornadoConfig :: Tornado.Config
local KNOCK_SECONDS = TornadoConfig.Tick * 1.5 -- cada empurrão dura até o próximo tick

type Active = {
	Player: Player,
	Def: any,
	Index: number,
	OY: number,
	Start: number,
	OX: number,
	OZ: number,
	DX: number,
	DZ: number,
	Radius: number,
	Level: number,
	Rebirths: number,
	CX: number, -- última posição do tornado (se ele morrer ou sair, a skill acaba na hora, sem explosão)
	CZ: number,
	Collected: number,
	Trail: { { X: number, Z: number, R: number, Until: number } },
	NextTrail: number,
	Done: boolean, -- já explodiu (o rastro de fogo ainda pode estar queimando)
}

local actives: { Active } = {}
local nextSkill: { [Player]: number } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function cityDps(a: Active): number
	return Tornado.dps(tcfg, a.Level, a.Rebirths)
end

-- Tornados (menos quem usou) dentro do círculo.
local function victims(a: Active, x: number, z: number, r: number): { { Player: Player, X: number, Z: number } }
	local list = {}
	for _, other in Tornadoes.list() do
		if other ~= a.Player and PvpService.alive(other) then
			local p = (PvpService.rootOf(other) :: BasePart).Position
			if Vector2.new(p.X - x, p.Z - z).Magnitude <= r then
				table.insert(list, { Player = other, X = p.X, Z = p.Z })
			end
		end
	end
	return list
end

-- Marca o que a skill derruba (CityCause): no cliente cai no lugar, sem ir para o tornado; no Black Hole vai até o núcleo.
local function causeOf(a: Active): { Owner: number, Start: number }
	return { Owner = a.Player.UserId, Start = a.Start }
end

local function zoneTick(a: Active, zone: Skills.Zone, dt: number)
	local def = a.Def
	if def.CityRate > 0 then -- 0 = a zona só avisa (o raio bate inteiro no fim)
		a.Collected += TornadoService.hitCity(
			a.Player,
			zone.X,
			zone.Z,
			zone.R,
			cityDps(a) * def.CityRate * dt,
			nil,
			causeOf(a),
			TornadoService.reportHits(a.Player)
		)
	end
	if def.Orbs then
		OrbService.collectAt(a.Player, zone.X, zone.Z, zone.R, def.Orbs.Cap) -- mesmo ganho de XP das orbs de sempre
	end
	if not def.Pull and not def.Drag then
		return
	end
	for _, v in victims(a, zone.X, zone.Z, zone.R) do
		if def.Pull then
			-- positivo puxa para o centro; negativo empurra para fora (Wind Burst)
			local x, z = Pvp.direction(zone.X - v.X, zone.Z - v.Z)
			if x == nil or z == nil then
				x, z = a.DX, a.DZ
			end
			PvpService.knock(v.Player, a.Player, (x :: number) * def.Pull, (z :: number) * def.Pull, KNOCK_SECONDS)
		end
		if def.Drag then
			PvpService.knock(v.Player, a.Player, a.DX * def.Drag, a.DZ * def.Drag, KNOCK_SECONDS)
		end
	end
end

local function finish(a: Active)
	local def = a.Def
	local burst = def.Burst
	if burst == nil then
		return
	end
	local x, z = Skills.burstAt(def, a.CX, a.CZ, a.OX, a.OZ, a.DX, a.DZ, a.Radius)
	local mult = Skills.burstMult(def, a.Collected)
	local r = burst.Size * a.Radius
	TornadoService.hitCity(
		a.Player,
		x,
		z,
		r,
		cityDps(a) * burst.City * mult,
		nil,
		causeOf(a),
		TornadoService.reportHits(a.Player)
	)
	Remotes.unreliable(Remotes.Names.Unreliable.SkillEndFx)
		:FireAllClients(a.Player.UserId, x, z, r, mult, a.Index, a.OY)
end

local boostToken: { [Player]: number } = {} -- corrida (SpeedBoost) em andamento por jogador

local function step(dt: number)
	local t = now()
	for i = #actives, 1, -1 do
		local a = actives[i]
		local def = a.Def
		local hp = a.Player:GetAttribute("Hp") :: number?
		local rebirths = (a.Player:GetAttribute("Rebirths") :: number?) or 0
		local downgraded = PvpService.levelOf(a.Player) < a.Level or rebirths ~= a.Rebirths
		if a.Player.Parent == nil or (hp ~= nil and hp <= 0) or downgraded then
			-- dono morreu, saiu, renasceu ou baixou de nível: a skill acaba ali (sem o raio/dano do nível antigo).
			-- Só isso cancela: o corpo sumir por um instante não.
			if def.SpeedBoost and a.Player.Parent then
				boostToken[a.Player] = (boostToken[a.Player] or 0) + 1 -- cancela o fim agendado
				a.Player:SetAttribute("SkillSpeed", nil)
				TornadoService.applySpeed(a.Player)
			end
			table.remove(actives, i)
			continue
		end
		local root = PvpService.rootOf(a.Player)
		if root then
			a.CX, a.CZ = root.Position.X, root.Position.Z
		end
		local elapsed = t - a.Start
		local running = elapsed < Skills.duration(def) -- depois do fim só as chamas já criadas queimam
		local zones = if running then Skills.zones(def, elapsed, a.CX, a.CZ, a.OX, a.OZ, a.DX, a.DZ, a.Radius) else {}
		for _, zone in zones do
			zoneTick(a, zone, dt)
		end
		if def.Trail then
			if running and zones[1] and t >= a.NextTrail then
				a.NextTrail = t + 0.4
				local zone = zones[1]
				table.insert(a.Trail, { X = zone.X, Z = zone.Z, R = zone.R * 0.7, Until = t + def.TrailSeconds })
			end
			for _, fire in a.Trail do
				if fire.Until > t then
					a.Collected += TornadoService.hitCity(
						a.Player,
						fire.X,
						fire.Z,
						fire.R,
						cityDps(a) * def.TrailRate * dt,
						nil,
						causeOf(a),
						TornadoService.reportHits(a.Player)
					)
				end
			end
		end
		local trailLeft = def.Trail and a.Trail[#a.Trail] and a.Trail[#a.Trail].Until > t
		if elapsed >= Skills.duration(def) and not a.Done then
			a.Done = true
			finish(a)
		end
		if a.Done and not trailLeft then
			table.remove(actives, i)
		end
	end
end

-- Quem quer saber quando alguém usou o Q (Objetos no Vento: Avião): (jogador, x, z, dirX, dirZ, raio).
type UseListener = (Player, number, number, number, number, number) -> ()
local useListeners: { UseListener } = {}
function SkillService.onUse(callback: UseListener)
	table.insert(useListeners, callback)
end

local function onSkill(player: Player, dx: any, dz: any, ax: any, az: any): string?
	if not PvpService.alive(player) then
		return nil
	end
	local t = now()
	if t < (nextSkill[player] or 0) then
		return nil
	end
	local level = PvpService.levelOf(player)
	local index, def = Skills.forForm(SkillConfig, Tornado.form(tcfg, level))
	local root = PvpService.rootOf(player) :: BasePart
	local x, z = Pvp.direction(dx, dz)
	if x == nil or z == nil then
		local look = root.CFrame.LookVector
		x, z = Pvp.direction(look.X, look.Z)
		if x == nil or z == nil then
			x, z = 0, 1
		end
	end
	nextSkill[player] = if player:GetAttribute("NoCooldown") == true
		then nil -- /nocd (comando de teste)
		else t + def.Cooldown * ((player:GetAttribute("PerkCooldown") :: number?) or 1)
	local pos = root.Position
	local radius = Tornado.radius(tcfg, level)
	local tx, tz = Skills.aimPoint(def, pos.X, pos.Z, radius, ax, az)
	tx, tz = Skills.aimFront(def, pos.X, pos.Z, radius, tx, tz, x :: number, z :: number)
	local aimed = tx ~= nil
	if aimed then
		def = Skills.aimed(def)
		local mx, mz = Pvp.direction((tx :: number) - pos.X, (tz :: number) - pos.Z)
		if mx ~= nil and mz ~= nil then
			x, z = mx, mz
		end
	end
	local ox, oz = tx or pos.X, tz or pos.Z
	table.insert(actives, {
		Player = player,
		Def = def,
		Index = index,
		OY = pos.Y,
		Start = t,
		OX = ox,
		OZ = oz,
		DX = x :: number,
		DZ = z :: number,
		Radius = radius,
		Level = level,
		Rebirths = (player:GetAttribute("Rebirths") :: number?) or 0,
		CX = pos.X,
		CZ = pos.Z,
		Collected = 0,
		Trail = {},
		NextTrail = 0,
		Done = false,
	})
	TornadoService.skillStarted(player, Skills.duration(def) + (if def.Trail then def.TrailSeconds else 0))
	if def.SpeedBoost then -- corrida: o tornado do jogador anda mais rápido enquanto a skill dura
		local token = (boostToken[player] or 0) + 1
		boostToken[player] = token
		player:SetAttribute("SkillSpeed", def.SpeedBoost)
		TornadoService.applySpeed(player)
		task.delay(Skills.duration(def), function()
			if boostToken[player] == token then -- só a corrida mais recente encerra o bônus
				player:SetAttribute("SkillSpeed", nil)
				TornadoService.applySpeed(player)
			end
		end)
	end
	Remotes.unreliable(Remotes.Names.Unreliable.SkillFx)
		:FireAllClients(index, player.UserId, t, ox, pos.Y, oz, x, z, radius, aimed)
	for _, listener in useListeners do
		task.spawn(listener, player, pos.X, pos.Z, x :: number, z :: number, radius)
	end
	return def.Name
end

-- Comando de teste (/cd).
function SkillService.resetCooldown(player: Player)
	nextSkill[player] = nil
end

-- Mudar para uma forma nova do tornado (maior que a maior já usada desde o rebirth) ou dar rebirth zera a recarga
-- de tudo (Q e PULL); subir de nível na mesma forma não. O atributo CooldownReset (contador) avisa o cliente
-- para limpar os contadores do HUD.
local function watchCooldownReset(player: Player)
	local best = Tornado.form(tcfg, PvpService.levelOf(player))
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local function check()
		local form = Tornado.form(tcfg, PvpService.levelOf(player))
		local newRebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		local reset
		reset, best = Pvp.formReset(best, form, newRebirths > rebirths)
		rebirths = newRebirths
		if reset then
			SkillService.resetCooldown(player)
			PvpService.resetCooldowns(player)
			player:SetAttribute("CooldownReset", ((player:GetAttribute("CooldownReset") :: number?) or 0) + 1)
		end
	end
	player:GetAttributeChangedSignal("TornadoLevel"):Connect(check)
	player:GetAttributeChangedSignal("Rebirths"):Connect(check)
end

function SkillService.start()
	Players.PlayerAdded:Connect(watchCooldownReset)
	for _, player in Players:GetPlayers() do
		watchCooldownReset(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		nextSkill[player] = nil
		boostToken[player] = nil
	end)
	Remotes.func(Remotes.Names.Functions.Special).OnServerInvoke = onSkill
	Loop.every("SkillService", TornadoConfig.Tick, step)
end

return SkillService
