--!strict
-- Mapa "vasto": névoa do tier (Atmosphere) + horizonte falso (silhuetas de prédios e morros num anel em volta,
-- Logic/Horizon). Só no cliente, só visual (sem colisão nem consulta). Números em Config/AtmosphereConfig.
-- Refaz quando o tier de qualidade muda (menos peças e mais névoa no Low).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AtmosphereConfig = require(Shared.Config.AtmosphereConfig)
local MapConfig = require(Shared.Config.MapConfig)
local Horizon = require(Shared.Logic.Horizon)

local CityClient = require(script.Parent.CityClient)
local QualityTier = require(script.Parent.QualityTier)

local HorizonClient = {}

local folder: Folder? = nil
local pending = 0

local function color(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function currentMap(): MapConfig.MapInfo?
	local id = ReplicatedStorage:GetAttribute("MatchMap")
	for _, map in MapConfig do
		if map.Id == id then
			return map
		end
	end
	return nil
end

local function apply()
	local map = currentMap()
	local layout = CityClient.layout()
	if map == nil or layout == nil then
		return
	end
	local tier = QualityTier.current()
	local light = map.Biome.Lighting

	-- névoa: sobre o Atmosphere que o servidor pôs (só no cliente; cada tier tem a sua)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		local density, haze = Horizon.fog(light.AtmosphereDensity, light.Haze, AtmosphereConfig.Fog[tier.Name])
		atmosphere.Density = density
		atmosphere.Haze = haze
	end

	-- pós-processamento por tier (Low = sem Bloom nem SunRays)
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Enabled = tier.Bloom
	end
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if rays then
		rays.Enabled = tier.SunRays
	end

	-- horizonte falso
	if folder then
		folder:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Horizon"
	root.Parent = Workspace
	folder = root
	local near, far = color(light.AtmosphereColor), color(light.AtmosphereDecay)
	local pieces = Horizon.generate(
		map.Seed,
		layout.Size[1],
		layout.Size[2],
		map.Biome.Border,
		AtmosphereConfig,
		AtmosphereConfig.Counts[tier.Name]
	)
	for _, piece in pieces do
		local part = Instance.new("Part")
		part.Name = piece.Kind
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = near:Lerp(far, piece.Tone)
		part.Size = Vector3.new(piece.SX, piece.SY, piece.SZ)
		part.CFrame = CFrame.new(piece.X, piece.Y, piece.Z) * CFrame.Angles(0, math.rad(piece.Rotation), 0)
		part.Parent = root
	end
end

function HorizonClient.init()
	QualityTier.onChanged(function()
		pending += 1
		local mine = pending
		task.wait(AtmosphereConfig.Rebuild)
		if mine == pending and CityClient.isReady() then
			apply()
		end
	end)
	task.spawn(function()
		while not CityClient.isReady() or CityClient.layout() == nil do
			task.wait(0.5)
		end
		task.wait(1) -- o servidor aplica o clima do mapa (Atmosphere) antes; a névoa do tier vem por cima
		apply()
	end)
end

return HorizonClient
