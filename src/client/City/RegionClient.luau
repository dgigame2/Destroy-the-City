--!strict
-- Regiões do mapa no cliente: detecta quando o jogador cruza o limite invisível de uma região (Logic/Regions,
-- Config/RegionConfig) e avisa quem quiser ouvir. NÃO trava nada: só informa.
-- GANCHO PARA A UI (banner "AIRPORT", nível, info): RegionClient.onRegionChanged(function(region) ... end);
-- `region` = { Id, Name, Info, Recommended } (RegionConfig.Region). Também vale o atributo "Region" (id) do Player.
-- Dispara na 1ª região depois que o personagem existe (banner de quem acabou de entrar) e a cada troca.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityPlans = require(Shared.Config.CityPlans)
local RegionConfig = require(Shared.Config.RegionConfig)
local Regions = require(Shared.Logic.Regions)

local CityClient = require(script.Parent.CityClient)

local RegionClient = {}

local localPlayer = Players.LocalPlayer
local listeners: { (RegionConfig.Region) -> () } = {}
local byId: { [string]: RegionConfig.Region } = {}
local currentId: string? = nil
local regionSet: Regions.Set? = nil

function RegionClient.onRegionChanged(callback: (RegionConfig.Region) -> ())
	table.insert(listeners, callback)
end

function RegionClient.current(): RegionConfig.Region?
	return if currentId then byId[currentId] else nil
end

-- Id da região de um ponto; nil até o mapa montar (ou mapa sem regiões).
function RegionClient.at(x: number, z: number): string?
	local set = regionSet
	return if set then Regions.find(set, x, z) else nil
end

-- Retângulo (studs) da região do mapa em volta do ponto; nil no Default (é o resto da cidade, sem borda própria).
function RegionClient.rect(x: number, z: number): { number }?
	local set = regionSet
	return if set then Regions.rect(set, x, z) else nil
end

local function setup(): (Regions.Set?, number?)
	local mapId = ReplicatedStorage:GetAttribute("MatchMap")
	local def = if type(mapId) == "string" then RegionConfig.Maps[mapId] else nil
	local plan = if type(mapId) == "string" then (CityPlans :: any)[mapId] else nil
	local layout = CityClient.layout()
	if def == nil or plan == nil or layout == nil then
		return nil
	end
	byId = { [def.Default.Id] = def.Default }
	local defs = {}
	for _, region in def.Regions do
		byId[region.Id] = region
		table.insert(defs, region)
	end
	return Regions.compile(def.Default.Id, defs, plan.Width, plan.Depth, layout.Size[1], layout.Size[2]),
		RegionConfig.Hysteresis
end

function RegionClient.init()
	task.spawn(function()
		local set, margin
		while set == nil do
			task.wait(0.5)
			if CityClient.hasEntered() then
				set, margin = setup()
			end
		end
		regionSet = set
		while true do
			task.wait(RegionConfig.Check)
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local id = Regions.step(set, currentId, root.Position.X, root.Position.Z, margin)
				if id ~= currentId then
					currentId = id
					localPlayer:SetAttribute("Region", id)
					for _, callback in listeners do
						task.spawn(callback, byId[id])
					end
				end
			end
		end
	end)
end

return RegionClient
