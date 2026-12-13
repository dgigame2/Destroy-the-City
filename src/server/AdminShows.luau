--!strict
-- Shows dos eventos ADMIN COW PARTY, SHARK ATTACK, METEOR STORM e SHARK & COW PARTY (números em MonetizationConfig.Admin).
-- O servidor sorteia onde cai, derruba/paga e avisa o cliente (AdminFx) só para desenhar.
-- shortcut: o ponto sai perto de um jogador na partida (não há mapa de pontos de queda); sem ninguém na partida, nada cai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Wind = require(Shared.Logic.Wind)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)

local CityService = require(script.Parent.Match.CityService)
local PlayerData = require(script.Parent.PlayerData)

local AdminShows = {}

local IMPACT_DELAY = 1.5 -- s entre o aviso (círculo/vaca no ar) e a queda
local SCATTER = 45 -- studs: distância máxima do jogador sorteado até o ponto de queda
local STEP = 0.5 -- s entre os golpes do tubarão
local SHARK_HITS = 4 -- construções por golpe do tubarão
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

-- Ponto sorteado perto de um jogador da partida (nil se não há ninguém).
local function pickSpot(): (number?, number?)
	local spots: { Vector3 } = {}
	for _, player in players() do
		local at = rootOf(player)
		if at then
			table.insert(spots, at) -- quem está reaparecendo (sem root) não cancela a rodada
		end
	end
	if #spots == 0 then
		return nil, nil
	end
	local pos = spots[rng:NextInteger(1, #spots)]
	local angle, dist = rng:NextNumber(0, math.pi * 2), rng:NextNumber(10, SCATTER)
	return pos.X + math.cos(angle) * dist, pos.Z + math.sin(angle) * dist
end

-- Paga Scrap (e Gears depois do rebirth que abre Gears) a quem está dentro do raio.
local function pay(x: number, z: number, radius: number, scrap: number, gears: number)
	for _, player in players() do
		local pos = rootOf(player)
		local w = PlayerData.wind(player)
		if pos and w and (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(x, 0, z)).Magnitude <= radius then
			w.Scrap += scrap
			local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
			if gears > 0 and Wind.gearsUnlocked(WindConfig, rebirths) then
				w.Gears += gears
			end
			player:SetAttribute("Scrap", math.floor(w.Scrap))
			PlayerData.publishWind(player)
		end
	end
end

local function smash(x: number, z: number, radius: number, limit: number)
	for _, id in CityService.query(x, z, radius, limit) do
		CityService.hit(id, KILL_DAMAGE, nil)
	end
end

-- Cada show roda até acabar o tempo do evento (`untilAt()`, os.time; comprar de novo estende).
local function loop(def: Def, untilAt: () -> number, step: (Def) -> ())
	task.spawn(function()
		while os.time() < untilAt() do
			step(def)
			task.wait(def.Every)
		end
	end)
end

local function cow(def: Def)
	local x, z = pickSpot()
	if x == nil or z == nil then
		return
	end
	fire("Cow", x, z, 0, 0, IMPACT_DELAY)
	task.delay(IMPACT_DELAY, function()
		pay(x, z, def.Radius, def.Scrap, 0)
	end)
end

local function meteor(def: Def)
	local x, z = pickSpot()
	if x == nil or z == nil then
		return
	end
	fire("Meteor", x, z, 0, 0, IMPACT_DELAY)
	task.delay(IMPACT_DELAY, function()
		smash(x, z, def.Radius, 12)
		pay(x, z, def.Radius * 1.5, def.Scrap, def.Gears)
	end)
end

local function shark(def: Def)
	local x, z = pickSpot()
	if x == nil or z == nil then
		return
	end
	local angle = rng:NextNumber(0, math.pi * 2)
	local dx, dz = math.cos(angle), math.sin(angle)
	local half = def.Length / 2
	local sx, sz, ex, ez = x - dx * half, z - dz * half, x + dx * half, z + dz * half
	local seconds = def.Length / def.Speed
	fire("Shark", sx, sz, ex, ez, seconds)
	task.spawn(function()
		local started = os.clock() -- tempo real, igual ao cliente: atraso do servidor não estica o ataque
		local t = 0
		while t < seconds do
			local a = t / seconds
			smash(sx + (ex - sx) * a, sz + (ez - sz) * a, def.Radius, SHARK_HITS)
			task.wait(STEP)
			t = os.clock() - started
		end
	end)
end

-- SHARK & COW PARTY: uma vaca por rodada e um tubarão a cada def.SharkEvery rodadas (a 1ª já traz o tubarão).
local partyRound = 0
local function party(def: Def)
	cow(def)
	if partyRound % def.SharkEvery == 0 then
		shark(def)
	end
	partyRound += 1
end

local STEPS: { [string]: (Def) -> () } = { Cow = cow, Meteor = meteor, Shark = shark, Party = party }

-- Chamado por AdminEvents quando um evento novo liga; `untilAt()` = fim do evento (os.time).
function AdminShows.start(def: Def, untilAt: () -> number)
	local step = STEPS[def.Kind]
	if step then
		loop(def, untilAt, step)
	end
end

return AdminShows
