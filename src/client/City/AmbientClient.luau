--!strict
-- Ambientação sonora: vento do seu tornado (+ rugido nos grandes), fundo da cidade, vento 3D dos tornados
-- dos outros e tom por região. Números em Config/AmbientConfig; camadas e vozes limitadas por QualityTier.
-- Camadas 2D por prioridade: Wind, Roar, Region, Bed (no Low a última cai).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AmbientConfig = require(Shared.Config.AmbientConfig)

local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local AmbientClient = {}

local localPlayer = Players.LocalPlayer
local cfg = AmbientConfig

type Layer = { Sound: Sound, Target: number, Current: number, Enabled: boolean }

local layers: { [string]: Layer } = {}
local order = { "Wind", "Roar", "Region", "Bed" }
local regionName = ""

local function level(): number
	return (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
end

local function makeLayer(name: string, asset: string): Layer
	local sound = Instance.new("Sound")
	sound.Name = "Ambient" .. name
	sound.SoundId = asset
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	local layer: Layer = { Sound = sound, Target = 0, Current = 0, Enabled = true }
	layers[name] = layer
	return layer
end

-- volume alvo de cada camada (antes do fade)
local function updateTargets()
	local l = level()
	local w = cfg.Wind
	local wind = layers.Wind
	wind.Target = math.min(w.Volume.Base + w.Volume.Step * (l - 1), w.Volume.Max)
	wind.Sound.PlaybackSpeed = math.max(w.Pitch.Base + w.Pitch.Step * (l - 1), w.Pitch.Min)

	local r = cfg.Roar
	layers.Roar.Target = r.Max * math.clamp((l - r.RoarFromLevel) / (r.RoarFullLevel - r.RoarFromLevel), 0, 1)

	layers.Bed.Target = cfg.CityBed.Volume * (1 - 0.5 * math.clamp((l - 1) / (cfg.CityBed.BedFadeLevel - 1), 0, 1))

	local loopName = (cfg.Regions :: any)[regionName]
	local region = if loopName then (cfg.RegionLoops :: any)[loopName] else nil
	local regionLayer = layers.Region
	-- sem região, ou outro loop ainda tocando: abaixa primeiro, troca quando chegar a zero (Heartbeat)
	local switching = region and regionLayer.Sound.SoundId ~= region.Asset and regionLayer.Current > 0.001
	if region and not switching then
		if regionLayer.Sound.SoundId ~= region.Asset then
			regionLayer.Sound.SoundId = region.Asset
		end
		regionLayer.Target = region.Volume
	else
		regionLayer.Target = 0
	end
end

-- liga só as primeiras N camadas do tier (o resto fica mudo e parado)
local function applyTier()
	local max = (cfg.MaxLayers :: any)[QualityTier.current().Name] or cfg.MaxLayers.Low
	for i, name in order do
		local layer = layers[name]
		layer.Enabled = i <= max
		if not layer.Enabled then
			layer.Sound.Volume = 0
			layer.Current = 0
			layer.Sound:Stop()
		end
	end
end

local function othersPool()
	local pool: { [Player]: Sound } = {}
	local acc = 0
	local o = cfg.Others
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < o.Interval then
			return
		end
		acc = 0
		local camera = workspace.CurrentCamera
		if camera == nil then
			return
		end
		local max = (o.MaxPlaying :: any)[QualityTier.current().Name] or o.MaxPlaying.Low
		local near = {}
		for _, p in Players:GetPlayers() do
			local root = if p ~= localPlayer and p.Character
				then p.Character:FindFirstChild("HumanoidRootPart")
				else nil
			if root and root:IsA("BasePart") then
				table.insert(
					near,
					{ Player = p, Root = root, Dist = (root.Position - camera.CFrame.Position).Magnitude }
				)
			end
		end
		table.sort(near, function(a, b)
			return a.Dist < b.Dist
		end)
		local keep: { [Player]: boolean } = {}
		for i = 1, math.min(max, #near) do
			local n = near[i]
			keep[n.Player] = true
			local lv = (n.Player:GetAttribute("TornadoLevel") :: number?) or 1
			local s = pool[n.Player]
			if s == nil or s.Parent ~= n.Root then
				if s then
					s:Destroy()
				end
				s = Instance.new("Sound")
				s.Name = "OtherWind"
				s.SoundId = cfg.Wind.Asset
				s.Looped = true
				s.RollOffMode = Enum.RollOffMode.LinearSquare
				s.Parent = n.Root
				s.TimePosition = math.random() * 4 -- não começam todos no mesmo ponto
				s:Play()
				pool[n.Player] = s
			end
			local reach = lv -- nível alto = ouve de mais longe
			s.RollOffMinDistance = o.MinDistance + reach
			s.RollOffMaxDistance = o.MaxDistance + reach * 6
			s.PlaybackSpeed = math.max(cfg.Wind.Pitch.Base + cfg.Wind.Pitch.Step * (lv - 1), cfg.Wind.Pitch.Min)
			s.Volume = math.min(o.Volume + o.VolumeStep * (lv - 1), o.VolumeMax) * Options.volume("Wind")
		end
		for p, s in pool do
			if not keep[p] then
				s:Destroy()
				pool[p] = nil
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		local s = pool[p]
		if s then
			s:Destroy()
			pool[p] = nil
		end
	end)
end

local function startMusic()
	local music = Instance.new("Sound")
	music.Name = "Music"
	music.SoundId = cfg.Music.Asset
	music.Looped = true
	local function refresh()
		music.Volume = cfg.Music.Volume * Options.volume("Music")
	end
	Options.onChanged(refresh)
	refresh()
	music.Parent = SoundService
	music:Play()
end

function AmbientClient.init()
	startMusic()
	makeLayer("Wind", cfg.Wind.Asset)
	makeLayer("Roar", cfg.Roar.Asset)
	makeLayer("Region", "")
	makeLayer("Bed", cfg.CityBed.Asset)

	local function onRegion()
		regionName = (localPlayer:GetAttribute("Region") :: string?) or ""
		updateTargets()
	end
	localPlayer:GetAttributeChangedSignal("Region"):Connect(onRegion)
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(updateTargets)
	Options.onChanged(updateTargets)
	QualityTier.onChanged(applyTier)
	applyTier()
	onRegion()

	RunService.Heartbeat:Connect(function(dt)
		local scale = Options.volume("Wind")
		local step = dt / cfg.RegionFade
		for _, layer in layers do
			local sound = layer.Sound
			if layer.Enabled then
				layer.Current += math.clamp(layer.Target - layer.Current, -step * 0.5, step * 0.5)
				sound.Volume = layer.Current * scale
				if layer.Current > 0.001 and not sound.IsPlaying and sound.SoundId ~= "" then
					sound:Play()
				elseif layer.Current <= 0.001 and layer.Target <= 0.001 and sound.IsPlaying then
					sound:Pause()
					if layer == layers.Region then
						updateTargets() -- loop antigo da região já calou: agora troca para o novo
					end
				end
			end
		end
	end)
	othersPool()
end

return AmbientClient
