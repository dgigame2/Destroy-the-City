--!strict
-- Partida: monta a cidade em DADOS (CityService) e põe cada jogador nela (nascimento na praça).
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
local StarterCluster = require(Shared.Logic.StarterCluster)
local Tutorial = require(Shared.Logic.Tutorial)
local Resistance = require(Shared.Logic.Resistance)
local Tornado = require(Shared.Logic.Tornado)
local MatchConfig = require(Shared.Config.MatchConfig)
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

local function spawnPoint(): Vector3
	local layout = CityService.layout()
	local spawns = layout and layout.Spawns[1]
	if spawns and #spawns > 0 then
		local s = spawns[math.random(1, #spawns)]
		return Vector3.new(s[1], s[2] + 4, s[3])
	end
	return Vector3.new(0, 20, 0)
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
-- Preserve the previous tutorial landing for returning players outside the first Breeze.
local function previousTutorialSpawn(): CFrame?
	local layout, state = CityService.layout(), CityService.state()
	if not layout or not state then
		return nil
	end
	local base = spawnPoint()
	local found: { { number } } = {}
	for id, p in layout.Placements do
		local info = CityService.info(id)
		if
			info
			and not p.Removed
			and info.Xp > 0
			and info.MinLevel <= 1
			and not state.Dead[id]
			and not CityService.inSafeZone(p.X, p.Z)
		then
			table.insert(found, { id, (p.X - base.X) ^ 2 + (p.Z - base.Z) ^ 2, if info.Class > 0 then 1 else 0 })
		end
	end
	table.sort(found, function(a, b)
		return if a[3] ~= b[3] then a[3] > b[3] else a[2] < b[2]
	end)
	local sp = TutorialConfig.Spawn
	for i = 1, math.min(#found, sp.Tries) do
		local box = (CityService.info(found[i][1]) :: any).Box
		for _, spot in Tutorial.spawnSpots(box, sp.Clear + sp.Gap, base.X, base.Z) do
			local x, z = spot[1], spot[2]
			local y = CityService.groundAt(x, z)
			if y and not CityService.inSafeZone(x, z) and #CityService.query(x, z, sp.Clear, 1) == 0 then
				local at = Vector3.new(x, y + 4, z)
				return CFrame.lookAt(at, Vector3.new((box[1] + box[3]) / 2, at.Y, (box[2] + box[4]) / 2))
			end
		end
	end
	return nil
end
-- Somente o Breeze da primeira vida recebe a regra nova. Quem já fez o tutorial nasce sempre na praça (safe zone).
-- TutorialDone já está publicado aqui: PlayerData.publish roda antes do onReady que faz o primeiro LoadCharacter.
local function birthPlace(player: Player): CFrame
	player:SetAttribute("StarterTargetId", nil)
	if player:GetAttribute("TutorialDone") == true then
		return CFrame.new(spawnPoint())
	end
	if player:GetAttribute("TornadoLevel") == 1 and (player:GetAttribute("Rebirths") or 0) == 0 then
		local ok, cf = pcall(tutorialSpawn, player)
		if ok and cf then
			return cf
		end
	elseif player:GetAttribute("TutorialDone") == false then
		local ok, cf = pcall(previousTutorialSpawn)
		if ok and cf then
			return cf
		end
	end
	return CFrame.new(spawnPoint())
end

local reviveAt: { [Player]: CFrame } = {} -- reviver por Robux: nasce onde morreu, uma vez

-- Leva o personagem ao ponto de nascimento (usado no rebirth).
function MatchService.toSpawn(player: Player)
	local character = player.Character
	if character then
		player:SetAttribute("StarterTargetId", nil)
		character:PivotTo(CFrame.new(spawnPoint()))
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
	player:LoadCharacter()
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
		player:LoadCharacter()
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
