--!strict
-- Partida: monta a cidade em DADOS (CityService) e põe cada jogador nela (nascimento na região do nível, nunca na SAFE ZONE).
-- Um place só, sem lobby: qualquer jogador que entra joga na cidade de RunConfig.City. A cidade se regenera
-- (CityService); XP e progresso são do TornadoService.
-- Estado para o cliente (atributos do ReplicatedStorage): MatchState ("Loading" | "Playing" | "Victory"),
-- MatchMap (id), MatchMapName, MatchScale (tamanho da cidade da dificuldade), MatchDifficulty, MatchProgress
-- (0..1). O cliente monta a cidade com MatchMap + MatchScale (mesmo layout do servidor).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared.Config.RunConfig)
local DifficultyConfig = require(Shared.Config.DifficultyConfig)
local MapConfig = require(Shared.Config.MapConfig)
local CityWorld = require(Shared.City.CityWorld)
local Revive = require(Shared.Logic.Revive)
local FarmSpot = require(Shared.Logic.FarmSpot)
local Regions = require(Shared.Logic.Regions)
local StarterCluster = require(Shared.Logic.StarterCluster)
local Resistance = require(Shared.Logic.Resistance)
local Tornado = require(Shared.Logic.Tornado)
local CityPlans = require(Shared.Config.CityPlans)
local MatchConfig = require(Shared.Config.MatchConfig)
local RegionConfig = require(Shared.Config.RegionConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)

local PlayerData = require(script.Parent.Parent.PlayerData)
local LightingService = require(script.Parent.Parent.LightingService)
local CityService = require(script.Parent.CityService)
local ReviveState = require(script.Parent.Parent.ReviveState)

local MatchService = {}

local ready = false

local function setState(state: string)
	ReplicatedStorage:SetAttribute("MatchState", state)
end

local function findDifficulty(id: string)
	for _, d in DifficultyConfig do
		if d.Id == id then
			return d
		end
	end
	return DifficultyConfig[1]
end

-- Reserva: praça. Só se o mapa não tiver regiões ou os pontos delas falharem.
local function spawnPoint(): Vector3
	local layout = CityService.layout()
	local spawns = layout and layout.Spawns[1]
	if spawns and #spawns > 0 then
		local s = spawns[math.random(1, #spawns)]
		return Vector3.new(s[1], s[2] + 4, s[3])
	end
	return Vector3.new(0, 20, 0)
end

local regionSet: Regions.Set? = nil
local farmRegions: { [number]: string | false } = {} -- nível -> região recomendada (o mapa não muda na partida)

local function regionAt(x: number, z: number): string?
	return if regionSet then Regions.find(regionSet, x, z) else nil
end

-- Região recomendada do nível: a mesma conta da seta/brilho do cliente (Logic/FarmSpot).
local function farmRegion(level: number): string?
	local known = farmRegions[level]
	if known == nil then
		local layout = CityService.layout()
		local infos = {}
		for id in layout.Placements do
			infos[id] = CityService.info(id)
		end
		local found = FarmSpot.recommend(
			MatchConfig.Resistance,
			TutorialConfig.Spawn,
			TutorialConfig.Farm,
			infos,
			layout.Placements,
			regionAt,
			level,
			Tornado.form(TornadoConfig, level)
		)
		known = found or false
		farmRegions[level] = known
	end
	return known or nil
end

-- Um dos pontos da região do nível, ao acaso (o próximo se estiver tapado), virado para a construção mais perto.
local function regionSpawn(level: number): CFrame?
	local layout, maps = CityService.layout(), RegionConfig.Maps[RunConfig.City.Map]
	local id = if layout and maps then farmRegion(level) else nil
	if id == nil then
		return nil
	end
	local spots = if maps.Default.Id == id then maps.Default.Spawns else nil
	for _, region in maps.Regions do
		if region.Id == id then
			spots = region.Spawns
		end
	end
	if spots == nil then
		return nil
	end
	local plan = (CityPlans :: any)[RunConfig.City.Map]
	local first = math.random(#spots)
	for i = 0, #spots - 1 do
		local spot = spots[(first + i - 1) % #spots + 1]
		local x, z = Regions.toStuds(spot, plan.Width, plan.Depth, layout.Size[1], layout.Size[2])
		local y = CityService.groundAt(x, z)
		if y and not CityService.inSafeZone(x, z) and #CityService.query(x, z, TutorialConfig.Spawn.Clear, 1) == 0 then
			local at = Vector3.new(x, y + 4, z)
			local near = CityService.query(x, z, TutorialConfig.TargetCue.GuideRadius, 1)[1]
			if near == nil then
				return CFrame.new(at)
			end
			local box = (CityService.info(near) :: any).Box
			return CFrame.lookAt(at, Vector3.new((box[1] + box[3]) / 2, at.Y, (box[2] + box[4]) / 2))
		end
	end
	return nil
end

-- Primeiro Breeze: fora da zona segura, de frente para uma estrutura acessivel.
local cachedVersion = -1
local cachedSpot: any = nil

local function pickStarterSpot(): any
	local layout, state = CityService.layout(), CityService.state()
	if not layout or not state then
		return nil
	end
	local base = layout.Spawns[1] and layout.Spawns[1][1]
	if not base then
		return nil
	end
	local form = Tornado.form(TornadoConfig, 1)
	local eligible = {}
	for id, p in layout.Placements do
		local info = CityService.info(id)
		if
			info
			and not p.Removed
			and not state.Dead[id]
			and info.Xp > 0
			and info.MinLevel <= 1
			and Resistance.factor(MatchConfig.Resistance, info.Class, form, 1, info.MinLevel) == 1
			and not CityService.inSafeZone(p.X, p.Z)
			and regionAt(p.X, p.Z) == farmRegion(1)
		then
			eligible[id] = true
		end
	end
	return StarterCluster.pick({
		placements = layout.Placements,
		eligible = function(id: number)
			return eligible[id]
		end,
		info = CityService.info,
		query = CityService.query,
		ground = CityService.groundAt,
		safe = CityService.inSafeZone,
	}, TutorialConfig.Spawn, base[1], base[3])
end

local function tutorialSpawn(player: Player): CFrame?
	local version = CityService.occupancyVersion()
	if cachedVersion ~= version then
		cachedSpot = pickStarterSpot()
		cachedVersion = version
	end
	local spot = cachedSpot
	if not spot then
		return nil
	end
	player:SetAttribute("StarterTargetId", spot.target)
	local box = (CityService.info(spot.target) :: any).Box
	local at = Vector3.new(spot.x, spot.y + 4, spot.z)
	return CFrame.lookAt(at, Vector3.new((box[1] + box[3]) / 2, at.Y, (box[2] + box[4]) / 2))
end
-- Todo nascimento (entrada, derrota, rebirth): região do nível. Só a 1ª vida do Breeze, antes da 1ª destruição, usa o
-- ponto ensinado pelo tutorial (com alvo fixo), que fica na mesma região.
local function birthPlace(player: Player): CFrame
	player:SetAttribute("StarterTargetId", nil)
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	if
		level == 1
		and (player:GetAttribute("Rebirths") or 0) == 0
		and player:GetAttribute("TutorialFirstDestroy") ~= true
	then
		local ok, cf = pcall(tutorialSpawn, player)
		if ok and cf then
			return cf
		end
	end
	return regionSpawn(level) or CFrame.new(spawnPoint())
end

local reviveAt: { [Player]: CFrame } = {} -- reviver por Robux: nasce onde morreu, uma vez

-- Leva o personagem ao ponto de nascimento (usado no rebirth).
function MatchService.toSpawn(player: Player)
	local character = player.Character
	if character then
		character:PivotTo(birthPlace(player))
	end
end

local function onCharacter(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if root == nil then
		return
	end
	task.wait(0.15) -- o Roblox reposiciona logo depois do CharacterAdded
	if character.Parent == nil or not player:GetAttribute("InMatch") then
		return
	end
	local back = reviveAt[player]
	reviveAt[player] = nil
	if back then
		player:SetAttribute("StarterTargetId", nil)
	end
	character:PivotTo(if back then back + Vector3.new(0, 3, 0) else birthPlace(player))
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(function()
			task.wait(Players.RespawnTime)
			-- se ele reviveu (comprou), o personagem já é outro: não carrega de novo
			if player.Parent and player:GetAttribute("InMatch") and player.Character == character then
				player:LoadCharacter()
			end
		end)
	end
end

local STUCK_SECONDS = 10 -- além do RespawnTime

local function onPlayerReady(player: Player)
	while not ready and player.Parent do
		task.wait(0.2)
	end
	if player.Parent == nil then
		return
	end
	player:SetAttribute("InMatch", true)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	pcall(player.LoadCharacter, player)
	-- vigia: se o corpo não carregou (ou sumiu sem disparar Died), tenta de novo; senão a pessoa ficaria presa até sair
	local aliveAt = os.clock()
	while player.Parent do
		task.wait(2)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local alive = humanoid and humanoid.Health > 0 and humanoid.RootPart ~= nil
		if alive or not player:GetAttribute("InMatch") then
			aliveAt = os.clock()
		elseif os.clock() - aliveAt > Players.RespawnTime + STUCK_SECONDS then
			aliveAt = os.clock()
			warn("[MatchService] sem personagem, carregando de novo:", player.UserId)
			pcall(player.LoadCharacter, player)
		end
	end
end

function MatchService.init()
	setState("Loading")
	Players.CharacterAutoLoads = false
	ReviveState.setHandler(function(player, death)
		local entry = PlayerData.get(player)
		if entry == nil then
			return ""
		end
		-- o XP perdido volta, mas nunca tira rebirth/nível/XP de quem já seguiu em frente (compra atrasada)
		local back = Revive.restore({ Level = entry.Level, Xp = entry.Xp, Rebirths = entry.Rebirths }, death)
		PlayerData.setTornado(player, back.Level, back.Xp, back.Rebirths)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			return "XP restored" -- já renasceu antes de a compra chegar: só devolve o XP
		end
		reviveAt[player] = death.CFrame
		task.spawn(function() -- à parte: a entrega da compra não pode esperar (o recibo é marcado logo depois)
			player:LoadCharacter()
		end)
		return "Revived"
	end)
	Players.PlayerRemoving:Connect(function(player)
		reviveAt[player] = nil
		ReviveState.forget(player)
	end)
	CityService.start()
	PlayerData.init(onPlayerReady)
end

function MatchService.run()
	local map = CityWorld.map(RunConfig.City.Map) or MapConfig[1]
	local difficulty = findDifficulty(RunConfig.City.Difficulty)
	LightingService.applyBiome(map.Biome.Lighting)
	CityService.load(map, difficulty.MapScale)
	local regions, plan = RegionConfig.Maps[map.Id], (CityPlans :: any)[map.Id]
	local layout = CityService.layout()
	if regions and plan and layout then
		regionSet =
			Regions.compile(regions.Default.Id, regions.Regions, plan.Width, plan.Depth, layout.Size[1], layout.Size[2])
	end
	table.clear(farmRegions)
	cachedSpot = pickStarterSpot()
	cachedVersion = CityService.occupancyVersion()
	ReplicatedStorage:SetAttribute("RunStyle", map.Style) -- clima do cliente (AmbienceController)
	-- escala ANTES do mapa: o cliente monta a cidade quando o MatchMap chega e lê a escala na hora
	ReplicatedStorage:SetAttribute("MatchScale", difficulty.MapScale)
	ReplicatedStorage:SetAttribute("MatchMap", map.Id)
	ReplicatedStorage:SetAttribute("MatchMapName", map.DisplayName)
	ReplicatedStorage:SetAttribute("MatchDifficulty", difficulty.Name)
	ReplicatedStorage:SetAttribute("MatchProgress", 0)
	ready = true
	setState("Playing")
end

return MatchService
