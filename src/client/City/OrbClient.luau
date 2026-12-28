--!strict
-- Orbs de vento no CLIENTE: só desenha e toca o som (quem decide a coleta e o XP é o Match/OrbService).
-- Cada orb = modelo do Blender (SkillAssets/Orb_<tipo>: esfera de vidro + núcleo + desenho + anéis de vento), com cada
-- peça animada conforme o OrbMotionConfig, + halo atrás. Sem feixe vertical. Só as mais perto ganham contorno
-- (Highlight, visível através dos prédios) e partículas de vento (pool de emissores trocado de orb junto com o contorno).
-- Tamanho, cor e força do efeito pelo tipo (OrbConfig.Tiers). Um loop só anima todas.
-- Custo pelo gráfico (QualityConfig, OrbConfig.Visual.Fx): Low = comuns sem anel de vento nem halo; sem partículas.
-- Coletada: voa até o tornado encolhendo, com sopro + estalo cujo tom sobe em sequência (Logic/Orbs.streak);
-- várias pegas juntas (fileira) tocam uma depois da outra, rapidinho (Sound.Stagger).
-- Som pela API nova de áudio: AudioPlayer -> Wire -> AudioDeviceOutput (2D).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Orbs = require(Shared.Logic.Orbs)
local ViewCone = require(Shared.Logic.ViewCone)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local OrbMotionConfig = require(Shared.Config.OrbMotionConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Remotes = require(Shared.Remotes)
local Options = require(script.Parent.Parent.Options)
local OrbSwirl = require(script.Parent.OrbSwirl)
local QualityTier = require(script.Parent.QualityTier)
local Style = require(script.Parent.Parent.Ui.Style)
local VisualModels = require(script.Parent.VisualModels)

local BigNotice = require(script.Parent.BigNotice)

local OrbClient = {}
local collectedListeners: { (BasePart, number) -> () } = {}

function OrbClient.onCollected(listener: (BasePart, number) -> ())
	table.insert(collectedListeners, listener)
end

local vis = OrbConfig.Visual
local snd = OrbConfig.Sound
local localPlayer = Players.LocalPlayer

type Piece = {
	Part: BasePart,
	Motion: OrbMotionConfig.Piece,
	Size: Vector3,
	Offset: CFrame,
	Alpha: number,
	Ring: boolean, -- anel de vento: só aparece de perto
	NextFlash: number,
}
type Orb = {
	Core: BasePart, -- a esfera de vidro
	Pieces: { Piece }, -- todas as peças do modelo, com a esfera
	RingsOn: boolean,
	NextMove: number, -- os.clock do próximo movimento (Visual.MoveEvery)
	Base: Vector3,
	Bob: number,
	BobSeconds: number,
	Phase: number,
	Tier: number,
	At: Vector3,
	Swirl: OrbSwirl.Swirl?, -- só a paga
}
local orbs: { [number]: Orb } = {}
local drawnScale = 1 -- tamanho das orbs conforme o MEU tornado (Orbs.visualScale)

local function orbScale(): number
	local level = (Players.LocalPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	return Orbs.visualScale(vis.TornadoScale, Tornado.radius(TornadoConfig, level))
end

local function scaled(t: number): OrbConfig.Tier
	local tier = table.clone(OrbConfig.Tiers[t] or OrbConfig.Tiers[1])
	tier.Size *= drawnScale
	return tier
end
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

-- Peças do modelo da orb, já no tamanho do OrbConfig. O modelo não chegou: só uma esfera lisa.
local templates: { [string]: Model } = {}
local function makePieces(tier: OrbConfig.Tier, diameter: number, rings: boolean): (BasePart, { Piece })
	local template = templates[tier.Name] or VisualModels.clone("Orb_" .. tier.Name)
	if template == nil then
		return part("Orb", diameter, Enum.Material.SmoothPlastic, tier.Color, 0.3), {}
	end
	templates[tier.Name] = template
	local motion = OrbMotionConfig[tier.Name]
	local k = diameter / motion.Diameter
	local pieces: { Piece } = {}
	local core: BasePart? = nil
	for _, m in motion.Pieces do
		local source = template:FindFirstChild(m.Name) :: BasePart?
		local ring = string.find(m.Name, "WindRing", 1, true) ~= nil
		if source == nil or (ring and not rings) then
			continue
		end
		local p = source:Clone()
		p.Size = Vector3.new(m.Size[1], m.Size[2], m.Size[3]) * k
		if m.Name == "GlassShell" then
			core = p
			p.Name = "Orb"
		end
		table.insert(pieces, {
			Part = p,
			Motion = m,
			Size = p.Size,
			Offset = CFrame.new(Vector3.new(m.Offset[1], m.Offset[2], m.Offset[3]) * k),
			Alpha = p.Transparency,
			Ring = ring,
			NextFlash = 0,
		})
		if ring then
			p.Transparency = 1
		end
	end
	return core :: BasePart, pieces
end

-- Lugar de uma peça no instante t: orb * movimento * offset. `face` = orb virada (-Z) para a câmera.
local function pieceFrame(piece: Piece, at: CFrame, face: CFrame, t: number): CFrame
	local m = piece.Motion
	local cf = if m.Face then face else at
	if m.Axis and m.Spin then
		cf *= CFrame.fromAxisAngle(Vector3.new(m.Axis[1], m.Axis[2], m.Axis[3]), m.Spin * t)
	elseif m.Sway and m.SwaySeconds then
		cf *= CFrame.Angles(0, m.Sway * math.sin(2 * math.pi * t / m.SwaySeconds), 0)
	end
	if m.Punch and m.PunchSeconds then
		local u = t / m.PunchSeconds % 1
		local out = if u < 1 / 6 then u * 6 else (1 - u) * 1.2 -- vai rápido, volta devagar
		cf *= CFrame.new(0, 0, -m.Punch * piece.Size.Z / m.Size[3] * out)
	end
	return cf * piece.Offset
end

-- Núcleo que pulsa e clarão dos raios (mexem no tamanho: só de perto).
local function resizePiece(piece: Piece, t: number)
	local m = piece.Motion
	if m.Pulse and m.PulseSeconds then
		piece.Part.Size = piece.Size * (1 + m.Pulse * math.sin(2 * math.pi * t / m.PulseSeconds))
	elseif m.FlashEvery and m.FlashSeconds then
		if t >= piece.NextFlash + m.FlashSeconds then
			piece.NextFlash = t + m.FlashEvery[1] + math.random() * (m.FlashEvery[2] - m.FlashEvery[1])
			piece.Part.Size = piece.Size
		elseif t >= piece.NextFlash then
			piece.Part.Size = piece.Size * vis.FlashScale
		end
	end
end

local function badgeText(parent: Instance, text: string, y: number, height: number, color: Color3)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	local iconW = vis.BuffBadge.Height / vis.BuffBadge.Width -- tudo em escala: a plaquinha encolhe inteira
	label.Position = UDim2.fromScale(iconW, y)
	label.Size = UDim2.fromScale(0.94 - iconW, height)
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = text
	label.Parent = parent
end

-- Plaquinha das orbs de buff (também no Low): ícone do buff (o mesmo do HUD) + multiplicador + duração.
local function buffBadge(core: BasePart, tier: OrbConfig.Tier)
	local look = vis.BuffBadge
	local icons = UiConfig.BuffHud.Icons
	local board = Instance.new("BillboardGui")
	board.Name = "BuffBadge"
	board.MaxDistance = look.Range
	board.Size = UDim2.fromOffset(look.Width, look.Height)
	-- acima da esfera e à frente dela, com a borda de baixo encostada no topo
	board.StudsOffset = Vector3.new(0, tier.Size * vis.ShellScale / 2, tier.Size * vis.ShellScale / 2)
	board.SizeOffset = Vector2.new(0, 0.5)
	board.LightInfluence = 0
	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Color3.fromRGB(22, 31, 54)
	plate.BackgroundTransparency = 0.12
	plate.Parent = board
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = plate
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(look.Height / look.Width, 1)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = if tier.Kind == "Build" then icons.Build elseif (tier.Mult or 1) < 2 then icons.XpLow else icons.Xp
	icon.Parent = plate
	local white = Color3.new(1, 1, 1)
	badgeText(plate, `{tier.Mult}x`, 0, look.MultHeight, white)
	badgeText(plate, `{tier.Seconds}s`, look.MultHeight, 1 - look.MultHeight - 0.06, white)
	board.Parent = core
end

-- Brilho macio atrás da orb, na cor do modelo.
local function addHalo(core: BasePart, tier: OrbConfig.Tier, color: { number })
	local h = vis.Halo
	local size = tier.Size * tier.Aura * h.Scale
	local center = Instance.new("Attachment") -- direto na Part, o brilho nasceria num ponto qualquer dela
	local e = Instance.new("ParticleEmitter")
	e.Name = "Halo"
	e.Texture = h.Texture
	e.Color = ColorSequence.new(rgb(color))
	e.LightEmission = h.Glow
	e.LightInfluence = 0
	e.LockedToPart = true
	e.Speed = NumberRange.new(0)
	e.Lifetime = NumberRange.new(h.Seconds)
	e.Rate = 2 / h.Seconds
	e.Rotation = NumberRange.new(0, 360)
	e.Size = NumberSequence.new(size)
	e.ZOffset = -size / 2
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, h.Alpha),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = center
	center.Parent = core
end

-- ORB RARA: brilho dourado que pulsa e aparece de longe, por cima dos prédios (é a "marca no mapa" dela).
local function beacon(core: BasePart, color: Color3)
	local look = vis.Rare
	local board = Instance.new("BillboardGui")
	board.Name = "Beacon"
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Size = UDim2.fromOffset(look.Glow, look.Glow)
	local glow = Instance.new("ImageLabel")
	glow.BackgroundTransparency = 1
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1, 1)
	glow.Image = vis.Halo.Texture
	glow.ImageColor3 = color
	glow.ImageTransparency = 0.5
	glow.Parent = board
	if not GuiService.ReducedMotionEnabled then
		glow.Size = UDim2.fromScale(0.65, 0.65)
		TweenService:Create(glow, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			Size = UDim2.fromScale(1, 1),
		}):Play()
	end
	board.Parent = core
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 40
	light.Brightness = 0.4
	light.Parent = core
end

-- Nome da orb rara, uma vez só: número grande na cor dela, o resto branco, duração embaixo.
local function rareLabel(core: BasePart, tier: OrbConfig.Tier, color: Color3)
	local look = vis.Rare.Label
	local k = if UserInputService.TouchEnabled then look.Touch else 1
	local above = tier.Size * vis.ShellScale / 2
	local board = Instance.new("BillboardGui")
	board.Name = "RareLabel"
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Size = UDim2.fromOffset(320 * k, (look.Mult + look.Seconds + 12) * k)
	board.StudsOffset = Vector3.new(0, above * 1.2, above)
	board.SizeOffset = Vector2.new(0, 0.5)
	local body = Instance.new("Frame") -- encolhe de longe (UIScale), com o pé parado em cima da orb
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 1)
	body.Size = board.Size
	body.Parent = board
	Instance.new("UIScale").Parent = body
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, (look.Mult + 6) * k)
	row.Parent = body
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 9 * k)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	local mult = Style.heavy("Mult", `{tier.Mult}x`, look.Mult * k)
	mult.TextColor3 = Color3.new(1, 1, 1)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 201)),
		ColorSequenceKeypoint.new(0.45, color:Lerp(Color3.new(1, 1, 1), 0.45)),
		ColorSequenceKeypoint.new(1, color),
	})
	shade.Parent = mult
	local word = Style.heavy("Word", if tier.Kind == "Build" then "DAMAGE" else "XP", look.Word * k)
	word.TextColor3 = Color3.new(1, 1, 1)
	for i, label in { mult, word } do
		label.AutomaticSize = Enum.AutomaticSize.XY
		label.Size = UDim2.new()
		label.TextWrapped = false
		label.LayoutOrder = i
		label.Parent = row
	end
	local seconds = Style.heavy("Seconds", `{tier.Seconds} SECONDS`, look.Seconds * k)
	seconds.TextColor3 = Color3.fromRGB(255, 225, 58)
	seconds.Position = UDim2.fromOffset(0, (look.Mult + 6) * k)
	seconds.Size = UDim2.new(1, 0, 0, (look.Seconds + 4) * k)
	seconds.Parent = body
	board.Parent = core
end

-- Longe da câmera o nome encolhe: as orbs raras aparecem do mapa todo e os nomes se cobriam.
local function fitRareLabel(core: BasePart, distance: number)
	local board = core:FindFirstChild("RareLabel")
	local body = board and board:FindFirstChild("Body")
	local scale = body and body:FindFirstChildOfClass("UIScale")
	local seconds = body and body:FindFirstChild("Seconds") :: TextLabel?
	if scale and seconds then
		local look = vis.Rare.Label
		scale.Scale = math.clamp(look.FullDist * drawnScale / distance, look.MinScale, 1)
		seconds.Visible = scale.Scale >= look.SecondsFrom
	end
end

local function add(id: number, x: number, y: number, z: number, t: number)
	local tier = scaled(t)
	if orbs[id] then
		return
	end
	local fx = fxTier()
	local diameter = tier.Size * vis.ShellScale
	-- a esfera grande (Storm) sobe para não ficar enterrada no chão
	local motion = OrbMotionConfig[tier.Name]
	local bob = motion.Bob * diameter / motion.Diameter
	local base = Vector3.new(x, y + math.max(vis.Float, diameter / 2 + bob), z)
	local core, pieces = makePieces(tier, diameter, fx.Ring or tier.Kind ~= nil)
	core.Position = base
	local at = CFrame.new(base)
	for _, piece in pieces do
		piece.Part.CFrame = pieceFrame(piece, at, at, 0)
		piece.Part.Parent = folder
	end
	core.Parent = folder
	if fx.Halo or tier.Kind then
		addHalo(core, tier, motion.Halo)
	end
	if tier.Kind and not tier.Paid then
		buffBadge(core, tier)
	end
	local swirl: OrbSwirl.Swirl? = nil
	if tier.Paid then
		local color = rgb(if tier.Kind == "Build" then tier.Color else vis.Rare.XpColor)
		beacon(core, color)
		rareLabel(core, tier, color)
		swirl = OrbSwirl.new(core, Vector3.new(x, y, z), color, diameter)
	end
	orbs[id] = {
		Core = core,
		Pieces = pieces,
		RingsOn = false,
		NextMove = 0,
		Base = base,
		Bob = bob,
		BobSeconds = motion.BobSeconds,
		Phase = math.random() * math.pi * 2,
		Tier = t,
		At = Vector3.new(x, y, z),
		Swirl = swirl,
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
	local tier = scaled(orb.Tier)
	local pos = orb.Core.Position
	for _, name in { "BuffBadge", "Beacon", "RareLabel", "Swirl" } do
		local extra = orb.Core:FindFirstChild(name)
		if extra then
			extra:Destroy()
		end
	end
	local halo = orb.Core:FindFirstChildOfClass("Attachment")
	if halo then
		halo:Destroy()
	end
	-- o emissor de partículas (do pool) volta para a pasta antes de o núcleo sumir
	for _, e in emitters do
		if e.Parent == orb.Core then
			e.Enabled = false
			e.Parent = folder
		end
	end
	local flying: { BasePart } = if #orb.Pieces == 0 then { orb.Core } else {}
	for _, piece in orb.Pieces do
		table.insert(flying, piece.Part)
	end
	if not collected or root == nil then
		for _, p in flying do
			p:Destroy()
		end
		return
	end
	burst(pos, tier, withParticles ~= false)
	-- puxada de longe pelo PULL: voa mais tempo, para dar para ver o arrasto
	local seconds = math.clamp((root.Position - pos).Magnitude / vis.PullSpeed, vis.PopSeconds, vis.PullSeconds)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, p in flying do
		TweenService:Create(p, info, { Position = root.Position, Size = Vector3.one * 0.2, Transparency = 1 }):Play()
	end
	task.delay(seconds, function()
		for _, p in flying do
			p:Destroy()
		end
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
-- accept(tipo) = false pula aquele tipo.
function OrbClient.nearest(x: number, z: number, accept: (number) -> boolean): (Vector3?, BasePart?, number?)
	local best: Orb? = nil
	local bestDistance = math.huge
	for _, orb in orbs do
		if not accept(orb.Tier) then
			continue
		end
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
	-- subiu ou desceu de nível: redesenha as que estão no chão no tamanho novo
	local function rescale()
		local k = orbScale()
		if math.abs(k - drawnScale) < 0.01 then
			return
		end
		drawnScale = k
		local list = table.clone(orbs)
		for id, orb in list do
			remove(id, false)
			add(id, orb.At.X, orb.At.Y, orb.At.Z, orb.Tier)
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(rescale)
	rescale()
	folder = Instance.new("Folder")
	folder.Name = "WindOrbs"
	folder.Parent = Workspace
	makeSounds()
	BigNotice.init()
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
			if orb then
				for _, listener in collectedListeners do
					listener(orb.Core, orb.Tier)
				end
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
		local view = camera.ViewportSize
		local cone = ViewCone.cos(camera.FieldOfView, view.X, view.Y, 10)
		local parts: { BasePart } = {}
		local frames: { CFrame } = {}
		for _, orb in orbs do
			local to = orb.Base - camPos
			local distance, special = to.Magnitude, OrbConfig.Tiers[orb.Tier].Kind ~= nil
			-- fora da tela não se mexe; as de buff têm facho alto, que pode aparecer com a orb fora: só as de trás param
			local size = orb.Core.Size.X
			if
				ViewCone.outside(if special then 0 else cone, to:Dot(look), distance, size * (if special then 1 else 3))
			then
				continue
			end
			-- as de buff (poucas) se mexem em qualquer distância: com o tornado grande a câmera fica longe
			local near = distance <= vis.AnimateDist or special
			-- perto se mexe liso; quanto mais longe, menos vezes por segundo (ninguém nota e são ~48 orbs x 6 peças)
			if t < orb.NextMove and near == orb.RingsOn then
				continue
			end
			local every = vis.MoveEvery
			orb.NextMove = t + (if distance <= vis.SmoothDist then every.Near elseif near then every.Mid else every.Far)
			local badge = if special then orb.Core:FindFirstChild("BuffBadge") :: BillboardGui? else nil
			if badge then
				local tag = vis.BuffBadge
				local k = math.clamp(tag.FullDist / distance, tag.MinScale, 1)
				badge.Size = UDim2.fromOffset(tag.Width * k, tag.Height * k)
			end
			if orb.Swirl then
				OrbSwirl.step(orb.Swirl, t)
				fitRareLabel(orb.Core, distance)
				local mark = orb.Core:FindFirstChild("Beacon") :: BillboardGui?
				if mark then
					mark.Enabled = distance > size * vis.Rare.GlowFrom
				end
			end
			local clock = t + orb.Phase
			local y = if near then math.sin(2 * math.pi * clock / orb.BobSeconds) * orb.Bob else 0
			local cf = CFrame.new(orb.Base + Vector3.new(0, y, 0))
			-- a frente (-Z) sempre encara a câmera: o brilho da esfera e os números são feitos para essa vista
			local face = cf * camera.CFrame.Rotation * CFrame.Angles(0, math.pi, 0)
			local flip = near ~= orb.RingsOn
			orb.RingsOn = near
			for _, piece in orb.Pieces do
				if flip and piece.Ring then
					piece.Part.Transparency = if near then piece.Alpha else 1
				end
				if near then
					resizePiece(piece, clock)
				end
				if near or (flip or piece.Motion.Face) and not piece.Ring then
					table.insert(parts, piece.Part)
					table.insert(frames, pieceFrame(piece, cf, face, if near then clock else 0))
				end
			end
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return OrbClient
