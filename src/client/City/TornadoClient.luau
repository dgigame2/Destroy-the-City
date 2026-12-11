--!strict
-- Visual do jogador-tornado (só cliente; o dano e o XP são do servidor, ver server/Match/TornadoService).
--   * Esconde o corpo de todos os jogadores e desenha um funil no lugar, do tamanho do nível
--     (raio e altura de Logic/Tornado) e da cor da forma (TornadoConfig.Forms).
--   * Põe o personagem no grupo de colisão "Tornado" e a cidade em "CityBuildings": o tornado atravessa
--     construções e destroços, mas pisa no chão (grupos registrados no servidor).
--   * Barra de XP do jogador local ("LV 12/15 · forma · XP/precisa") + botão EVOLVE / REBIRTH! (tecla R)
--     e a janela de confirmação do rebirth.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Wind = require(Shared.Logic.Wind)
local Prices = require(Shared.Logic.Prices)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local WindConfig = require(Shared.Config.WindConfig)
local ElementFxConfig = require(Shared.Config.ElementFxConfig)
local Remotes = require(Shared.Remotes)

local UiConfig = require(Shared.Config.UiConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local hud = UiConfig.Hud
local hudArt = UiConfig.HudArt
local menu = UiConfig.RebirthMenu

local Style = require(script.Parent.Parent.Ui.Style)
local Menu = require(script.Parent.Parent.Ui.Menu)
local QualityTier = require(script.Parent.QualityTier)
local LevelUpScreen = require(script.Parent.LevelUpScreen)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local Options = require(script.Parent.Parent.Options)

local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local TornadoVfx = require(script.Parent.TornadoVfx)
local GroundFx = require(script.Parent.GroundFx)
local VisualModels = require(script.Parent.VisualModels)

local TornadoClient = {}

local cfg = TornadoConfig :: Tornado.Config
local fx = TornadoConfig.Visual
local rebirthFx = TornadoConfig.RebirthFx
local wind = TornadoConfig.BurstWind
local evolveFx = TornadoConfig.Evolve
local STRANDS = 3 -- fitas em espiral
local RINGS = 4 -- níveis de fumaça orbitando o funil
local OTHERS = 0.6 -- tornado dos outros: menos partículas
local stormTint = Color3.fromRGB(fx.StormTint[1], fx.StormTint[2], fx.StormTint[3])

local bandTransparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, fx.BandEdgeTransparency),
	NumberSequenceKeypoint.new(0.5, fx.BandCenterTransparency),
	NumberSequenceKeypoint.new(1, fx.BandEdgeTransparency),
})
local contourTransparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, fx.ContourEdgeTransparency),
	NumberSequenceKeypoint.new(0.5, fx.ContourCenterTransparency),
	NumberSequenceKeypoint.new(1, fx.ContourEdgeTransparency),
})
local coreTransparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, fx.CoreEdgeTransparency),
	NumberSequenceKeypoint.new(0.5, fx.CoreTransparency),
	NumberSequenceKeypoint.new(1, fx.CoreEdgeTransparency),
})
local closeTransparency = NumberSequence.new(fx.CameraClearTransparency)
local windTransparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, fx.BandCenterTransparency),
	NumberSequenceKeypoint.new(1, 1),
})
local windColor = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(table.unpack(wind.EdgeColor))),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(table.unpack(wind.CenterColor))),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(table.unpack(wind.EdgeColor))),
})

type Ribbon = { Beam: Beam, A0: Attachment, A1: Attachment }
type Orbit = { Attachment: Attachment, Emitter: ParticleEmitter, Height: number }
type Visual = {
	Root: Part,
	Model: Model?,
	Vfx: TornadoVfx.Vfx?, -- vento próprio do modelo em peças
	Ground: GroundFx.Fx?, -- área de contato, rajadas e material subindo (um por forma)
	Strands: { Ribbon },
	Core: Ribbon,
	Aura: { Ribbon },
	AuraPivot: Attachment,
	Rebirths: number,
	HasAura: boolean,
	CameraClose: boolean,
	Wind: { Ribbon },
	SpiralActive: boolean?,
	Spiral: MeshPart?,
	WindAge: number,
	WindDirection: Vector3,
	WindBands: number,
	WindIn: boolean, -- vento do EVOLVE: fecha no tornado em vez de abrir
	WindSeconds: number,
	EvolveAge: number,
	EvolveSeconds: number, -- 0 = sem animação
	Orbits: { Orbit },
	Dust: ParticleEmitter,
	Debris: ParticleEmitter,
	Cloud: ParticleEmitter,
	CloudAt: Attachment,
	Angle: number,
	Level: number,
	Form: Tornado.Form,
	Radius: number,
	Own: boolean,
}

local localPlayer = Players.LocalPlayer
local visuals: { [Player]: Visual } = {}
local folder: Folder? = nil

local function container(): Folder
	if folder == nil or folder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "Tornadoes"
		f.Parent = Workspace
		folder = f
	end
	return folder :: Folder
end

local function ribbon(root: Instance, name: string): Ribbon
	local a0 = Instance.new("Attachment")
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Parent = root
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.FaceCamera = true
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Enabled = false
	beam.Parent = root
	return { Beam = beam, A0 = a0, A1 = a1 }
end

local function smoke(name: string, parent: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = ElementFxConfig.Textures.Smoke
	e.LightEmission = 0
	e.LightInfluence = fx.SmokeLightInfluence
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Parent = parent
	return e
end

-- O núcleo segura a silhueta; as fitas e a fumaça em órbita dão movimento.
local function newVisual(own: boolean): Visual
	local root = Instance.new("Part")
	root.Name = "Tornado"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Transparency = 1
	root.Size = Vector3.one

	local strands = {}
	for i = 1, STRANDS do
		local strand = ribbon(root, "Funnel")
		local beam = strand.Beam
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 1.2
		beam.LightInfluence = fx.SmokeLightInfluence
		strands[i] = strand
	end
	local auraPivot = Instance.new("Attachment")
	auraPivot.Name = "RebirthPivot"
	auraPivot.Parent = root
	local aura = {}
	local core = ribbon(root, "FunnelCore")
	core.Beam.Segments = 2
	core.Beam.LightInfluence = fx.SmokeLightInfluence
	local windRibbons = {}
	for i = 1, wind.Bands do
		local band = ribbon(root, "BurstWind")
		band.Beam.Color = windColor
		band.Beam.Transparency = windTransparency
		windRibbons[i] = band
	end

	local orbits = {}
	for i = 1, RINGS do
		local f = (i - 0.5) / RINGS -- 0 = embaixo, 1 = em cima
		local a = Instance.new("Attachment")
		a.Parent = root
		local e = smoke("Ring" .. i, a)
		e.Lifetime = NumberRange.new(0.45, 0.7)
		e.Speed = NumberRange.new(0)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, fx.SmokeTransparency),
			NumberSequenceKeypoint.new(1, 1),
		})
		orbits[i] = { Attachment = a, Emitter = e, Height = f }
	end

	local baseAt = Instance.new("Attachment")
	baseAt.Parent = root
	local dust = smoke("Dust", baseAt)
	dust.Color = ColorSequence.new(Color3.fromRGB(196, 178, 140))
	dust.Lifetime = NumberRange.new(0.7, 1.3)
	dust.SpreadAngle = Vector2.new(85, 85)
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })

	local debris = Instance.new("ParticleEmitter")
	debris.Name = "Debris"
	debris.Texture = ElementFxConfig.Textures.Sparks
	debris.Color = ColorSequence.new(Color3.fromRGB(110, 90, 70))
	debris.LightEmission = 0
	debris.Lifetime = NumberRange.new(0.8, 1.4)
	debris.SpreadAngle = Vector2.new(30, 30)
	debris.Rotation = NumberRange.new(0, 360)
	debris.RotSpeed = NumberRange.new(-360, 360)
	debris.Parent = baseAt

	local cloudAt = Instance.new("Attachment")
	cloudAt.Parent = root
	local cloud = smoke("Cloud", cloudAt)
	cloud.Lifetime = NumberRange.new(1.2, 2)
	cloud.Speed = NumberRange.new(0, 2)
	cloud.SpreadAngle = Vector2.new(180, 20)
	cloud.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, fx.CloudTransparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	root.Parent = container()
	return {
		Root = root,
		Strands = strands,
		Core = core,
		Aura = aura,
		AuraPivot = auraPivot,
		Rebirths = -1,
		HasAura = false,
		CameraClose = false,
		Wind = windRibbons,
		WindAge = wind.Seconds,
		WindDirection = Vector3.xAxis,
		WindBands = 0,
		WindIn = false,
		WindSeconds = wind.Seconds,
		EvolveAge = 0,
		EvolveSeconds = 0,
		Orbits = orbits,
		Dust = dust,
		Debris = debris,
		Cloud = cloud,
		CloudAt = cloudAt,
		-- fwjelaa-ignore: paid-random-no-policy (sorteio só visual; a compra aqui é o SKIP EVOLVE, sem sorteio)
		Angle = math.random() * math.pi * 2,
		Level = 0,
		Form = cfg.Forms[1],
		Radius = 0,
		Own = own,
	}
end

local function updateVisibility(v: Visual)
	local close = v.CameraClose
	if v.Model then
		for _, part in v.Model:GetChildren() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = if close then fx.CameraClearTransparency else 0
			end
		end
	end
	v.Core.Beam.Transparency = if close then closeTransparency else coreTransparency
	for i, strand in v.Strands do
		strand.Beam.Transparency = if close
			then closeTransparency
			elseif i == STRANDS then contourTransparency
			else bandTransparency
	end
	for _, arc in v.Aura do
		arc.Beam.Enabled = v.HasAura and not close
	end
	for _, orbit in v.Orbits do
		orbit.Emitter.Enabled = not close and v.Model == nil
		if close then
			orbit.Emitter:Clear()
		end
	end
	v.Cloud.Enabled = v.Model == nil and not close and v.Form.Crown > 0
	v.Dust.Enabled = not close and v.Vfx == nil -- o modelo em peças tem a própria poeira
	if close then
		v.Cloud:Clear()
		v.Dust:Clear()
	end
end

-- Tamanho, cor e quantidade de partículas: só quando o nível muda (não a cada frame).
local function resize(v: Visual, level: number, rebirths: number)
	local form = cfg.Forms[Tornado.form(cfg, level)]
	if form ~= v.Form or level < v.Level then
		for _, orbit in v.Orbits do
			orbit.Emitter:Clear()
		end
		v.Dust:Clear()
		v.Debris:Clear()
		v.Cloud:Clear()
	end
	v.Rebirths = rebirths
	local r = Tornado.radius(cfg, level)
	if form ~= v.Form or v.Model == nil then
		if v.Model then
			v.Model:Destroy()
		end
		if v.Vfx then
			TornadoVfx.destroy(v.Vfx)
			v.Vfx = nil
		end
		if v.Ground then
			GroundFx.destroy(v.Ground)
			v.Ground = nil
		end
		v.Model = VisualModels.clone((form.Name:gsub(" ", "_")))
		if v.Model then
			v.Model.Parent = v.Root
			local spin = SpinModelConfig.Models[v.Model.Name]
			if spin then
				v.Vfx = TornadoVfx.new(v.Root, spin, v.Own)
				v.Ground = GroundFx.new(v.Root, v.Model.Name, spin, v.Own)
			end
		end
	end
	v.Level, v.Form, v.Radius = level, form, r
	local h = r * form.Height
	if v.Model then
		v.Model:ScaleTo(v.Model:GetScale() * h / v.Model:GetExtentsSize().Y)
	end
	local color = Color3.fromRGB(form.Color[1], form.Color[2], form.Color[3])
	local smokeColor = color:Lerp(stormTint, fx.SmokeTint * form.Density)
	local cloudColor = color:Lerp(stormTint, fx.CloudTint * form.Density)
	local aura = Tornado.rebirthColor(rebirthFx.Colors, rebirths)
	local auraColor = if aura then Color3.fromRGB(aura[1], aura[2], aura[3]) else color
	v.HasAura = aura ~= nil
	local quality = QualityTier.current().Particles * (Options.get().Effects / 100)
	local q = quality * (if v.Own then 1 else OTHERS) * form.Density
	if v.Vfx and v.Model then
		TornadoVfx.resize(v.Vfx, v.Model:GetScale(), quality * (if v.Own then 1 else OTHERS))
		if v.Ground then
			GroundFx.resize(v.Ground, v.Model:GetScale(), quality * (if v.Own then 1 else OTHERS))
		end
	end
	v.WindBands = math.max(1, math.round(wind.Bands * quality))
	for _, band in v.Wind do
		band.Beam.Segments = math.round(wind.Segments * quality)
	end
	for i, s in v.Strands do
		-- Uma fita limpa mantém a silhueta das formas grandes quando a fumaça perde detalhe à distância.
		local contour = i == STRANDS
		local widthScale = if contour then fx.ContourWidthScale else 1
		s.Beam.Enabled = v.Model == nil and i <= form.Bands
		s.Beam.Texture = if contour then "" else ElementFxConfig.Textures.Smoke
		s.Beam.Color = ColorSequence.new(smokeColor, cloudColor)
		s.Beam.Segments = math.round(fx.BandSegments * quality)
		s.Beam.Width0 = r * fx.BandWidthAtBase * form.Density * widthScale
		s.Beam.Width1 = r * fx.BandWidthAtTop * form.Top * widthScale
		s.Beam.CurveSize0 = h * fx.BandCurve
		s.Beam.CurveSize1 = -h * fx.BandCurve
	end
	v.Core.A1.Position = Vector3.new(r * form.Bend, h, 0)
	v.Core.Beam.Enabled = v.Model == nil
	v.Core.Beam.Color = ColorSequence.new(smokeColor, cloudColor)
	v.Core.Beam.Width0 = r * form.Base * fx.CoreWidthScale
	v.Core.Beam.Width1 = r * form.Top * fx.CoreWidthScale
	for _, o in v.Orbits do
		local size = r * Tornado.visualRadius(form, o.Height) * fx.SmokeWidthScale
		o.Emitter.Color = ColorSequence.new(smokeColor:Lerp(cloudColor, o.Height))
		o.Emitter.Size =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 1.4) })
		o.Emitter.Acceleration = Vector3.new(0, r * 1.5, 0)
		o.Emitter.Rate = 28 * q
	end
	v.Dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, r * 0.4), NumberSequenceKeypoint.new(1, r * 1.1) })
	v.Dust.Speed = NumberRange.new(r * 0.8, r * 1.6)
	v.Dust.Rate = 22 * q
	v.Debris.Size = NumberSequence.new(math.max(0.4, r * 0.06))
	v.Debris.Speed = NumberRange.new(r * 1.2, r * 2.2)
	v.Debris.Acceleration = Vector3.new(0, -r * 0.8, 0)
	v.Debris.Rate = 14 * q
	v.Cloud.Color = ColorSequence.new(cloudColor)
	v.Cloud.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, r * form.Crown * 0.64),
		NumberSequenceKeypoint.new(1, r * form.Crown),
	})
	v.Cloud.Rate = if form.Crown > 0 then 6 * q else 0
	v.CloudAt.Position = Vector3.new(r * form.Bend, h, 0)
	if aura then
		local topRadius = r * form.Top
		if v.Model then
			local size = v.Model:GetExtentsSize()
			topRadius = math.max(size.X, size.Z) / 2
		end
		for i, fraction in rebirthFx.Heights do
			local arc = v.Aura[i]
			if not arc then
				arc = ribbon(v.AuraPivot, "RebirthArc")
				arc.Beam.Transparency = NumberSequence.new(0)
				v.Aura[i] = arc
			end
			local radius = topRadius
				* rebirthFx.Clearance
				* (rebirthFx.BaseRadius + (1 - rebirthFx.BaseRadius) * fraction)
			local start = i * rebirthFx.Stagger
			local rise = h * rebirthFx.Rise
			for j, attachment in { arc.A0, arc.A1 } do
				local t = j - 1
				local angle = start + t * rebirthFx.Arc
				attachment.Position =
					Vector3.new(radius * math.cos(angle), h * fraction + t * rise, radius * math.sin(angle))
				attachment.Axis = Vector3.new(-math.sin(angle), rise / (radius * rebirthFx.Arc), math.cos(angle)).Unit
			end
			local curve = radius * (4 / 3) * math.tan(rebirthFx.Arc / 4)
			arc.Beam.CurveSize0 = curve
			arc.Beam.CurveSize1 = curve
			arc.Beam.Color = ColorSequence.new(auraColor)
			arc.Beam.LightInfluence = 0
			arc.Beam.Width0 = h * rebirthFx.Width
			arc.Beam.Width1 = arc.Beam.Width0 * rebirthFx.TipWidth
			arc.Beam.Segments = math.round(rebirthFx.Segments * quality)
		end
	end
	updateVisibility(v)
end

local function windAttachment(angle: number, center: Vector3, radius: number): CFrame
	local cos, sin = math.cos(angle), math.sin(angle)
	local point = center + Vector3.new(cos * radius, 0, sin * radius)
	return CFrame.fromMatrix(point, Vector3.new(-sin, 0, cos), Vector3.yAxis)
end

local function updateWind(v: Visual, dt: number)
	if v.WindAge >= v.WindSeconds then
		return
	end
	v.WindAge = math.min(v.WindAge + dt, v.WindSeconds)
	local progress = v.WindAge / v.WindSeconds
	local eased = 1 - (1 - progress) ^ 2
	local r = v.Radius
	local from = if v.WindIn then evolveFx.WindStart else wind.RadiusStart
	local to = if v.WindIn then wind.RadiusStart else wind.RadiusEnd
	local radius = r * (from + (to - from) * eased)
	local height = r * v.Form.Height * (wind.HeightStart + (wind.HeightEnd - wind.HeightStart) * progress)
	local angle = math.atan2(v.WindDirection.Z, v.WindDirection.X) + wind.Sweep * eased
	local drift = v.WindDirection * (if v.WindIn then 0 else r * wind.AimDrift * eased)
	local spiral = v.Spiral
	if spiral then
		if v.SpiralActive then
			local diameter = radius * 2
			spiral.Size = spiral.Size * (diameter / math.max(spiral.Size.X, spiral.Size.Z))
			spiral.CFrame = v.Root.CFrame
				* CFrame.new(drift.X, spiral.Size.Y / 2, drift.Z)
				* CFrame.Angles(0, -angle, 0)
			spiral.Transparency = progress * progress
			return
		end
	end
	local width = r * wind.Width * (1 - progress)
	for i, band in v.Wind do
		band.Beam.Enabled = i <= v.WindBands and progress < 1
		if band.Beam.Enabled then
			local sweep = angle + (i - 1) * math.pi
			local center = drift + Vector3.yAxis * (height * i / v.WindBands)
			band.A0.CFrame = windAttachment(sweep - wind.Arc, center, radius)
			band.A1.CFrame = windAttachment(sweep, center, radius)
			local curve = radius * 4 / 3 * math.tan(wind.Arc / 4)
			band.Beam.CurveSize0 = curve
			band.Beam.CurveSize1 = curve
			band.Beam.Width0 = width * wind.TailWidth
			band.Beam.Width1 = width
		end
	end
end

local function gust(v: Visual, inward: boolean, seconds: number)
	v.SpiralActive = false
	if v.Spiral then
		v.Spiral.Transparency = 1
	end
	v.WindIn, v.WindSeconds, v.WindAge = inward, seconds, 0
end

-- Clarão curto que some sozinho (forma nova e rebirth).
local function flash(v: Visual)
	local model = v.Model
	if model == nil or v.CameraClose then
		return
	end
	local light = Instance.new("Highlight")
	light.FillColor = Color3.new(1, 1, 1)
	light.FillTransparency = 0.2
	light.OutlineTransparency = 1
	light.DepthMode = Enum.HighlightDepthMode.Occluded
	light.Parent = model
	local tween = TweenService:Create(light, TweenInfo.new(evolveFx.Flash), { FillTransparency = 1 })
	tween.Completed:Once(function()
		light:Destroy()
	end)
	tween:Play()
end

-- Nível mudou: EVOLVE anima (a forma nova só aparece em ChangeAt); rebirth dá o clarão; o resto troca na hora.
local function updateLevel(v: Visual, level: number, rebirths: number, dt: number)
	if v.EvolveSeconds > 0 then
		v.EvolveAge += dt
		if level < v.Level or v.EvolveAge >= v.EvolveSeconds then
			v.EvolveAge, v.EvolveSeconds = 0, 0
		end
	end
	if level == v.Level and rebirths == v.Rebirths then
		return
	end
	local changesForm = v.Level > 0 and Tornado.form(cfg, level) ~= Tornado.form(cfg, v.Level)
	if v.EvolveSeconds == 0 and v.EvolveAge == 0 and v.Level > 0 and level > v.Level and rebirths == v.Rebirths then
		v.EvolveSeconds = Tornado.evolveSeconds(cfg, v.Level, level)
		gust(v, true, v.EvolveSeconds * evolveFx.ChangeAt)
	end
	local animating = v.EvolveSeconds > 0
	if animating and changesForm and v.EvolveAge < v.EvolveSeconds * evolveFx.ChangeAt then
		return -- ainda juntando vento
	end
	local reborn = v.Rebirths >= 0 and rebirths > v.Rebirths
	resize(v, level, rebirths)
	if reborn or (changesForm and animating) then
		flash(v)
		gust(v, false, wind.Seconds)
	end
end

-- Grupo de colisão do tornado (o corpo fica invisível pelo servidor, ver TornadoService).
local function hidePart(part: Instance)
	if part:IsA("BasePart") then
		part.CollisionGroup = "Tornado"
	end
end

local function onCharacter(player: Player, character: Model)
	for _, d in character:GetDescendants() do
		hidePart(d)
	end
	character.DescendantAdded:Connect(hidePart)
	if visuals[player] == nil then
		visuals[player] = newVisual(player == localPlayer)
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

-- A cidade é montada aqui no cliente: construções e destroços entram no grupo que o tornado atravessa.
local function watchCity()
	local city = Workspace:WaitForChild("City")
	local function mark(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = "CityBuildings"
		end
	end
	for _, name in { "Buildings", "Wrecks" } do
		local f = city:WaitForChild(name)
		for _, d in f:GetDescendants() do
			mark(d)
		end
		f.DescendantAdded:Connect(mark)
	end
end

local function update(dt: number)
	for player, v in visuals do
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido abaixo)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if player.Parent == nil then
			v.Root:Destroy()
			visuals[player] = nil
			continue
		end
		if root == nil then
			v.Root.Parent = nil
			continue
		end
		v.Root.Parent = container()
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		updateLevel(v, level, rebirths, dt)
		local r, form = v.Radius, v.Form
		local h = r * form.Height
		local bend = r * form.Bend
		local spin = if v.EvolveSeconds > 0 then evolveFx.SpinBoost else 1
		v.Angle = (v.Angle + dt * form.Spin * spin * math.pi * 2) % (math.pi * 4) -- duas voltas: as peças usam múltiplos de 0.5
		v.Root.CFrame = CFrame.new(root.Position - Vector3.new(0, TornadoConfig.RootToGround, 0))
		if v.Model then
			if v.Vfx then
				local speed = root.AssemblyLinearVelocity / math.max(Tornado.walkSpeed(cfg, level, rebirths), 1)
				TornadoVfx.update(v.Vfx, v.Model, v.Root.CFrame, v.Angle, dt, speed.X, speed.Z, v.CameraClose)
				if v.Ground then
					GroundFx.update(v.Ground, v.Root.CFrame, dt, speed.X, speed.Z, v.CameraClose, player.Character)
				end
			else
				v.Model:PivotTo(v.Root.CFrame * CFrame.Angles(0, v.Angle, 0))
			end
		end
		if v.HasAura and not v.CameraClose then
			v.AuraPivot.CFrame = CFrame.Angles(0, os.clock() * rebirthFx.Spin, 0)
		end
		local camera = Workspace.CurrentCamera
		if v.Own and camera then
			local relative = camera.CFrame.Position - v.Root.Position
			local threshold = r * (if v.CameraClose then fx.CameraClearExit else fx.CameraClearEnter)
			local close = math.abs(relative.Y - h / 2) <= h / 2 + threshold
				and relative.X ^ 2 + relative.Z ^ 2 < threshold ^ 2
			if close ~= v.CameraClose then
				v.CameraClose = close
				updateVisibility(v)
			end
		end
		for i = 1, form.Bands do
			local s = v.Strands[i]
			local a = v.Angle + (i - 1) * math.pi * 2 / form.Bands
			s.A0.Position = Vector3.new(math.cos(a) * r * form.Base, 0, math.sin(a) * r * form.Base)
			local top = a + form.Twist
			s.A1.Position = Vector3.new(bend + math.cos(top) * r * form.Top, h, math.sin(top) * r * form.Top)
		end
		for i, o in v.Orbits do
			local a = v.Angle * (1.5 + o.Height) + i * 1.7
			local ri = r * Tornado.visualRadius(form, o.Height) * fx.OrbitRadiusScale
			o.Attachment.Position = Vector3.new(bend * o.Height + math.cos(a) * ri, h * o.Height, math.sin(a) * ri)
		end
		updateWind(v, dt)
	end
end

-- ===== barra de XP =====

-- Círculo do tornado atual (esquerda) e da próxima forma (direita); medidas do mockup.
local function portrait(parent: Frame, side: number)
	local dia = if side == 0 then 156 else 190
	local ring = Style.art(
		if side == 0 then "CurrentRing" else "NextRing",
		if side == 0 then hudArt.RingLeft else hudArt.RingRight,
		UDim2.fromOffset(dia, dia),
		6
	)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = if side == 0 then UDim2.fromOffset(78, 99) else UDim2.fromOffset(863, 95)
	ring.Parent = parent
	local ringFx = hud.Ring
	-- emblema: discos empilhados (UIStroke não acompanha o UIScale do HUD)
	local function disc(name: string, size: number, color: { number }): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.new(size, -29 * size, size, -29 * size)
		frame.BackgroundColor3 = Color3.fromRGB(color[1], color[2], color[3])
		frame.BorderSizePixel = 0
		frame.ZIndex = 6
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = frame
		frame.Parent = ring
		return frame
	end
	ring.ImageTransparency = 1
	disc("Outline", 1.1, { 0, 0, 0 })
	disc("Back", 1, ringFx.Back)
	local rim = disc("Rim", ringFx.RimSize, ringFx.Inner)
	local inner = disc("Inner", ringFx.InnerSize, ringFx.Inner)
	Style.studs(inner, UDim.new(0.5, 0), 6)
	local view = Instance.new("ImageLabel") -- ícone da forma (render do modelo do jogo)
	view.Name = if side == 0 then "CurrentForm" else "NextForm"
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.fromScale(0.5, 0.5)
	view.Size = UDim2.new(1, -18, 1, -18)
	view.BackgroundTransparency = 1
	view.ScaleType = Enum.ScaleType.Fit
	view.ZIndex = 7
	view.Parent = ring
	local displayed: string? = nil
	return function(name: string?, silhouette: boolean?)
		view.ImageColor3 = if silhouette then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
		local fill = if silhouette then ringFx.Locked else ringFx.Inner
		inner.BackgroundColor3 = Color3.fromRGB(fill[1], fill[2], fill[3])
		ring.Visible = name ~= nil
		if not name or displayed == name then
			return
		end
		for _, form in cfg.Forms do
			if form.Name == name then
				local h, sat = Color3.fromRGB(form.Color[1], form.Color[2], form.Color[3]):ToHSV()
				local color = Color3.fromHSV(h, math.min(sat * ringFx.RimVivid, 1), 1) -- mesma cor da forma, mais viva
				rim.BackgroundColor3 = if displayed then Color3.new(1, 1, 1) else color
				TweenService:Create(rim, TweenInfo.new(ringFx.BurstSeconds), { BackgroundColor3 = color }):Play()
			end
		end
		displayed = name
		view.Image = UiConfig.FormIcons[name] or ""
	end
end
local function buildHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TornadoHud"
	gui.DisplayOrder = 1 -- a janela do rebirth fica por cima da vida e da skill
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local holder = Instance.new("Frame")
	holder.Name = "XpBar"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Size = UDim2.fromOffset(hud.W, hud.H)
	holder.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local function fitBar()
		-- menor que o mockup (celular até hud.MinScale)
		local full = Style.hudScale(gui)
		local wanted = math.min(full, math.max(full * hud.XpScale, hud.MinScale))
		-- SEMPRE em cima, na faixa da barra do Roblox (pedido do usuário: no meio da tela ocupa demais).
		-- Centro da tela inteira; tela estreita: encolhe até caber entre os botões do Roblox (piso TopMinScale,
		-- texto ainda legível) e, se nem assim couber, anda para a direita dos botões.
		local free = GuiService.TopbarInset
		local left = gui.AbsolutePosition.X
		local screenCenter = (Workspace.CurrentCamera :: Camera).ViewportSize.X / 2
		local room = math.min(screenCenter - free.Min.X, free.Max.X - screenCenter) - UiConfig.Gap
		local s = if free.Width > 0 then math.clamp(room / (hud.W / 2), hud.TopMinScale, wanted) else wanted
		local half = hud.W / 2 * s + UiConfig.Gap
		local x = if free.Width > 0 then math.max(screenCenter, free.Min.X + half) else screenCenter
		scale.Scale = s
		holder.Position = UDim2.fromOffset(x - left, hud.Top * s - UiConfig.TopbarInset)
	end
	Style.onResize(gui, fitBar)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitBar)
	fitBar()
	local function place(name: string, id: string, x: number, y: number, w: number, h: number, z: number): ImageLabel
		local image = Style.art(name, id, UDim2.fromOffset(w, h), z)
		image.Position = UDim2.fromOffset(x, y)
		image.Parent = holder
		return image
	end
	place("Panel", hudArt.Panel, 123, 2, 676, 174, 2)
	place("XpTrack", hudArt.XpTrack, 153, 64, 616, 62, 3)
	local clip = Instance.new("Frame")
	clip.Name = "Fill"
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Position = UDim2.fromOffset(161, 72)
	clip.ZIndex = 4
	clip.Parent = holder
	Style.art("FillArt", hudArt.XpFill, UDim2.fromOffset(600, 46), 4).Parent = clip
	local currentPortrait = portrait(holder, 0)
	local nextPortrait = portrait(holder, 1)
	local formText = Style.hudText(holder, "Form", 330, 35, 300, 39, 4)
	formText.TextXAlignment = Enum.TextXAlignment.Left
	local levelText = Style.hudText(holder, "LevelText", 655, 35, 180, 39, 4)
	levelText.TextXAlignment = Enum.TextXAlignment.Right
	local label = Style.hudText(holder, "Level", 466, 94, 560, 48, 5)
	local bonusText = Style.hudText(holder, "Bonus", 331, 146, 140, 34, 4)
	local boost = Style.art("BoostIcon", UiConfig.Icons.XpBoost, UDim2.fromOffset(42, 42), 9)
	boost.AnchorPoint = Vector2.new(0.5, 0.5)
	boost.Position = UDim2.fromOffset(248, 145)
	boost.Parent = holder
	Style.hudText(holder, "Divider", 425, 145, 20, 34, 4).Text = "|"
	local nextText = Style.hudText(holder, "Next", 598, 146, 250, 34, 4) -- começa depois do "|"

	-- a teclinha mostra a tecla escolhida no Settings
	local function keyLabel(key: TextLabel)
		local function show()
			key.Text = Options.keyText("Rebirth")
		end
		Options.onChanged(show)
		show()
	end

	-- EVOLVE! / REBIRTH! embaixo do painel; a teclinha só onde há teclado
	local keyboard = UserInputService.KeyboardEnabled
	local actionHit, actionText = Style.artButton("Evolve", hudArt.Evolve, "", UDim2.fromOffset(412, 82), 52)
	actionHit.AnchorPoint = Vector2.new(0.5, 0.5)
	actionHit.Position = UDim2.fromOffset(455, 219)
	actionHit.Visible = false
	actionHit.Parent = holder
	-- celular: vira um ÍCONE pequeno colado embaixo do retrato do tornado (lado esquerdo do painel), com o nome
	-- embaixo e pulso quando disponível; área de toque >= UiConfig.MinTouch. PC: a barra larga de antes.
	local compact = UserInputService.TouchEnabled
	local actionSkin: Frame? = nil
	local actionPulse: Tween? = nil
	if compact then
		actionHit.Image = ""
		actionHit.AnchorPoint = Vector2.new(0.5, 0.5)
		local skin = Menu.block(actionHit, "orange", 0, 0, 10, 10, 18, true)
		skin.Size = UDim2.fromScale(1, 1)
		skin.ZIndex = 1
		actionSkin = skin
		local icon = Instance.new("ImageLabel")
		icon.Name = "ActionIcon"
		icon.BackgroundTransparency = 1
		icon.Image = UiConfig.Icons.RebirthArrows
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.fromScale(0.5, 0.06)
		icon.Size = UDim2.fromScale(0.62, 0.62)
		icon.ZIndex = 8
		icon.Parent = actionHit
		local pulse = Instance.new("UIScale")
		pulse.Parent = actionHit
		actionPulse = TweenService:Create(
			pulse,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.12 }
		)
		actionHit:GetPropertyChangedSignal("Visible"):Connect(function()
			if actionHit.Visible then
				(actionPulse :: Tween):Play()
			else
				(actionPulse :: Tween):Pause()
				pulse.Scale = 1
			end
		end)
	end
	local function fitAction()
		if compact then
			local size = math.max(84, (UiConfig.MinTouch + 2) / scale.Scale)
			actionHit.Size = UDim2.fromOffset(size, size)
			actionHit.Position = UDim2.fromOffset(78, 178 + size / 2 + 6)
			actionText.AnchorPoint = Vector2.new(0.5, 1)
			actionText.Position = UDim2.new(0.5, 0, 1, -2)
			actionText.Size = UDim2.new(1, 0, 0, 10 / scale.Scale)
			actionText.TextSize = 10 / scale.Scale
			return
		end
		-- botão nunca menor que 44 px de altura desenhada (cresce para baixo, o topo fica colado no painel)
		local f = math.max(1, (UiConfig.MinTouch + 2) / (82 * scale.Scale))
		actionHit.Size = UDim2.fromOffset(412 * f, 82 * f)
		actionHit.Position = UDim2.fromOffset(455, 178 + 41 * f)
	end
	scale:GetPropertyChangedSignal("Scale"):Connect(fitAction)
	fitAction()
	local arrows = Style.rebirthDecor(actionHit, 74)
	if keyboard and not compact then
		local cap = Style.art("KeyR", hudArt.KeyR, UDim2.fromOffset(54, 50), 7)
		cap.Position = UDim2.fromOffset(20, 13)
		cap.Parent = actionHit
		keyLabel(Style.hudText(cap, "Text", 27, 24, 54, 32, 3))
		actionText.Size = UDim2.new(1, 0, 1, -6)
	elseif not compact then
		actionText.Size = UDim2.new(1, 0, 1, -6)
	end

	-- SKIP EVOLVE (Robux): no céu entre as moedas (Scrap/Gears) e o retrato atual; só o retrato da próxima forma e o preço
	-- produto da faixa de preço do nível (MonetizationConfig.SkipTiers; o servidor confere a faixa paga)
	local skipProduct = nil
	local function pickSkip(level: number)
		local key = Prices.skipKey(MonetizationConfig.SkipTiers :: any, level)
		for _, product in ProductConfig do
			if product.Key == key then
				skipProduct = product
			end
		end
	end
	pickSkip((localPlayer:GetAttribute("TornadoLevel") :: number?) or 1)
	-- redondo, maior e com contorno preto (disco atrás, como os retratos: UIStroke não acompanha o UIScale do HUD)
	local SKIP = 140
	-- caixa própria (fora do painel): mesma escala do painel, encolhe se o vão entre moedas e retrato for menor
	local skipBox = Instance.new("Frame")
	skipBox.Name = "SkipEvolveBox"
	skipBox.BackgroundTransparency = 1
	skipBox.AnchorPoint = Vector2.new(0.5, 0) -- o UIScale encolhe em volta deste ponto (topo-centro)
	skipBox.Size = UDim2.fromOffset(SKIP + 12, SKIP + 18) -- disco + contorno + pílula que sai pela base
	skipBox.Parent = gui
	local skipScale = Instance.new("UIScale")
	skipScale.Parent = skipBox
	local skipTag: GuiObject? = nil -- criado mais abaixo
	local function placeSkip()
		local origin = gui.AbsolutePosition
		local panelScale = holder.AbsoluteSize.X / hud.W
		local right = holder.AbsolutePosition.X - UiConfig.Gap -- borda esquerda do retrato atual (x 0 do painel)
		local left, top = origin.X + 12, origin.Y + 12
		local objects = gui.Parent and gui.Parent:FindFirstChild("WindObjects")
		local wallet = objects and objects:FindFirstChild("Currencies") :: Frame?
		local want = panelScale * 1.5 -- 1.5x a escala do painel (pedido do usuário 10/12)
		local box = SKIP + 12
		if wallet then
			local besideLeft = wallet.AbsolutePosition.X + wallet.AbsoluteSize.X + UiConfig.Gap
			local besideK = (right - besideLeft) / box
			-- vão embaixo da carteira, acima do botão OBJECTS (celular curto: ao lado não sobra espaço)
			local belowTop = wallet.AbsolutePosition.Y + wallet.AbsoluteSize.Y + UiConfig.Gap
			local menus = gui.Parent and gui.Parent:FindFirstChild("MenuButtons")
			local floorY = math.huge
			if menus and menus:IsA("ScreenGui") then
				floorY = menus.AbsolutePosition.Y
					+ menus.AbsoluteSize.Y * 0.42
					- 48 * Style.hudScale(menus)
					- UiConfig.Gap
			end
			local belowK = math.min((right - left) / box, (floorY - belowTop) / (SKIP + 18))
			if belowK > besideK then
				top, besideK = belowTop, belowK
			else
				left = besideLeft
				top = wallet.AbsolutePosition.Y
			end
			want = math.min(want, besideK)
		else
			want = math.min(want, (right - left) / box)
		end
		local k = math.max(want, 0.1)
		local half = box * k / 2
		local x = math.clamp(left + (right - left) * 0.7, left + half, math.max(right - half, left + half))
		skipScale.Scale = k
		if skipTag then
			skipTag.Visible = k * 22 >= 12 -- sem espaço para ler o nome: fica o ícone e o preço
		end
		skipBox.Position = UDim2.fromOffset(x - origin.X, top + 30 * k - origin.Y)
	end
	holder:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeSkip)
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSkip)
	task.spawn(function() -- moedas são de outro script (WindClient): espera aparecerem e segue o tamanho delas
		local objects = localPlayer:WaitForChild("PlayerGui"):WaitForChild("WindObjects", 30)
		local wallet = objects and objects:WaitForChild("Currencies", 30) :: Frame?
		if wallet then
			wallet:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSkip)
			wallet:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeSkip)
		end
		placeSkip()
	end)
	placeSkip()
	local skipOutline = Instance.new("Frame")
	skipOutline.Name = "SkipOutline"
	skipOutline.AnchorPoint = Vector2.new(0.5, 0.5)
	skipOutline.Position = UDim2.fromOffset(6 + SKIP / 2, 6 + SKIP / 2)
	skipOutline.Size = UDim2.fromOffset(SKIP + 12, SKIP + 12)
	skipOutline.BackgroundColor3 = Color3.new(0, 0, 0)
	skipOutline.BorderSizePixel = 0
	skipOutline.ZIndex = 1 -- atrás do botão (a pintura do Menu.button fica em ZIndex baixo)
	skipOutline.Visible = false
	local outlineRound = Instance.new("UICorner")
	outlineRound.CornerRadius = UDim.new(0.5, 0)
	outlineRound.Parent = skipOutline
	skipOutline.Parent = skipBox
	local skipHit = Menu.button(skipBox, "purple", 6, 6, SKIP, SKIP, SKIP / 2, function()
		if skipProduct and skipProduct.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, skipProduct.ProductId)
		else
			InterfaceController.toast("COMING SOON")
		end
	end)
	skipHit.Name = "SkipEvolve"
	skipHit.ZIndex = 6
	skipHit.Visible = false
	local skipIcon = Instance.new("ImageLabel")
	skipIcon.Name = "NextForm"
	skipIcon.BackgroundTransparency = 1
	-- grande, centrado entre o SKIP EVOLVE e a pílula (a PNG tem ~8% de margem transparente)
	skipIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	skipIcon.Position = UDim2.new(0.5, 0, 0, 66)
	skipIcon.Size = UDim2.fromOffset(108, 108)
	skipIcon.ScaleType = Enum.ScaleType.Fit
	skipIcon.ZIndex = 8
	skipIcon.Parent = skipHit
	-- arco-íris com tornadinhos ao fundo (como o REVIVE & EVOLVE da tela de morte)
	local skipShine = Style.rainbow(skipHit)
	-- preço numa pílula escura com o ícone de Robux, saindo pela base do disco
	-- (texto 30: no celular, escala ~0.4, vira 12 px)
	local skipPill = Menu.block(skipHit, "dark", SKIP / 2 - 68, SKIP - 30, 136, 46, -1)
	skipPill.ZIndex = 8
	local skipPrice =
		Menu.label(skipPill, 68, 22, `{Style.Robux} {if skipProduct then skipProduct.PriceLabel else "SOON"}`, 30)
	skipPrice.ZIndex = 9
	-- SKIP EVOLVE em cima, encostado na borda de cima do disco
	local tag = Menu.label(skipHit, SKIP / 2, 4, "SKIP EVOLVE", 22, nil, Color3.fromRGB(255, 214, 74))
	tag.ZIndex = 9
	skipTag = tag
	placeSkip()
	-- animação: pulsa de leve, balança e o arco-íris corre (o UIScale do clique continua no botão)
	task.spawn(function()
		local t = 0
		while skipHit.Parent do
			t += task.wait(1 / 30)
			if skipHit.Visible then
				local beat = math.sin(t * 4)
				skipShine.Offset = Vector2.new(math.sin(t * 1.5) * 0.25, 0)
				skipIcon.Rotation = beat * 6
				skipIcon.Size = UDim2.fromOffset(108 + beat * 6, 108 + beat * 6)
				tag.Rotation = math.sin(t * 2) * 4
				skipOutline.Size = UDim2.fromOffset(SKIP + 12 + beat * 4, SKIP + 12 + beat * 4)
			end
		end
	end)
	-- só aparece depois de UiConfig.SkipEvolveAfter segundos na mesma forma (relógio zera ao trocar de forma)
	local skipForm, skipSince = 0, os.clock()
	local function updateSkip(level: number, rebirths: number, covered: boolean)
		local form = Tornado.form(cfg, level)
		if form ~= skipForm then
			skipForm, skipSince = form, os.clock()
		end
		pickSkip(level)
		if skipProduct then
			-- preço real do site (Price_<Key>, PriceService); sem ele, o texto da Config
			skipPrice.Text = `{Style.Robux} {Prices.label(
				ReplicatedStorage:GetAttribute(Prices.attr(skipProduct.Key)),
				skipProduct.PriceLabel
			)}`
		end
		local skipTo = Tornado.skipTarget(cfg, level, rebirths)
		local show = skipTo ~= nil and not covered and os.clock() - skipSince >= UiConfig.SkipEvolveAfter
		skipHit.Visible = show
		skipOutline.Visible = show
		if skipTo then
			skipIcon.Image = UiConfig.FormIcons[cfg.Forms[Tornado.form(cfg, skipTo)].Name] or ""
		end
	end

	local function short(n: number): string
		if n >= 1e6 then
			return string.format("%.1fM", n / 1e6)
		elseif n >= 1e3 then
			return string.format("%.1fK", n / 1e3)
		end
		return tostring(math.floor(n))
	end

	local function progress(): (number, number, number)
		return (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1,
			(localPlayer:GetAttribute("TornadoXp") :: number?) or 0,
			(localPlayer:GetAttribute("Rebirths") :: number?) or 0
	end

	-- Janela de confirmação do rebirth: o que ganha, o que fica e o que zera.
	local W, H = menu.W, menu.H
	local window = Style.art("RebirthWindow", hudArt.Window, UDim2.fromOffset(W, H), 20)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Visible = false
	Menu.exclusive(window)
	window.Active = true
	window.Parent = gui
	local fit = Instance.new("UIScale") -- celular curto: a janela encolhe para caber
	fit.Parent = window
	local titleArt = Style.art("TitleBar", hudArt.WindowTitle, UDim2.fromOffset(W - 88, 52), 21)
	titleArt.Position = UDim2.fromOffset(18, 17)
	titleArt.Parent = window
	local titleIcon = Style.art("Arrows", UiConfig.Icons.RebirthArrows, UDim2.fromOffset(68, 68), 23)
	titleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	titleIcon.Position = UDim2.new(0, 36, 0.5, -3)
	titleIcon.Parent = titleArt
	local title = Style.heavy("Title", "REBIRTH", 30)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(78, 0)
	title.Size = UDim2.new(1, -78, 1, -6)
	title.ZIndex = 22
	title.Parent = titleArt
	local closeHit, closeText = Style.artButton("Close", hudArt.WindowClose, "X", UDim2.fromOffset(52, 52), 30)
	closeHit.Position = UDim2.fromOffset(W - 70, 17)
	closeHit.ZIndex = 22
	closeText.ZIndex = 23
	closeHit.Parent = window
	-- seis linhas (ícone + texto); nova forma e Gears só aparecem quando o rebirth dá
	local specs = {
		{ Theme = "purple", Icon = UiConfig.Icons.RebirthArrows },
		{ Theme = "cyan", Icon = UiConfig.Icons.XpBoost },
		{ Theme = "red", Icon = UiConfig.HudArt.SkillIcon },
		{ Theme = "green", Icon = UiConfig.Icons.Star },
		{ Theme = "orange", Icon = "" },
		{ Theme = "gray", Icon = WindConfig.Art.GearIcon },
	}
	local rows: { { Frame: Frame, Text: TextLabel, Icon: ImageLabel } } = {}
	for i, spec in specs do
		local row = Style.block("Row" .. i, spec.Theme, UDim2.fromOffset(W - 40, 40), 21, 12)
		row.Parent = window
		local icon = Style.art("Icon", spec.Icon, UDim2.fromOffset(40, 40), 22)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 6, 0.5, -2)
		icon.Parent = row
		local text = Style.heavy("Text", "", 20)
		text.Size = UDim2.new(1, 0, 1, -5)
		text.ZIndex = 22
		text.Parent = row
		rows[i] = { Frame = row, Text = text, Icon = icon }
	end
	local reset = Style.heavy("Reset", "BACK TO LEVEL 1 - BONUSES STAY", 16)
	reset.TextColor3 = Color3.fromRGB(255, 228, 90)
	reset.Size = UDim2.fromOffset(W - 36, 24)
	reset.ZIndex = 21
	reset.Parent = window
	local confirmHit, confirmText = Style.artButton("Confirm", hudArt.Evolve, "REBIRTH!", UDim2.fromOffset(320, 62), 30)
	confirmHit.AnchorPoint = Vector2.new(0.5, 1)
	confirmHit.Position = UDim2.new(0.5, 0, 1, -16)
	confirmHit.ZIndex = 21
	confirmText.ZIndex = 23
	confirmText.Size = UDim2.new(1, 0, 1, -6)
	confirmHit.Parent = window
	Style.rebirthDecor(confirmHit, 58)
	if keyboard then
		local cap = Style.art("KeyR", hudArt.KeyR, UDim2.fromOffset(44, 42), 23)
		cap.Position = UDim2.fromOffset(16, 8)
		cap.Parent = confirmHit
		local letter = Style.hudText(cap, "Text", 22, 20, 44, 26, 3)
		letter.ZIndex = 24
		keyLabel(letter)
	end

	-- Gears que este rebirth vai dar (mesma conta do servidor, TornadoService.rebirth); XP segue subindo com a janela aberta
	local function gearsGain(): number
		local level, xp, rebirths = progress()
		return Wind.gearsForRebirth(WindConfig :: any, rebirths + 1, xp / Tornado.xpToNext(cfg, level))
	end
	-- Textos e altura da janela conforme as linhas que valem
	local function layout()
		local _, _, r = progress()
		local fromMax, toMax = Tornado.maxLevel(cfg, r), Tornado.maxLevel(cfg, r + 1)
		local unlocked: string? = nil
		for _, f in cfg.Forms do
			if f.From > fromMax and f.From <= toMax then
				unlocked = f.Name
			end
		end
		local gain = gearsGain()
		rows[1].Text.Text = `REBIRTHS {r} → {r + 1}`
		rows[2].Text.Text = `XP {Tornado.xpBonusText(cfg, r)}x → {Tornado.xpBonusText(cfg, r + 1)}x`
		rows[3].Text.Text = string.format(
			"DAMAGE %.1fx → %.1fx",
			1 + cfg.Rebirth.DamageBonus * r,
			1 + cfg.Rebirth.DamageBonus * (r + 1)
		)
		rows[4].Text.Text = `MAX LEVEL {fromMax} → {toMax}`
		rows[5].Text.Text = if unlocked then `NEW: {string.upper(unlocked)}!` else ""
		rows[5].Icon.Image = if unlocked then UiConfig.FormIcons[unlocked] or "" else ""
		-- a última linha avisa os OBJECTS no 1º rebirth que os abre; depois mostra os Gears
		local opensObjects = r + 1 == WindConfig.UnlockRebirths
		rows[6].Text.Text = if opensObjects then "NEW: OBJECTS!" else `GEARS +{gain}`
		rows[6].Icon.Image = if opensObjects then WindConfig.Art.Chest else WindConfig.Art.GearIcon
		rows[5].Frame.Visible = unlocked ~= nil
		rows[6].Frame.Visible = opensObjects or gain > 0
		local y = 86
		for _, row in rows do
			if row.Frame.Visible then
				row.Frame.Position = UDim2.fromOffset(20, y)
				y += 45
			end
		end
		reset.Position = UDim2.fromOffset(18, y + 2)
		local altura = y + 108
		local area = gui.AbsoluteSize
		fit.Scale = math.min(1, (area.X - 16) / W, (area.Y - 16) / altura)
		window.Size = UDim2.fromOffset(W, altura)
	end

	local function openWindow()
		local level, xp, rebirths = progress()
		if not Tornado.canRebirth(cfg, level, xp, rebirths) then
			return
		end
		layout()
		window.Visible = true
	end
	closeHit.Activated:Connect(function()
		window.Visible = false
	end)

	local asking = false
	local function ask(name: string)
		if asking then
			return
		end
		asking = true
		pcall(function()
			Remotes.func(name):InvokeServer()
		end)
		asking = false
	end
	confirmHit.Activated:Connect(function()
		window.Visible = false
		ask(Remotes.Names.Functions.Rebirth)
	end)

	-- Botão logo abaixo da barra: EVOLVE (sobe os níveis pagos) ou, no máximo, REBIRTH! (abre a janela). Tecla R.
	local function act()
		local level, xp, rebirths = progress()
		if Tornado.canEvolve(cfg, level, xp, rebirths) then
			ask(Remotes.Names.Functions.Evolve)
		elseif Tornado.canRebirth(cfg, level, xp, rebirths) then
			if window.Visible then
				window.Visible = false
				ask(Remotes.Names.Functions.Rebirth)
			else
				openWindow()
			end
		end
	end
	actionHit.Activated:Connect(act)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and Options.matches("Rebirth", input) then
			task.spawn(act)
		end
	end)

	local function refresh()
		local level, xp, rebirths = progress()
		local need = Tornado.xpToNext(cfg, level)
		local form = cfg.Forms[Tornado.form(cfg, level)].Name
		local ratio = math.clamp(xp / need, 0, 1)
		currentPortrait(form)
		-- direita: próxima forma colorida + nível; se ainda depende de rebirth, silhueta + quantos rebirths
		local upcoming = cfg.Forms[Tornado.form(cfg, level) + 1]
		local needed = if upcoming then Tornado.rebirthsFor(cfg, upcoming.From) else 0
		local locked = needed > rebirths
		nextPortrait(upcoming and upcoming.Name, locked)
		updateSkip(level, rebirths, window.Visible)
		nextText.TextSize = if locked then 30 else 34
		-- forma presa no próximo rebirth: diz em que nível o rebirth sai (meta clara nos níveis sem forma nova)
		local cap = Tornado.maxLevel(cfg, rebirths)
		nextText.Text = if not upcoming
			then "MAX FORM"
			elseif locked and needed == rebirths + 1 then (if level >= cap
				then "REBIRTH NOW!"
				else `REBIRTH LVL {cap}`)
			elseif locked then `NEED {needed} REBIRTHS`
			else `NEXT: LVL {upcoming.From}`
		label.Text = `XP {short(xp)}/{short(need)}`
		formText.Text = string.upper(form)
		levelText.Text = `LVL {level}`
		-- rebirths x buff de XP das orbs (atributo BuffXp do OrbService, some quando acaba)
		local buff = localPlayer:GetAttribute("BuffXp")
		local mult = Tornado.xpBonus(cfg, rebirths) * (if type(buff) == "number" and buff > 1 then buff else 1)
		-- selo "XP Nx" = rebirth x buff (o BoostIcon ao lado é o ícone do buff); a janela de REBIRTH mostra só o rebirth
		bonusText.Text = if mult >= 10
			then `XP {math.floor(mult + 0.5)}x`
			else `XP {(string.gsub(string.format("%.1f", mult), "%.0$", ""))}x`
		clip.Size = UDim2.fromOffset(600 * ratio, 46)
		local evolve = Tornado.canEvolve(cfg, level, xp, rebirths)
		local rebirth = Tornado.canRebirth(cfg, level, xp, rebirths)
		actionHit.Visible = (evolve or rebirth) and not window.Visible
		if compact then
			actionText.Text = if evolve then "EVOLVE" else "REBIRTH"
			if actionSkin then
				Menu.repaint(actionSkin, if evolve then "orange" else "purple", 18)
			end
		else
			actionText.Text = if evolve then "EVOLVE!" else "REBIRTH!"
			actionText.TextSize = if evolve then 52 else 46
		end
		arrows.Visible = not evolve and not compact
		if not rebirth then
			window.Visible = false
		end
		layout()
	end
	window:GetPropertyChangedSignal("Visible"):Connect(refresh)
	task.spawn(function() -- parado sem ganhar XP o refresh não roda: confere o relógio do SKIP sozinho
		while gui.Parent do
			task.wait(5)
			local level, _, rebirths = progress()
			updateSkip(level, rebirths, window.Visible)
		end
	end)
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("BuffXp"):Connect(refresh)

	local lastLevel = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	local loaded = localPlayer:GetAttribute("TornadoLevel") ~= nil -- o 1º valor (save carregando) não é subir de nível
	local showLevelUp = LevelUpScreen.new(gui)
	localPlayer:GetAttributeChangedSignal("TornadoXp"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		refresh()
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		if level > lastLevel and loaded then
			-- comemoração curta do nível novo (pulo da barra) + carta NEW LEVEL!
			label.TextSize = 58
			TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Back), { TextSize = 48 }):Play()
			showLevelUp(lastLevel, level, (localPlayer:GetAttribute("Rebirths") :: number?) or 0)
		end
		loaded = true
		lastLevel = level
	end)
	refresh()
end

function TornadoClient.init()
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	local function redraw()
		for _, v in visuals do
			if v.Level > 0 then
				resize(v, v.Level, v.Rebirths)
			end
		end
	end
	QualityTier.onChanged(redraw)
	local effects = Options.get().Effects
	Options.onChanged(function()
		if Options.get().Effects ~= effects then
			effects = Options.get().Effects
			redraw()
		end
	end)
	task.spawn(watchCity)
	RunService.RenderStepped:Connect(update)
	task.spawn(buildHud)
end

return TornadoClient
