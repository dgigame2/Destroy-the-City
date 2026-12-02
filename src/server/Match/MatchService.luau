--!strict
-- Partida: monta a cidade em DADOS (CityService) e põe cada jogador nela (nascimento na praça).
-- Um place só, sem lobby: qualquer jogador que entra joga na cidade de RunConfig.City. A cidade se regenera
-- (CityService); XP e progresso são do TornadoService. Marcos/vitória/dinheiro do Cast antigo saíram (27/11).
-- Estado para o cliente (atributos do ReplicatedStorage): MatchState ("Loading" | "Playing" | "Victory"),
-- MatchMap (id), MatchMapName, MatchScale (tamanho da cidade da dificuldade), MatchDifficulty, MatchProgress
-- (0..1), MatchWinGems. O cliente monta a cidade com MatchMap + MatchScale (mesmo layout do servidor).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Runs = require(Shared.Logic.Runs)
local RunConfig = require(Shared.Config.RunConfig)
local DifficultyConfig = require(Shared.Config.DifficultyConfig)
local MapConfig = require(Shared.Config.MapConfig)
local CityWorld = require(Shared.City.CityWorld)

local PlayerData = require(script.Parent.Parent.PlayerData)
local LightingService = require(script.Parent.Parent.LightingService)
local CosmeticService = require(script.Parent.Parent.CosmeticService)
local CityService = require(script.Parent.CityService)
local ReviveState = require(script.Parent.Parent.ReviveState)

local MatchService = {}

local ready = false
local winGems = 0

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

local reviveAt: { [Player]: CFrame } = {} -- reviver por Robux: nasce onde morreu, uma vez

-- Leva o personagem ao ponto de nascimento (usado no rebirth).
function MatchService.toSpawn(player: Player)
	local character = player.Character
	if character then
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
	CosmeticService.refresh(player)
	local back = reviveAt[player]
	reviveAt[player] = nil
	character:PivotTo(if back then back + Vector3.new(0, 3, 0) else CFrame.new(spawnPoint()))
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
	PlayerData.setRunState(player, 0) -- dinheiro da partida começa do zero em toda partida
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
		PlayerData.setTornado(player, death.Level, death.Xp, death.Rebirths) -- o XP perdido volta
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
	winGems = Runs.winGems(RunConfig.WinGems, difficulty.Reward)
	LightingService.applyBiome(map.Biome.Lighting)
	CityService.load(map, difficulty.MapScale)
	ReplicatedStorage:SetAttribute("RunStyle", map.Style) -- clima do cliente (AmbienceController)
	-- escala ANTES do mapa: o cliente monta a cidade quando o MatchMap chega e lê a escala na hora
	ReplicatedStorage:SetAttribute("MatchScale", difficulty.MapScale)
	ReplicatedStorage:SetAttribute("MatchMap", map.Id)
	ReplicatedStorage:SetAttribute("MatchMapName", map.DisplayName)
	ReplicatedStorage:SetAttribute("MatchDifficulty", difficulty.Name)
	ReplicatedStorage:SetAttribute("MatchWinGems", winGems)
	ReplicatedStorage:SetAttribute("MatchProgress", 0)
	ready = true
	setState("Playing")
end

return MatchService
