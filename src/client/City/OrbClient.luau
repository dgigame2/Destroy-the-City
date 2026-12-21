--!strict
-- Orbs de vento no CLIENTE: só desenha e toca o som (quem decide a coleta e o XP é o Match/OrbService).
-- Cada orb = núcleo neon + casca ForceField (o padrão gira e parece vento) + aura que pulsa + anel girando
-- (+ fiapos orbitando no High). Sem feixe vertical. Só as mais perto ganham contorno (Highlight, visível através
-- dos prédios) e partículas de vento (pool de emissores trocado de orb junto com o contorno).
-- Cor, tamanho e força do efeito pelo tipo (OrbConfig.Tiers: Comum, Rara, Épica). Um loop só anima todas.
-- Custo pelo gráfico (QualityConfig, OrbConfig.Visual.Fx): Low = núcleo+casca+aura, sem anel nem partículas.
-- Coletada: voa até o tornado encolhendo, com sopro + estalo cujo tom sobe em sequência (Logic/Orbs.streak);
-- várias pegas juntas (fileira) tocam uma depois da outra, rapidinho (Sound.Stagger).
-- Som pela API nova de áudio: AudioPlayer -> Wire -> AudioDeviceOutput (2D).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Orbs = require(Shared.Logic.Orbs)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local Remotes = require(Shared.Remotes)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local OrbClient = {}

local vis = OrbConfig.Visual
local snd = OrbConfig.Sound
local localPlayer = Players.LocalPlayer

type Orb = {
	Core: BasePart,
	Shell: BasePart,
	Aura: BasePart,
	Ring: BasePart?,
	Wisps: { BasePart },
	Base: Vector3,
	Phase: number,
	Tier: number,
}
local orbs: { [number]: Orb } = {}
local folder: Folder

local POOL = 3
local pops: { AudioPlayer } = {}
local whooshes: { AudioPlayer } = {}
local nextVoice = 1
local streak, lastAt = 0, -math.huge
local highlights: { Highlight } = {}
local emitters: { ParticleEmitter } = {}
local MAX_SOUNDS = 6 -- por lote do servidor: mais que isso vira barulho

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function voice(asset: string, output: AudioDeviceOutput): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	return player
end

local function makeSounds()
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "OrbSounds"
	output.Parent = SoundService
	for _ = 1, POOL do
		table.insert(pops, voice(snd.Pop, output))
		table.insert(whooshes, voice(snd.Whoosh, output))
	end
end

local function playOne(player: AudioPlayer, volume: number, pitch: number)
	player.Volume = volume * Options.volume("Sfx")
	player.PlaybackSpeed = pitch + (math.random() * 2 - 1) * snd.Jitter
	player.TimePosition = 0
	player:Play()
end

local function playCollect(tierPitch: number)
	local now = os.clock()
	if now - lastAt < snd.MinGap then
		return -- dois sons quase juntos viram um só
	end
	streak = Orbs.streak(streak, lastAt, now, snd.StreakWindow, snd.StreakCap)
	lastAt = now
	local rise = (1 + (streak - 1) * snd.StreakStep) * tierPitch
	playOne(pops[nextVoice], snd.PopVolume, snd.PopPitch * rise)
	playOne(whooshes[nextVoice], snd.WhooshVolume, snd.WhooshPitch * rise)
	nextVoice = nextVoice % POOL + 1
end

local function part(name: string, size: number, material: Enum.Material, color: { number }, alpha: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * size
	p.Material = material
	p.Color = rgb(color)
	p.Transparency = alpha
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function fxTier(): any
	return (vis.Fx :: any)[QualityTier.current().Name] or vis.Fx.Low
end

local function add(id: number, x: number, y: number, z: number, t: number)
	local tier = OrbConfig.Tiers[t] or OrbConfig.Tiers[1]
	if orbs[id] then
		return
	end
	local fx = fxTier()
	local base = Vector3.new(x, y + vis.Float, z)
	local core = part("Orb", tier.Size, Enum.Material.Neon, tier.Color, 0)
	local shell = part("OrbWind", tier.Size * vis.ShellScale, Enum.Material.ForceField, tier.Color, 0)
	local aura = part("OrbAura", tier.Size * tier.Aura, Enum.Material.Neon, tier.Color, tier.AuraAlpha)
	local ring: BasePart? = nil
	local wisps: { BasePart } = {}
	core.Position, shell.Position, aura.Position = base, base, base
	core.Parent, shell.Parent, aura.Parent = folder, folder, folder
	if fx.Ring then
		local d = tier.Size * tier.Ring
		local r = part("OrbRing", 1, Enum.Material.Neon, tier.Color, vis.RingAlpha)
		r.Shape = Enum.PartType.Cylinder
		r.Size = Vector3.new(vis.RingThickness, d, d)
		r.Position = base
		r.Parent = folder
		ring = r
	end
	if fx.Wisps then
		for _ = 1, tier.Wisps do
			local w = part("OrbWisp", tier.Size * vis.WispSize, Enum.Material.Neon, tier.Color, 0.2)
			w.Position = base
			w.Parent = folder
			table.insert(wisps, w)
		end
	end
	orbs[id] = {
		Core = core,
		Shell = shell,
		Aura = aura,
		Ring = ring,
		Wisps = wisps,
		Base = base,
		Phase = math.random() * math.pi * 2,
		Tier = t,
	}
end

-- Estouro na coleta: anel que cresce e some + partículas (quantidade pelo gráfico; Low = só o anel).
local function burst(pos: Vector3, tier: OrbConfig.Tier, withParticles: boolean)
	local fx = fxTier()
	local ring = part("OrbBurst", 1, Enum.Material.Neon, tier.Color, 0.2)
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(vis.RingThickness, tier.Size, tier.Size)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = folder
	local d = tier.Size * vis.BurstRing * tier.Ring / 2
	TweenService:Create(
		ring,
		TweenInfo.new(vis.BurstSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(vis.RingThickness, d, d), Transparency = 1 }
	):Play()
	local count = math.floor(tier.Burst * fx.Burst * (Options.get().Effects / 100) + 0.5)
	if withParticles and count > 0 then
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(rgb(tier.Color), Color3.new(1, 1, 1))
		e.LightEmission = 1
		e.Lifetime = NumberRange.new(0.4, 0.8)
		e.Speed = NumberRange.new(10, 22)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 3
		e.Size =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, tier.Size * 0.18), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		e.Rate = 0
		e.Enabled = false
		e.Parent = ring
		e:Emit(count)
	end
	task.delay(1, function()
		ring:Destroy()
	end)
end

local function remove(id: number, collected: boolean, withParticles: boolean?)
	local orb = orbs[id]
	if orb == nil then
		return
	end
	orbs[id] = nil
	-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tier = OrbConfig.Tiers[orb.Tier]
	local pos = orb.Core.Position
	orb.Aura:Destroy()
	if orb.Ring then
		orb.Ring:Destroy()
	end
	for _, w in orb.Wisps do
		w:Destroy()
	end
	-- o emissor de partículas (do pool) volta para a pasta antes de o núcleo sumir
	for _, e in emitters do
		if e.Parent == orb.Core then
			e.Enabled = false
			e.Parent = folder
		end
	end
	if not collected or root == nil then
		orb.Core:Destroy()
		orb.Shell:Destroy()
		return
	end
	burst(pos, tier, withParticles ~= false)
	local info = TweenInfo.new(vis.PopSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, p in { orb.Core, orb.Shell } do
		TweenService:Create(p, info, { Position = root.Position, Size = Vector3.one * 0.2, Transparency = 1 }):Play()
	end
	task.delay(vis.PopSeconds, function()
		orb.Core:Destroy()
		orb.Shell:Destroy()
	end)
end

local function makeHighlights()
	local h = vis.Highlight
	-- Low (celular): cada Highlight é um passe extra de contorno; só os 2 orbs mais perto.
	for _ = 1, if QualityTier.current().Name == "Low" then math.min(2, h.Count) else h.Count do
		local hl = Instance.new("Highlight")
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = h.Fill
		hl.OutlineTransparency = h.Outline
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.Enabled = false
		hl.Parent = folder
		table.insert(highlights, hl)
	end
end

local function makeEmitters()
	for _ = 1, vis.Fx.High.Emitters do
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.LightEmission = 1
		e.Lifetime = NumberRange.new(0.9, 1.5)
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 2
		e.RotSpeed = NumberRange.new(-180, 180)
		e.Rotation = NumberRange.new(0, 360)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Rate = 0
		e.Enabled = false
		e.Parent = folder
		table.insert(emitters, e)
	end
end

-- Contorno nas N orbs mais perto (até Range da borda do tornado); as outras ficam só com o feixe.
local function refreshHighlights()
	-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local near: { { any } } = {}
	if root then
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local range = Tornado.radius(TornadoConfig :: Tornado.Config, level) + vis.Highlight.Range
		local p = root.Position
		for _, orb in orbs do
			local dx, dz = orb.Base.X - p.X, orb.Base.Z - p.Z
			local d2 = dx * dx + dz * dz
			if d2 <= range * range then
				table.insert(near, { d2, orb })
			end
		end
		table.sort(near, function(a, b)
			return a[1] < b[1]
		end)
	end
	for i, hl in highlights do
		local entry = near[i]
		local orb: Orb? = if entry then entry[2] else nil
		hl.Adornee = if orb then orb.Core else nil
		if orb then
			hl.FillColor = rgb(OrbConfig.Tiers[orb.Tier].Color)
		end
		hl.Enabled = orb ~= nil
	end
	-- partículas de vento só nas mais perto, até o limite do gráfico (Low = 0) e do slider EFFECTS
	local fx = fxTier()
	local scale = Options.get().Effects / 100
	for i, e in emitters do
		local entry = near[i]
		if entry and i <= fx.Emitters and scale > 0 then
			local orb: Orb = entry[2]
			local tier = OrbConfig.Tiers[orb.Tier]
			e.Parent = orb.Core
			e.Color = ColorSequence.new(rgb(tier.Color), Color3.new(1, 1, 1))
			e.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, tier.Size * 0.14),
				NumberSequenceKeypoint.new(1, 0),
			})
			e.Rate = fx.Rate * scale * (1 + (orb.Tier - 1) * 0.5)
			e.Enabled = true
		else
			e.Enabled = false
			if e.Parent ~= folder then
				e.Parent = folder
			end
		end
	end
end

-- Orb mais perto de (x, z) no chão (dicas do TutorialClient): posição, a peça do núcleo e o tipo (OrbConfig.Tiers), ou nil.
function OrbClient.nearest(x: number, z: number): (Vector3?, BasePart?, number?)
	local best: Orb? = nil
	local bestDistance = math.huge
	for _, orb in orbs do
		local d = (orb.Base.X - x) ^ 2 + (orb.Base.Z - z) ^ 2
		if d < bestDistance then
			best, bestDistance = orb, d
		end
	end
	if best == nil then
		return nil, nil, nil
	end
	return best.Base, best.Core, best.Tier
end

-- A orb deste núcleo ainda está no chão (não foi pega nem sumiu)?
function OrbClient.alive(core: BasePart): boolean
	for _, orb in orbs do
		if orb.Core == core then
			return true
		end
	end
	return false
end

function OrbClient.init()
	folder = Instance.new("Folder")
	folder.Name = "WindOrbs"
	folder.Parent = Workspace
	makeSounds()
	local event = Remotes.event(Remotes.Names.Events.Orbs)
	event.OnClientEvent:Connect(function(added: { number }, taken: { number }, dropped: { number })
		for i = 1, #added - 4, 5 do
			add(added[i], added[i + 1], added[i + 2], added[i + 3], added[i + 4])
		end
		for _, id in dropped do
			remove(id, false)
		end
		local sounds = 0
		for _, id in taken do
			local orb = orbs[id]
			if orb and sounds < MAX_SOUNDS then
				task.delay(sounds * snd.Stagger, playCollect, OrbConfig.Tiers[orb.Tier].Pitch) -- tic-tic-tic
				sounds += 1
			end
			remove(id, true, sounds <= MAX_SOUNDS)
		end
	end)
	event:FireServer() -- pronto: o servidor só começa as orbs depois disso (não perde as primeiras)
	makeHighlights()
	makeEmitters()
	task.spawn(function()
		while true do
			task.wait(vis.Highlight.Every)
			refreshHighlights()
		end
	end)
	RunService.RenderStepped:Connect(function()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local t = os.clock()
		local camPos, look = camera.CFrame.Position, camera.CFrame.LookVector
		local parts: { BasePart } = {}
		local frames: { CFrame } = {}
		for _, orb in orbs do
			local to = orb.Base - camPos
			if to.Magnitude <= vis.AnimateDist and to:Dot(look) > -vis.Bob * 4 then
				local y = math.sin(t * vis.BobSpeed + orb.Phase) * vis.Bob
				local cf = CFrame.new(orb.Base + Vector3.new(0, y, 0))
				table.insert(parts, orb.Core)
				table.insert(frames, cf)
				table.insert(parts, orb.Shell)
				table.insert(frames, cf * CFrame.Angles(0, t * vis.Spin + orb.Phase, 0.4))
				table.insert(parts, orb.Aura)
				table.insert(frames, cf)
				if to.Magnitude <= vis.PulseDist then
					local tier = OrbConfig.Tiers[orb.Tier]
					orb.Aura.Transparency = tier.AuraAlpha + math.sin(t * vis.PulseSpeed + orb.Phase) * vis.PulseAmount
				end
				if orb.Ring then
					table.insert(parts, orb.Ring)
					table.insert(
						frames,
						cf
							* CFrame.Angles(0, t * vis.RingSpin + orb.Phase, 0)
							* CFrame.Angles(0.35, 0, 0)
							* CFrame.Angles(0, 0, math.pi / 2)
					)
				end
				local n = #orb.Wisps
				if n > 0 then
					local r = OrbConfig.Tiers[orb.Tier].Size * 0.9
					for i, w in orb.Wisps do
						local a = t * vis.WispSpin + orb.Phase + (i / n) * math.pi * 2
						table.insert(parts, w)
						table.insert(
							frames,
							cf * CFrame.new(math.cos(a) * r, math.sin(a * 0.7) * r * 0.5, math.sin(a) * r)
						)
					end
				end
			end
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return OrbClient
