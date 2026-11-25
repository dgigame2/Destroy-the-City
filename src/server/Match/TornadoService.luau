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

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MatchCity = require(Shared.Logic.MatchCity)
local Resistance = require(Shared.Logic.Resistance)
local Tornado = require(Shared.Logic.Tornado)
local MatchConfig = require(Shared.Config.MatchConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local CityService = require(script.Parent.CityService)
local PlayerData = require(script.Parent.Parent.PlayerData)
local MatchService = require(script.Parent.MatchService)

local TornadoService = {}

local cfg = TornadoConfig :: Tornado.Config
local rcfg = MatchConfig.Resistance

-- Grupos de colisão: o tornado atravessa construções e destroços, mas pisa no chão.
-- O cliente põe as próprias peças nos grupos (a cidade só existe no cliente).
local function registerCollisionGroups()
	for _, name in { "Tornado", "CityBuildings" } do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	PhysicsService:CollisionGroupSetCollidable("Tornado", "CityBuildings", false)
end

local evolvingUntil: { [Player]: number } = {} -- animação do EVOLVE em andamento

local function levelOf(player: Player): number
	return (player:GetAttribute("TornadoLevel") :: number?) or 1
end

local function applySpeed(player: Player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Tornado.walkSpeed(cfg, levelOf(player))
	end
end

-- Soma o XP como veio. O bônus de rebirth é só da destruição (hitCity): o XP por matar já é parte da barra da vítima.
function TornadoService.give(player: Player, gain: number)
	local entry = PlayerData.get(player)
	if entry == nil then
		return -- save ainda não carregou
	end
	local xp = Tornado.addXp(cfg, entry.Level, entry.Xp, gain, entry.Rebirths)
	PlayerData.setTornado(player, entry.Level, xp, entry.Rebirths)
end

-- EVOLVE: sobe os níveis pagos (o cliente só pede; o servidor confere). Virou outra forma: para na animação.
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
	local seconds = Tornado.evolveSeconds(cfg, from, level)
	evolvingUntil[player] = os.clock() + seconds
	PlayerData.setTornado(player, level, xp, entry.Rebirths)
	applySpeed(player)
	-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and Tornado.form(cfg, from) ~= Tornado.form(cfg, level) then
		humanoid.WalkSpeed = 0
		task.delay(seconds, applySpeed, player)
	end
	return true
end

-- Volta ao nível 1 com +1 rebirth (+1 no nível máximo). Só no máximo com a barra cheia.
local function rebirth(player: Player): boolean
	local entry = PlayerData.get(player)
	if entry == nil or os.clock() < (evolvingUntil[player] or 0) then
		return false
	end
	if not Tornado.canRebirth(cfg, entry.Level, entry.Xp, entry.Rebirths) then
		return false
	end
	PlayerData.setTornado(player, 1, 0, entry.Rebirths + 1)
	applySpeed(player)
	MatchService.toSpawn(player) -- recomeça do ponto de nascimento
	task.spawn(PlayerData.save, player) -- rebirth é marco importante: salva já
	return true
end

-- Dano na cidade num círculo; construção acima da forma recebe só parte (Logic/Resistance).
-- Paga ao jogador o XP do que cair (também usado pela rajada do PvP).
-- Devolve quantas construções caíram (as skills usam para a explosão final).
function TornadoService.hitCity(player: Player, x: number, z: number, radius: number, damage: number): number
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local form = Tornado.form(cfg, levelOf(player))
	local gain, count = 0, 0
	for _, id in CityService.query(x, z, radius, cfg.MaxTargets) do
		local info = CityService.info(id) :: MatchCity.Info
		local _, killed = CityService.hit(id, damage * Resistance.factor(rcfg, info.Class, form))
		if killed then
			gain += Tornado.xpFor(cfg, info.Xp, rebirths)
			count += 1
		end
	end
	if gain > 0 then
		TornadoService.give(player, gain)
	end
	return count
end

local function step()
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("InMatch") or player:GetAttribute("Hp") == 0 then
			continue -- morto (PvP) não destrói nada até renascer
		end
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil then
			continue
		end
		local level = levelOf(player)
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		local pos = root.Position
		TornadoService.hitCity(
			player,
			pos.X,
			pos.Z,
			Tornado.radius(cfg, level),
			Tornado.dps(cfg, level, rebirths) * cfg.Tick
		)
	end
end

-- Corpo invisível para todos (no servidor replica; no cliente o Roblox reseta a transparência local).
local function hide(d: Instance)
	if d:IsA("BasePart") or d:IsA("Decal") then
		(d :: any).Transparency = 1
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
end

function TornadoService.start()
	registerCollisionGroups()
	Remotes.func(Remotes.Names.Functions.Rebirth).OnServerInvoke = rebirth
	Remotes.func(Remotes.Names.Functions.Evolve).OnServerInvoke = evolve
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		evolvingUntil[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(cfg.Tick)
			step()
		end
	end)
end

return TornadoService
