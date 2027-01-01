--!strict
-- Visual do jogador-tornado (só cliente; o dano e o XP são do servidor, ver server/Match/TornadoService).
--   * Esconde o corpo de todos os jogadores e desenha um funil no lugar, do tamanho do nível
--     (raio e altura de Logic/Tornado) e da cor da forma (TornadoConfig.Forms).
--   * Põe o personagem no grupo de colisão "Tornado" e a cidade em "CityBuildings": o tornado atravessa
--     construções e destroços, mas pisa no chão (grupos registrados no servidor).
--   * Barra de XP do jogador local ("LV 12/15 · forma · XP/precisa") + botão EVOLVE / REBIRTH! (tecla R)
--     e a janela de confirmação do rebirth.

local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tornado = require(Shared.Logic.Tornado)
local Tutorial = require(Shared.Logic.Tutorial)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local ShopFxConfig = require(Shared.Config.ShopFxConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Wind = require(Shared.Logic.Wind)
local Prices = require(Shared.Logic.Prices)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Onboarding = require(Shared.Logic.Onboarding)
local OnboardingConfig = require(Shared.Config.OnboardingConfig)
local ElementFxConfig = require(Shared.Config.ElementFxConfig)
local Remotes = require(Shared.Remotes)

local UiConfig = require(Shared.Config.UiConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local hud = UiConfig.Hud
local hudArt = UiConfig.HudArt
local menu = UiConfig.RebirthMenu

local Style = require(script.Parent.Parent.Ui.Style)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local HudFx = require(script.Parent.Parent.Ui.HudFx)
local ProgressBar = require(script.Parent.Parent.Ui.ProgressBar)
local PackBanner = require(script.Parent.Parent.Ui.PackBanner)
local PassModal = require(script.Parent.Parent.Ui.PassModal)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Menu = require(script.Parent.Parent.Ui.Menu)
local NativeText = require(script.Parent.Parent.Ui.NativeText)
local Feedback = require(script.Parent.Parent.Feedback)
local QualityTier = require(script.Parent.QualityTier)
local LevelUpFx = require(script.Parent.LevelUpFx)
local LevelUpFxConfig = require(Shared.Config.LevelUpFxConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local LevelUpScreen = require(script.Parent.LevelUpScreen)
local EvolveSwitch = require(script.Parent.EvolveSwitch)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local Options = require(script.Parent.Parent.Options)

local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local DashLook = require(Shared.Config.WindBurstLookConfig).DustDash
local TornadoVfx = require(script.Parent.TornadoVfx)
local GroundFx = require(script.Parent.GroundFx)
local KillFx = require(script.Parent.KillFx)
local KillFxConfig = require(Shared.Config.KillFxConfig)
local Kit = require(script.Parent.ObjectFxKit)
local VisualModels = require(script.Parent.VisualModels)
local RebirthGuide = require(script.Parent.RebirthGuide)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local ViewCone = require(Shared.Logic.ViewCone)
local TornadoSkinConfig = require(Shared.Config.TornadoSkinConfig)
local Tornadoes = require(Shared.Tornadoes)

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
	RequestedVariant: string?,
	SkinAssetRevision: number?,
	ModelScalePerHeight: number?,
	ModelWidthPerHeight: number, -- largura / altura do modelo sem skin (aura do rebirth)
	Wide: number, -- esticamento horizontal da forma (TornadoConfig.Shape)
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
	EvolveChange: number, -- segundos de contração (depois cresce)
	EvolveFx: LevelUpFx.Fx?, -- só durante a contração
	EvolveRatio: number, -- altura antiga / nova
	EvolveBig: boolean, -- virou outra forma
	Fast: boolean, -- tem o passe FAST EVOLVE
	Loading: boolean, -- save ainda não chegou: o 1º nível não é subida
	Orbits: { Orbit },
	Dust: ParticleEmitter,
	Debris: ParticleEmitter,
	Cloud: ParticleEmitter,
	CloudAt: Attachment,
	Angle: number,
	DashLean: Vector3,
	Away: number, -- quadros seguidos fora da tela (tornado dos outros no celular)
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
		EvolveChange = 0,
		EvolveFx = nil,
		EvolveRatio = 1,
		EvolveBig = false,
		Fast = false,
		Loading = true,
		Orbits = orbits,
		Dust = dust,
		Debris = debris,
		Cloud = cloud,
		CloudAt = cloudAt,
		-- fwjelaa-ignore: paid-random-no-policy (sorteio só visual; a compra aqui é o SKIP LVL, sem sorteio)
		Angle = math.random() * math.pi * 2,
		DashLean = Vector3.zero,
		Away = 0,
		Level = 0,
		Form = cfg.Forms[1],
		Radius = 0,
		ModelWidthPerHeight = 1,
		Wide = 1,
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

local function formModel(form: Tornado.Form, skin: unknown): Model?
	local variant = TornadoSkins.modelName(TornadoSkinConfig, form.Name, skin)
	return (if variant then VisualModels.cloneSkin(variant) else nil) or VisualModels.clone((form.Name:gsub(" ", "_")))
end

-- Baixa a próxima forma antes da hora: sem isto o corpo some por um instante bem na transformação.
local function preloadNext(level: number, skin: unknown)
	local form = cfg.Forms[Tornado.form(cfg, level) + 1]
	local model = if form then formModel(form, skin) else nil
	if model then
		task.spawn(function()
			ContentProvider:PreloadAsync({ model })
			model:Destroy()
		end)
	end
end

-- O Roblox só prepara o desenho de uma malha que está no mundo: durante a contração a forma nova espera sob o chão.
local function warmForm(v: Visual, form: Tornado.Form, level: number, skin: unknown, seconds: number)
	local model = formModel(form, skin)
	if model then
		local height = Tornado.radius(cfg, level) * form.Height
		model:ScaleTo(height * (VisualModels.tornadoSizing(model, (form.Name:gsub(" ", "_")))))
		model:PivotTo(CFrame.new(v.Root.Position - Vector3.yAxis * height * 1.2))
		model.Name = "NextForm"
		model.Parent = v.Root
		task.delay(seconds, model.Destroy, model)
	end
end

-- Tamanho, cor e quantidade de partículas: só quando o nível muda (não a cada frame).
local function resize(v: Visual, level: number, rebirths: number, skin: unknown)
	local form = cfg.Forms[Tornado.form(cfg, level)]
	local variant = TornadoSkins.modelName(TornadoSkinConfig, form.Name, skin)
	local revision = if variant then VisualModels.skinRevision() else nil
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
	if form ~= v.Form or v.Model == nil or variant ~= v.RequestedVariant or revision ~= v.SkinAssetRevision then
		v.RequestedVariant = variant
		v.SkinAssetRevision = revision
		if v.Own then
			preloadNext(level, skin)
		end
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
		local baseModel = (form.Name:gsub(" ", "_"))
		local activeVariant = variant
		local dressed = if variant then VisualModels.cloneSkin(variant) else nil
		if not dressed then
			activeVariant = TornadoSkins.fallbackModelName(TornadoSkinConfig, form.Name, skin)
			dressed = if activeVariant then VisualModels.cloneSkin(activeVariant) else nil
		end
		v.Model = dressed or VisualModels.clone(baseModel)
		v.ModelScalePerHeight = nil
		if v.Model then
			v.ModelScalePerHeight, v.ModelWidthPerHeight = VisualModels.tornadoSizing(v.Model, baseModel)
			local wide = VisualModels.formWidth(baseModel, form.Shape and (form.Shape:gsub(" ", "_")))
			v.ModelWidthPerHeight *= wide
			v.Wide = wide
			v.Model.Parent = v.Root
			local baseSpin = SpinModelConfig.Models[baseModel]
			if baseSpin then
				local spin = if dressed and activeVariant
					then VisualModels.spinForSkin(activeVariant, dressed, baseSpin)
					else baseSpin
				local attachments = if dressed and activeVariant
					then VisualModels.skinAttachments(activeVariant, dressed)
					else nil
				v.Vfx = TornadoVfx.new(v.Root, spin, v.Own, attachments)
				v.Vfx.Wide = wide
				v.Ground = GroundFx.new(v.Root, baseModel, spin, v.Own)
			end
			VisualModels.stretch(v.Model, wide) -- depois do skinAttachments, que lê o modelo original
		end
	end
	v.Level, v.Form, v.Radius = level, form, r
	local h = r * form.Height
	if v.Model and v.ModelScalePerHeight then
		v.Model:ScaleTo(h * v.ModelScalePerHeight)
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
			GroundFx.resize(v.Ground, v.Model:GetScale() * v.Wide, quality * (if v.Own then 1 else OTHERS))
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
			topRadius = h * v.ModelWidthPerHeight / 2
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

-- Clarão que some sozinho no próprio modelo: estouro (branco, apaga) ou contração (cor da forma, acende).
local function flash(v: Visual, color: Color3, from: number, to: number, seconds: number)
	local model = v.Model
	if model == nil or v.CameraClose then
		return
	end
	local light = Instance.new("Highlight")
	light.FillColor = color
	light.FillTransparency = from
	light.OutlineTransparency = 1
	light.DepthMode = Enum.HighlightDepthMode.Occluded
	light.Parent = model
	local tween = TweenService:Create(light, TweenInfo.new(seconds), { FillTransparency = to })
	tween.Completed:Once(function()
		light:Destroy()
	end)
	tween:Play()
end

-- Escala momentânea do modelo (1 = tamanho do nível); as peças seguem pelo Unit do TornadoVfx.
local function setPulse(v: Visual, k: number)
	if v.Model and v.ModelScalePerHeight then
		v.Model:ScaleTo(v.Radius * v.Form.Height * v.ModelScalePerHeight * k)
		if v.Vfx then
			v.Vfx.Unit = v.Model:GetScale()
		end
	end
end

local function stopEvolve(v: Visual)
	v.EvolveAge, v.EvolveSeconds = 0, 0
	if v.EvolveFx then
		LevelUpFx.cancel(v.EvolveFx)
		v.EvolveFx = nil
	end
	setPulse(v, 1)
end

-- Anima? O tornado dos outros longe da câmera troca de tamanho sem animar.
local function evolveVisible(v: Visual): boolean
	return v.Own or v.Vfx == nil or v.Vfx.Enabled
end

-- Subiu de nível: contrai, brilha e puxa vento e partículas (o tamanho novo só aparece em EvolveChange).
local function startEvolve(v: Visual, level: number, skin: unknown)
	local form = cfg.Forms[Tornado.form(cfg, level)]
	v.EvolveBig = form ~= v.Form
	v.EvolveChange = Tornado.evolveSeconds(cfg, v.Level, level, v.Fast) * evolveFx.ChangeAt
	v.EvolveAge, v.EvolveSeconds = 0, v.EvolveChange + LevelUpFxConfig.Grow
	if v.Own then
		localPlayer:SetAttribute("EvolveUntil", os.clock() + v.EvolveSeconds) -- o AUTO SKILL espera (PvpClient)
	end
	gust(v, true, v.EvolveChange)
	if v.Own and v.EvolveBig then
		warmForm(v, form, level, skin, v.EvolveSeconds)
	end
	local color = if v.Fast then evolveFx.Fast.Glow else LevelUpFxConfig.Forms[form.Name].Color
	flash(v, Color3.fromRGB(color[1], color[2], color[3]), 1, LevelUpFxConfig.Glow, v.EvolveChange)
	v.EvolveFx = LevelUpFx.start(
		v.Root,
		v.Own,
		form.Name,
		v.Radius,
		v.Radius * v.Form.Height,
		v.EvolveChange,
		v.EvolveBig,
		not v.CameraClose and evolveVisible(v)
	)
end

-- Fim da contração: tamanho (e forma) novos com o estouro. Níveis ganhos durante a contração entram juntos aqui.
local function growEvolve(v: Visual, level: number, rebirths: number, skin: unknown)
	local before = v.Radius * v.Form.Height
	v.EvolveBig = Tornado.form(cfg, level) ~= Tornado.form(cfg, v.Level)
	resize(v, level, rebirths, skin)
	local height = v.Radius * v.Form.Height
	v.EvolveRatio = before / height
	flash(v, Color3.new(1, 1, 1), 0.2, 1, if v.EvolveBig then evolveFx.Flash else LevelUpFxConfig.Flash)
	if v.EvolveBig then
		gust(v, false, wind.Seconds)
	end
	if v.EvolveFx then
		LevelUpFx.burst(v.EvolveFx, v.Radius, height, level, v.Form, v.EvolveBig)
		v.EvolveFx = nil
	end
end

-- Nível mudou: subir anima (um efeito por vez: nível que chega durante o crescimento espera a vez); rebirth dá o
-- clarão; o resto (morte, save carregando) troca na hora.
local function updateLevel(v: Visual, level: number, rebirths: number, dt: number, skin: unknown)
	-- tela NEW TORNADO aberta: fica no modelo antigo; a troca anima quando ela fechar (LevelUpScreen)
	if v.Own and v.Level > 0 and localPlayer:GetAttribute("LevelUpHold") == true then
		return
	end
	if v.EvolveSeconds > 0 then
		v.EvolveAge += dt
		local undone = level < v.Level or rebirths ~= v.Rebirths or (v.EvolveFx ~= nil and level == v.Level)
		if not undone and v.EvolveFx and v.EvolveAge >= v.EvolveChange then
			v.EvolveAge = v.EvolveChange
			growEvolve(v, level, rebirths, skin)
		elseif undone or v.EvolveAge >= v.EvolveSeconds then
			stopEvolve(v)
		end
	end
	if level == v.Level and rebirths == v.Rebirths then
		local variant = TornadoSkins.modelName(TornadoSkinConfig, v.Form.Name, skin)
		local revision = if variant then VisualModels.skinRevision() else nil
		if variant ~= v.RequestedVariant or revision ~= v.SkinAssetRevision then
			resize(v, level, rebirths, skin)
		end
	elseif v.EvolveSeconds == 0 then
		if v.Level > 0 and level > v.Level and rebirths == v.Rebirths and not v.Loading then
			startEvolve(v, level, skin)
		else
			local reborn = v.Rebirths >= 0 and rebirths > v.Rebirths and not v.Loading
			resize(v, level, rebirths, skin)
			if reborn then
				flash(v, Color3.new(1, 1, 1), 0.2, 1, evolveFx.Flash)
				gust(v, false, wind.Seconds)
			end
		end
	end
	if v.EvolveSeconds > 0 and evolveVisible(v) and not GuiService.ReducedMotionEnabled then
		local strength = if v.EvolveBig then LevelUpFxConfig.Form else LevelUpFxConfig.Level
		setPulse(
			v,
			LevelUp.pulse(
				v.EvolveAge,
				v.EvolveChange,
				LevelUpFxConfig.Grow,
				strength.Squeeze,
				v.EvolveRatio,
				strength.Overshoot
			)
		)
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
			-- A câmera nativa (Zoom) para em tudo que tem CanCollide, sem olhar o grupo do tornado: ela pulava nos prédios.
			-- Nada colide com construção; cliques e raios seguem pelo CanQuery. O chão continua segurando a câmera.
			d.CanCollide = false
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
		local root = Tornadoes.root(player)
		if player.Parent == nil then
			v.Root:Destroy()
			visuals[player] = nil
			continue
		end
		if root == nil or player:GetAttribute("Hp") == 0 then -- derrotado: o corpo virou os pedaços do KillFx
			v.Root.Parent = nil
			continue
		end
		v.Root.Parent = container()
		local saved = player:GetAttribute("TornadoLevel") :: number?
		local level = saved or 1
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		v.Fast = player:GetAttribute("FastEvolve") == true
		updateLevel(v, level, rebirths, dt, player:GetAttribute(TornadoSkinConfig.Attribute))
		v.Loading = saved == nil
		-- meia largura desenhada (formas gordas passam do raio do jogo); o PullFx lê para não ficar miúdo
		player:SetAttribute("TornadoHalfWidth", v.Radius * v.Form.Height * (v.ModelWidthPerHeight or 0) / 2)
		local r, form = v.Radius, v.Form
		local h = r * form.Height
		local bend = r * form.Bend
		local spin = if v.EvolveSeconds > 0 then evolveFx.SpinBoost else 1
		v.Angle = (v.Angle + dt * form.Spin * spin * math.pi * 2) % (math.pi * 4) -- duas voltas: as peças usam múltiplos de 0.5
		v.Root.CFrame = CFrame.new(root.Position - Vector3.new(0, TornadoConfig.RootToGround, 0))
		-- fora da tela anda de vez em quando: parar de todo deixaria um tornado fantasma no lugar antigo
		local eye = Workspace.CurrentCamera
		local reach = h + r * form.Height * (v.ModelWidthPerHeight or 0)
		local away = not v.Own
			and eye ~= nil
			and QualityTier.current().Name == "Low"
			and ViewCone.hides(eye, v.Root.Position + Vector3.new(0, h / 2, 0), reach)
		v.Away = if away then v.Away + 1 else 0
		if v.Model and v.Away % SpinModelConfig.AwayEvery == 0 then
			local velocity = root.AssemblyLinearVelocity
			local base = v.Root.CFrame
			if form.Name == "Dust Devil" and not GuiService.ReducedMotionEnabled then
				local along = Vector3.new(velocity.X, 0, velocity.Z)
				local dash = player:GetAttribute("SkillSpeed") ~= nil and along.Magnitude > 1
				local target = if dash then along.Unit else Vector3.zero
				v.DashLean = v.DashLean:Lerp(target, 1 - math.exp(-dt / DashLook.LeanSeconds))
				local lean = v.DashLean
				local strength = lean.Magnitude
				if strength > 0.001 then
					base *= CFrame.fromAxisAngle(
						Vector3.new(lean.Z, 0, -lean.X) / strength,
						math.rad(DashLook.LeanDegrees) * strength
					)
				end
			else
				v.DashLean = Vector3.zero
			end
			if v.Vfx then
				local speed = velocity / math.max(Tornado.walkSpeed(cfg, level, rebirths), 1)
				TornadoVfx.update(v.Vfx, v.Model, base, v.Angle, dt, speed.X, speed.Z, v.CameraClose)
				if v.Ground then
					GroundFx.update(
						v.Ground,
						v.Root.CFrame,
						dt,
						speed.X,
						speed.Z,
						v.CameraClose,
						Tornadoes.character(player)
					)
				end
			else
				v.Model:PivotTo(base * CFrame.Angles(0, v.Angle, 0))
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

-- Derrubou alguém: engole o tornado dele (KillFx), incha um instante e brilha na cor de quem foi engolido.
local function onKill(_: any, _: any, killerId: any, victimId: any)
	if type(killerId) ~= "number" or type(victimId) ~= "number" or GuiService.ReducedMotionEnabled then
		return
	end
	local killer, victim = Tornadoes.fromId(killerId), Tornadoes.fromId(victimId)
	local by, dead = killer and visuals[killer], victim and visuals[victim]
	local camera = Workspace.CurrentCamera
	if not (by and dead and dead.Model and camera) then
		return
	end
	if (camera.CFrame.Position - dead.Root.Position).Magnitude > KillFxConfig.MaxDistance then
		return
	end
	local rgb = LevelUpFxConfig.Forms[dead.Form.Name].Color
	local color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	local function foot(): Vector3
		return by.Root.Position
	end
	KillFx.swallow(container(), dead.Model:Clone(), foot, by.Radius, color, function()
		if by.Root.Parent == nil then
			return -- saiu ou foi derrubado no meio
		end
		flash(by, color, KillFxConfig.Glow, 1, KillFxConfig.PulseSeconds)
		Kit.ring(container(), foot() + Vector3.new(0, 0.3, 0), by.Radius * 2.4, KillFxConfig.PulseSeconds, color)
		Kit.run(KillFxConfig.PulseSeconds, function(age)
			if by.EvolveSeconds == 0 then -- subindo de nível: a animação dele manda no tamanho
				setPulse(by, 1 + KillFxConfig.Pulse * math.sin(age / KillFxConfig.PulseSeconds * math.pi))
			end
		end, function()
			if by.EvolveSeconds == 0 then
				setPulse(by, 1)
			end
		end)
	end)
end

-- ===== barra de XP =====

-- Círculo do tornado atual (esquerda) e da próxima forma (direita); medidas do mockup.
-- celular: painel de XP mais fino (menos alto, mesma largura); PC igual ao mockup
local THIN = UserInputService.TouchEnabled
local PANEL_H = if THIN then 152 else hud.H
local PORTRAIT = if THIN then 152 else 188
local E = if THIN then 0 else hud.PcXpExtra -- PC: painel mais largo (só na horizontal; a altura não muda)
local XW = if THIN then hud.TouchW else hud.W + E

local function portrait(parent: Frame, side: number)
	local dia = PORTRAIT
	local k = dia / 188
	local ring = Hud.block(
		parent,
		if side == 0 then "CurrentRing" else "NextRing",
		if side == 0 then "current" else "future",
		if side == 0 then 0 else XW - dia,
		if THIN then 0 else 10,
		dia,
		dia,
		-1,
		6
	)
	local inner = Menu.frame(ring, 19 * k, 17 * k, dia - 38 * k, dia - 38 * k)
	inner.Name = "Inner"
	inner.ZIndex = 6
	local tint = Hud.paint(inner, if side == 0 then "storm" else "water", -1, 6, true)
	local face = tint.Parent :: Frame
	if side == 0 then
		-- Moldura clara, fundo calmo: contraste atrás do render sem competir com ele.
		tint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("4C8BBC")),
			ColorSequenceKeypoint.new(0.44, Color3.fromHex("376994")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("101B3C")),
		})
		local rim = Instance.new("UIStroke")
		rim.Color = Color3.fromHex("AFEAFF")
		rim.Thickness = 3 * k
		rim.Transparency = 0.28
		rim.Parent = face
	end
	local view = Instance.new("ImageLabel") -- ícone da forma (render do modelo do jogo)
	view.Name = if side == 0 then "CurrentForm" else "NextForm"
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.fromScale(0.5, 0.5)
	local renderSize = (if side == 0 then 178 else 166) * k
	view.Size = UDim2.fromOffset(renderSize, renderSize)
	view.BackgroundTransparency = 1
	view.ScaleType = Enum.ScaleType.Fit
	view.ZIndex = 7
	view.Parent = ring
	local displayed: string? = nil
	local normal = tint.Color
	local gold = ColorSequence.new(Color3.fromRGB(255, 232, 120), Color3.fromRGB(214, 122, 0))
	-- prize = ícone do prêmio no lugar da forma (rebirth no fim desta barra): medalha dourada
	return function(name: string?, silhouette: boolean?, prize: string?)
		tint.Color = if prize then gold else normal
		if prize then
			ring.Visible = true
			view.ImageColor3 = Color3.new(1, 1, 1)
			face.BackgroundColor3 = Color3.new(1, 1, 1)
			if displayed ~= prize then
				displayed = prize
				view.Image = prize
				if not GuiService.ReducedMotionEnabled then
					Motion.pop(view)
				end
			end
			return
		end
		view.ImageColor3 = if silhouette then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
		face.BackgroundColor3 = if silhouette then Style.rgb(hud.Ring.Locked) else Color3.new(1, 1, 1)
		ring.Visible = name ~= nil
		if not name or displayed == name then
			return
		end
		if displayed and not GuiService.ReducedMotionEnabled then
			Motion.pop(view)
		end
		displayed = name
		view.Image = UiConfig.FormIcons[name] or ""
	end
end
local function buildHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TornadoHud"
	gui.ClipToDeviceSafeArea = false -- celular: a barra sobe até a borda da tela
	gui.DisplayOrder = 1 -- a janela do rebirth fica por cima da vida e da skill
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local holder = Instance.new("Frame")
	holder.Name = "XpBar"
	Motion.rebirth(holder, localPlayer)
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Size = UDim2.fromOffset(XW, PANEL_H)
	holder.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local uncut = 1 -- escala antiga / nova do painel (o piso de texto pode segurar o corte)
	local function fitBar()
		-- menor que o mockup (celular até hud.MinScale)
		local full = Style.hudScale(gui)
		if gui.AbsoluteSize.X < gui.AbsoluteSize.Y then
			local tall = gui.AbsoluteSize.X * UiConfig.LowPoly.PortraitXp / XW
			scale.Scale = Style.hud(tall, hud.TouchMinScale)
			uncut = tall / scale.Scale
			holder.Position = UDim2.new(0.5, 0, 0, UiConfig.LowPoly.PortraitTop)
			return
		end
		local wanted = math.min(full * (if THIN then hud.XpScale else hud.PcXpScale), gui.AbsoluteSize.X * 0.49 / XW)
		-- SEMPRE em cima, na faixa da barra do Roblox (pedido do usuário: no meio da tela ocupa demais).
		-- Centro da tela inteira; tela estreita: encolhe até caber entre os botões do Roblox (piso TopMinScale,
		-- texto ainda legível) e, se nem assim couber, anda para a direita dos botões.
		local free = GuiService.TopbarInset
		local left = gui.AbsolutePosition.X
		local screenCenter = (Workspace.CurrentCamera :: Camera).ViewportSize.X / 2
		if THIN then -- celular: meio do aparelho, não da área segura (o recorte da câmera pode ser só de um lado)
			local screen = GuiService:GetInsetArea(Enum.ScreenInsets.None)
			screenCenter = (screen.Min.X + screen.Max.X) / 2
		end
		local gap = if THIN then UiConfig.Gap / 2 else UiConfig.Gap
		local room = math.min(screenCenter - free.Min.X, free.Max.X - screenCenter) - gap
		local s = if free.Width > 0
			then math.clamp(room / (XW / 2), math.min(hud.TopMinScale, wanted), wanted)
			else wanted
		local half = XW / 2 * s + gap
		local x = if free.Width > 0
			then math.min(left + gui.AbsoluteSize.X - half, math.max(screenCenter, free.Min.X + half))
			else screenCenter
		local old = s
		s = Style.hud(s, if THIN then hud.TouchMinScale else hud.TopMinScale)
		uncut = old / s
		scale.Scale = s
		local top = hud.Top * s - UiConfig.TopbarInset
		if THIN then -- celular: o mais alto possível, também na sobra acima da faixa do Roblox
			local edge = GuiService:GetInsetArea(Enum.ScreenInsets.None).Min.Y - gui.AbsolutePosition.Y
			top = math.min(top, edge + hud.TouchEdge)
		end
		holder.Position = UDim2.fromOffset(x - left, top)
	end
	Style.onResize(gui, fitBar)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitBar)
	fitBar()
	-- barra única (26/12): só a barra entre os dois medalhões, sem painel; embaixo, forma, nível/teto e bônus de XP
	local barH = if THIN then 72 else 92
	local barX = PORTRAIT - barH * 0.64 -- as pontas da barra ficam escondidas atrás dos medalhões
	local barY = if THIN then 30 else 50
	local rim = Menu.frame(holder, barX - 6, barY - 6, XW - barX * 2 + 12, barH + 12) -- aro dourado do rebirth
	rim.Name = "RebirthRim"
	rim.BackgroundColor3 = Color3.fromRGB(255, 216, 74)
	rim.BackgroundTransparency = 0
	rim.ZIndex = 2
	rim.Visible = false
	local rimRound = Instance.new("UICorner")
	rimRound.CornerRadius = UDim.new(1, 0)
	rimRound.Parent = rim
	local xpBar = ProgressBar.new(holder, barX, barY, XW - barX * 2, barH, ProgressBar.color("Xp"), 3)
	xpBar.Root.Name = "XpMeter" -- o tutorial pulsa aqui no 1º XP
	local shownRatio = 0
	local barColor = Instance.new("Color3Value") -- amarela; passa para verde quando dá para EVOLVE/REBIRTH
	barColor.Value = ProgressBar.color("Xp")
	barColor.Changed:Connect(function(color)
		xpBar.Set(shownRatio, nil, color)
	end)
	local barGoal = barColor.Value
	local function tintBar(goal: Color3)
		if goal ~= barGoal then
			barGoal = goal
			TweenService:Create(barColor, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Value = goal }):Play()
		end
	end
	local currentPortrait = portrait(holder, 0)
	local nextPortrait = portrait(holder, 1)
	-- contorno sempre com junta redonda: junta reta cria pontas nas letras (pedido do usuário)
	local function smooth(text: TextLabel)
		local outline = text:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.LineJoinMode = Enum.LineJoinMode.Round
		end
	end
	local label =
		Hud.caption(holder, "Level", "", XW / 2, barY + barH / 2, XW - PORTRAIT * 2 - 40, if THIN then 42 else 50, 5)
	smooth(label)
	local info = Menu.frame(holder, PORTRAIT, if THIN then 106 else 148, XW - PORTRAIT * 2, 46)
	info.Name = "Info"
	info.ZIndex = 9
	local infoRow = Instance.new("UIListLayout")
	infoRow.FillDirection = Enum.FillDirection.Horizontal
	infoRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	infoRow.VerticalAlignment = Enum.VerticalAlignment.Center
	infoRow.SortOrder = Enum.SortOrder.LayoutOrder
	infoRow.Padding = UDim.new(0, if THIN then 14 else 20)
	infoRow.Parent = info
	local function infoText(name: string, order: number, color: Color3): TextLabel
		local size = if THIN then 30 else 40
		local text = Style.hudText(info, name, 0, 0, 0, size, 4)
		text.LayoutOrder = order
		text.TextColor3 = color
		text.TextWrapped = false
		text.AutomaticSize = Enum.AutomaticSize.X
		smooth(text)
		return text
	end
	local formText = infoText("Form", 1, Color3.new(1, 1, 1))
	local levelText = infoText("LevelText", 2, Color3.fromRGB(255, 210, 46))
	local bonusText = infoText("Bonus", 3, Color3.fromRGB(107, 240, 74))

	-- a teclinha mostra a tecla escolhida no Settings
	local function keyLabel(key: TextLabel)
		local function show()
			key.Text = Options.keyText("Rebirth")
		end
		Options.onChanged(show)
		show()
	end

	-- EVOLVE! / REBIRTH! embaixo do painel; a teclinha só onde há teclado ou controle
	local keyboard = UserInputService.KeyboardEnabled or UserInputService.GamepadEnabled
	local compact = UserInputService.TouchEnabled
	-- mesmo verde da barra de XP cheia, no PC e no celular
	local actionHit, actionText = Style.artButton("Evolve", "", "", UDim2.fromOffset(412, 82), 52)
	actionHit.AnchorPoint = Vector2.new(0.5, 0.5)
	actionHit.Position = UDim2.fromOffset(455, 219)
	actionHit.Visible = false
	actionHit.Parent = holder
	-- celular: vira um ÍCONE pequeno colado embaixo do retrato do tornado (lado esquerdo do painel), com o nome
	-- embaixo; área de toque >= UiConfig.MinTouch. PC: a barra larga de antes.
	Hud.paint(actionHit, "ready", 18, 5)
	local actionIcon: ImageLabel? = nil -- setas de rebirth: só no REBIRTH, nunca no EVOLVE
	if compact then
		local icon = Instance.new("ImageLabel")
		actionIcon = icon
		icon.Name = "ActionIcon"
		icon.BackgroundTransparency = 1
		icon.Image = UiConfig.Icons.Rebirth
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.06 + 0.62 / 2)
		icon.Size = UDim2.fromScale(0.62, 0.62)
		icon.ZIndex = 8
		icon.Parent = actionHit
	end
	local touchPad: TextButton? = nil -- área de toque invisível (>= MinTouch) em volta do botão achatado
	local function fitPad(width: number, height: number)
		if not touchPad then
			touchPad = Instance.new("TextButton")
			touchPad.Name = "TouchPad"
			touchPad.Text = ""
			touchPad.BackgroundTransparency = 1
			touchPad.AnchorPoint = Vector2.new(0.5, 0.5)
			touchPad.Position = UDim2.fromScale(0.5, 0.5)
			touchPad.ZIndex = 20
			touchPad.Parent = actionHit
		end
		touchPad.Size = UDim2.fromOffset(width, math.max(height, (UiConfig.MinTouch + 2) / scale.Scale))
	end
	local function fitAction()
		if compact then
			-- cresce junto com a barra; ícone à esquerda, nome à direita
			local width, height = hud.EvolveTouch.W, hud.EvolveTouch.H
			fitPad(width, height)
			actionHit.Size = UDim2.fromOffset(width, height)
			actionHit.Position = if gui.AbsoluteSize.X < gui.AbsoluteSize.Y
				then UDim2.fromOffset(XW - width / 2, PANEL_H + height / 2 + 35)
				else UDim2.fromOffset(XW / 2, PANEL_H + height / 2 + 14)
			local icon = actionIcon
			if icon then
				icon.Size = UDim2.fromOffset(height * 0.7, height * 0.7)
				icon.Position = UDim2.fromOffset(height * 0.6, height / 2)
			end
			actionText.AnchorPoint = Vector2.new(1, 0.5)
			actionText.Position = UDim2.new(1, -height * 0.12, 0.5, 0)
			actionText.Size = UDim2.fromOffset(width - height * 1.2, height * 0.5)
			actionText.TextScaled = true
			if icon and not icon.Visible then -- EVOLVE: só o nome, no meio
				actionText.AnchorPoint = Vector2.new(0.5, 0.5)
				actionText.Position = UDim2.fromScale(0.5, 0.5)
			end
			return
		end
		-- botão nunca menor que 44 px de altura desenhada (cresce para baixo, o topo fica colado no painel)
		-- PC: botão menor (hud.EvolveK da arte de 412x82), para não poluir o topo
		local k = hud.EvolveK
		local f = math.max(1, (UiConfig.MinTouch + 2) / (82 * k * scale.Scale))
		-- altura = teclinha R + 2 x margem: a R fica com o mesmo respiro à esquerda, em cima e embaixo (largura igual);
		-- a área de toque (TouchPad invisível) continua >= MinTouch
		local key = hud.PcEvolveKey
		local height = (50 * key.Scale + 2 * key.Margin) * hud.EvolveGrow
		local width = 412 * k * f * key.Wide * hud.EvolveGrow
		fitPad(width, height)
		actionHit.Size = UDim2.fromOffset(width, height)
		actionHit.Position = UDim2.fromOffset(XW / 2, PANEL_H + 13 + height / 2)
		actionText.TextSize = math.floor(height * 0.68)
	end
	scale:GetPropertyChangedSignal("Scale"):Connect(fitAction)
	fitAction()
	if not compact then -- pelo centro: a batida do texto cresce para os dois lados
		actionText.AnchorPoint = Vector2.new(0.5, 0.5)
		actionText.Position = UDim2.new(0.5, 0, 0.5, -3)
	end
	local arrows = Style.rebirthDecor(actionHit, 74)
	if keyboard and not compact then
		local cap = Style.art("KeyR", "", UDim2.fromOffset(54, 50), 7)
		Hud.paint(cap, "key", 10, 6)
		cap.AnchorPoint = Vector2.new(0, 0.5)
		cap.Position = UDim2.new(0, hud.PcEvolveKey.Margin * hud.EvolveGrow, 0.5, 0) -- mesmo respiro à esquerda, em cima e embaixo
		local capScale = Instance.new("UIScale") -- cresce/encolhe em volta da âncora (borda esquerda, meio)
		capScale.Scale = hud.PcEvolveKey.Scale * hud.EvolveGrow
		capScale.Parent = cap
		cap.Parent = actionHit
		keyLabel(Style.hudText(cap, "Text", 27, 24, 54, 32, 3))
		actionText.Size = UDim2.new(1, 0, 1, -6)
	elseif not compact then
		actionText.Size = UDim2.new(1, 0, 1, -6)
	end

	-- SKIP LVL (Robux, todo nível): ícone da forma, nome e preço antes da confirmação nativa.
	-- produto da faixa de preço do nível (MonetizationConfig.SkipTiers; o servidor confere a faixa paga)
	local skipProduct = nil
	local function pickSkip(level: number, rebirths: number)
		skipProduct = nil
		local key = Prices.skipKey(MonetizationConfig.SkipTiers :: any, level)
		if Tornado.canSkipRebirth(cfg, level, rebirths) then
			for _, product in ProductConfig do
				if product.Key == "SkipRebirth" and product.ProductId ~= 0 then
					key = product.Key
				end
			end
		end
		for _, product in ProductConfig do
			if product.Key == key then
				skipProduct = product
				break
			end
		end
	end
	pickSkip(
		(localPlayer:GetAttribute("TornadoLevel") :: number?) or 1,
		(localPlayer:GetAttribute("Rebirths") :: number?) or 0
	)
	-- faixa no estilo do STARTER PACK, embaixo da próxima forma (escolha do usuário 26/12)
	local skipBox = Instance.new("Frame")
	skipBox.Name = "SkipEvolveBox"
	skipBox.BackgroundTransparency = 1
	local small = UserInputService.TouchEnabled -- celular: a mesma faixa do PC, embaixo das ofertas (28/12)
	skipBox.Size = UDim2.fromOffset(PackBanner.W, PackBanner.H)
	skipBox.Parent = gui
	local skipScale = Instance.new("UIScale")
	skipScale.Parent = skipBox
	local switch = EvolveSwitch.new(gui)
	-- celular: AUTO ao lado do TOP e o SKIP embaixo das ofertas (ou no lugar delas, se já foram compradas)
	local function placeColumn()
		local screen = (gui.Parent :: Instance):FindFirstChild("QuestHud")
		local quests = screen and screen:FindFirstChild("Panel")
		if not (quests and quests:IsA("GuiObject")) or quests.AbsoluteSize.X <= 0 then
			return
		end
		local at, area = quests.AbsolutePosition - gui.AbsolutePosition, quests.AbsoluteSize
		local k = area.X / quests.Size.X.Offset
		local grid = UiConfig.LowPoly
		-- antes do 1º rebirth não há TOP: o AUTO encosta na borda
		local x = if quests.Visible then at.X - grid.GridStep * k else at.X + area.X - grid.Cell * k
		switch.Scale.Scale = k
		switch.Root.Position = UDim2.fromOffset(x, at.Y)
		local starter = (gui.Parent :: Instance):FindFirstChild("StarterHud")
		local offers = starter and starter:FindFirstChild("StarterButton")
		-- antes do 1º rebirth a tela das ofertas fica desligada (TutorialConfig.Reveal): o SKIP sobe, sem linha vazia
		local shown = starter and starter:IsA("ScreenGui") and starter.Enabled
		local rows = if shown and offers and offers:IsA("GuiObject") and offers.Visible then PackBanner.SquareH else 0
		local skipK = hud.SkipTouch * grid.Cell * k / PackBanner.W
		skipScale.Scale = skipK
		skipBox.Position = UDim2.fromOffset(
			at.X + area.X - PackBanner.W * skipK,
			at.Y + area.Y + rows * k + 3 * UiConfig.StarterHud.TouchGap
		)
	end
	local function placeSkip()
		if small then
			placeColumn()
			return
		end
		local origin, area = gui.AbsolutePosition, gui.AbsoluteSize
		local barAt, barSize = holder.AbsolutePosition - origin, holder.AbsoluteSize
		if area.X <= 0 or barSize.X <= 0 then
			return
		end
		local screens = gui.Parent
		-- o STARTER PACK usa esta escala: painel de XP, limitada pelo vão entre a carteira e a barra
		local wallet = screens and screens:FindFirstChild("WindObjects")
		wallet = wallet and wallet:FindFirstChild("Currencies")
		local walletEnd = if wallet and wallet:IsA("GuiObject")
			then wallet.AbsolutePosition.X + wallet.AbsoluteSize.X - origin.X
			else 0
		local room = barAt.X - walletEnd - 2 * UiConfig.Gap
		local reference = math.max(0.1, math.min(barSize.X / XW * uncut * 1.5 * UiConfig.Shrink.Shop, room / 152))
		if skipBox:GetAttribute("StarterReferenceScale") ~= reference then
			skipBox:SetAttribute("StarterReferenceScale", reference)
		end
		-- AUTO/FAST EVOLVE: no mesmo vão, encostados na barra
		local fit =
			math.max(0.1, math.min(barSize.X / XW * uncut * UiConfig.EvolveSwitch.PcScale, room / switch.Size.X))
		switch.Scale.Scale = fit
		switch.Root.Position = UDim2.fromOffset(barAt.X - UiConfig.Gap - switch.Size.X * fit, barAt.Y + 4)
		-- SKIP: vão da barra até o TOP
		local gap = UiConfig.Gap
		local left = barAt.X + barSize.X + gap
		local top = barAt.Y
		local right = area.X - gap
		local quests = screens and screens:FindFirstChild("QuestHud")
		quests = quests and quests:FindFirstChild("Panel")
		if quests and quests:IsA("GuiObject") and quests.AbsoluteSize.X > 0 then
			right = quests.AbsolutePosition.X - origin.X - gap
		end
		local want = barSize.X / XW * uncut * hud.SkipPc
		local k = math.max(0.1, math.min(want, (right - left) / PackBanner.W))
		skipScale.Scale = k
		skipBox.Position = UDim2.fromOffset(left, top)
	end
	for _, property in { "AbsolutePosition", "AbsoluteSize" } do
		holder:GetPropertyChangedSignal(property):Connect(placeSkip)
	end
	Style.onResize(gui, placeSkip)
	task.spawn(function() -- o TOP e a carteira são de outros scripts: espera aparecerem e segue o tamanho deles
		local screens = localPlayer:WaitForChild("PlayerGui")
		for screen, child in { QuestHud = "Panel", WindObjects = "Currencies", StarterHud = "StarterButton" } do
			task.spawn(function()
				local found = screens:WaitForChild(screen, 30)
				local target = found and found:WaitForChild(child, 30)
				if target and target:IsA("GuiObject") then
					found:GetPropertyChangedSignal("Enabled"):Connect(placeSkip)
					target:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeSkip)
					target:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSkip)
					target:GetPropertyChangedSignal("Visible"):Connect(placeSkip)
					placeSkip()
				end
			end)
		end
	end)
	placeSkip()
	local defaultSkipIcon = UiConfig.FormIcons.Tornado
	local skip = PackBanner.new(skipBox, "SkipEvolve", "skip", defaultSkipIcon, "SKIP\nLVL", false, function()
		local product = skipProduct
		if product == nil or product.ProductId == 0 then
			InterfaceController.toast("COMING SOON")
			return
		end
		local function buy()
			MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
		end
		if product.Key ~= "SkipRebirth" then
			buy()
			return
		end
		-- explica antes de vender, na mesma janela do SPRINT; fecha sozinha quando o rebirth chega
		local bought: RBXScriptConnection
		local close = PassModal.product(
			"SKIP REBIRTH",
			UiConfig.Icons.Rebirth,
			product.Pitch or "",
			Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(product.Key)), product.PriceLabel),
			buy,
			function()
				bought:Disconnect()
			end
		)
		bought = localPlayer:GetAttributeChangedSignal("Rebirths"):Once(close)
	end)
	skip.Title.TextSize = 38 -- palavras curtas: cabem maiores que as dos packs
	HudFx.beat(skip.Button, skip.Title)
	local skipHit, skipIcon, skipPrice = skip.Row, skip.Icon, skip.Price
	skipHit.Visible = false
	local priceTint = skip.Pill:FindFirstChildWhichIsA("UIGradient", true) :: UIGradient
	local priceAvailableColor, pricePreviewColor = Hud.colors("robux"), priceTint.Color
	local priced = false
	local skipPriceOutline = skipPrice:FindFirstChildOfClass("UIStroke")
	local skipPriceOutlineDefault = if skipPriceOutline then skipPriceOutline.Transparency else 0
	local function updateSkip(level: number, xp: number, rebirths: number, covered: boolean)
		pickSkip(level, rebirths)
		local whole = skipProduct ~= nil and skipProduct.Key == "SkipRebirth"
		skip.Title.Text = if whole then "SKIP\nREBIRTH" else "SKIP\nLVL"
		skip.Title.TextSize = if whole then 27 else 38
		local offer = skipProduct
		local available = offer ~= nil and offer.ProductId ~= 0
		if available ~= priced then
			priced = available
			priceTint.Color = if available then priceAvailableColor else pricePreviewColor
			Style.shopCaption(skipPrice, available)
			if skipPriceOutline and not available then
				skipPriceOutline.Transparency = skipPriceOutlineDefault
			end
		end
		if skipProduct and skipProduct.ProductId ~= 0 then
			-- preço real do site (Price_<Key>, PriceService); sem ele, o texto da Config
			skipPrice.Text = `{Style.Robux} {Prices.label(
				ReplicatedStorage:GetAttribute(Prices.attr(skipProduct.Key)),
				skipProduct.PriceLabel
			)}`
		else
			skipPrice.Text = "SOON"
		end
		-- SKIP REBIRTH vale também com a barra cheia: o rebirth grátis volta de nível, o pago não
		local show = not covered
			and level >= hud.SkipMinLevel
			and (whole or Tornado.skipOffered(cfg, level, xp, rebirths))
		if Tornado.canEvolve(cfg, level, xp, rebirths) then
			show = false -- com o EVOLVE grátis na tela, a oferta paga ao lado só enche e confunde (PC e celular)
		end
		if show then
			if level >= Tornado.maxLevel(cfg, rebirths) then -- SKIP REBIRTH (ou, sem o produto, enche a barra)
				skipIcon.Image = UiConfig.Icons.Rebirth
			else
				local target = cfg.Forms[Tornado.form(cfg, level + 1)].Name
				skipIcon.Image = UiConfig.FormIcons[target] or defaultSkipIcon
			end
		end
		skipHit.Visible = show
	end

	local function short(n: number): string
		if n > 0 and n < 1 then
			return string.format("%.2g", n)
		elseif n >= 1e6 then
			return LevelUp.format(n)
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
	Style.flat(window)
	window.Parent = gui
	-- fundo escuro igual ao das outras janelas (ShopFx)
	local shade = Instance.new("Frame")
	shade.Name = "RebirthDim"
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = ShopFxConfig.Panel.Dim
	shade.BorderSizePixel = 0
	shade.Position = UDim2.fromOffset(-200, -200)
	shade.Size = UDim2.new(1, 400, 1, 400)
	shade.ZIndex = 0
	shade.Visible = false
	shade.Parent = gui
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		shade.Visible = window.Visible
	end)
	window.AncestryChanged:Connect(function() -- o Menu.focus muda a janela de ScreenGui
		shade.Parent = window.Parent
	end)
	local panel = Motion.panel(window)
	local titleArt = Style.art("TitleBar", hudArt.WindowTitle, UDim2.fromOffset(W - 88, 52), 21)
	titleArt.Position = UDim2.fromOffset(18, 17)
	titleArt.Parent = window
	local titleIcon = Style.art("Arrows", UiConfig.Icons.Rebirth, UDim2.fromOffset(104, 104), 23)
	titleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	titleIcon.Position = UDim2.new(0, 40, 0.5, -3)
	titleIcon.Parent = titleArt
	local rebirthTitle = Style.heavy("Title", "REBIRTH", 30)
	rebirthTitle.TextXAlignment = Enum.TextXAlignment.Left
	rebirthTitle.Position = UDim2.fromOffset(100, 0)
	rebirthTitle.Size = UDim2.new(1, -100, 1, -6)
	rebirthTitle.ZIndex = 22
	rebirthTitle.Parent = titleArt
	local closeHit, closeText = Style.artButton("Close", hudArt.WindowClose, "X", UDim2.fromOffset(52, 52), 30)
	closeHit.Position = UDim2.fromOffset(W - 70, 17)
	closeHit.ZIndex = 22
	closeText.ZIndex = 23
	closeHit.Parent = window
	-- o prêmio em destaque (ícone grande e nome) e os ganhos numa linha de fichas, quase sem texto
	local hero = Style.art("Hero", "", UDim2.fromOffset(156, 156), 22)
	hero.AnchorPoint = Vector2.new(0.5, 0)
	hero.Position = UDim2.new(0.5, 0, 0, 76)
	hero.ScaleType = Enum.ScaleType.Fit
	hero.Parent = window
	local prize = Style.heavy("Prize", "", 34)
	prize.TextColor3 = Color3.fromRGB(255, 228, 90)
	prize.Position = UDim2.fromOffset(18, 232)
	prize.Size = UDim2.fromOffset(W - 36, 40)
	prize.ZIndex = 22
	prize.Parent = window
	local strip = Instance.new("Frame")
	strip.Name = "Gains"
	strip.BackgroundTransparency = 1
	strip.Position = UDim2.fromOffset(14, 280)
	strip.Size = UDim2.fromOffset(W - 28, 154)
	strip.ZIndex = 21
	strip.Parent = window
	local order = Instance.new("UIListLayout")
	order.FillDirection = Enum.FillDirection.Horizontal
	order.HorizontalAlignment = Enum.HorizontalAlignment.Center
	order.SortOrder = Enum.SortOrder.LayoutOrder
	order.Padding = UDim.new(0, 6)
	order.Parent = strip
	local function chip(index: number, theme: string, image: string, caption: string)
		local frame = Style.block("Gain" .. index, theme, UDim2.fromOffset(116, 154), 21, 14) -- 116: cabem as 6 fichas na linha
		frame.LayoutOrder = index
		frame.Parent = strip
		local icon = Style.art("Icon", image, UDim2.fromOffset(72, 72), 22)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 6)
		icon.Parent = frame
		local value = Style.heavy("Value", "", 34)
		value.Position = UDim2.fromOffset(5, 78)
		value.Size = UDim2.new(1, -10, 0, 38)
		value.TextScaled = true
		value.ZIndex = 23
		value.Parent = frame
		local what = Style.heavy("What", caption, 20)
		what.Position = UDim2.fromOffset(5, 117)
		what.Size = UDim2.new(1, -10, 0, 24)
		what.TextScaled = true
		what.ZIndex = 23
		what.Parent = frame
		return { Frame = frame, Value = value, Icon = icon }
	end
	local xpChip = chip(1, "cyan", UiConfig.Icons.XpBoost, "XP")
	local damageChip = chip(2, "red", UiConfig.HudArt.SkillIcon, "DAMAGE")
	local levelChip = chip(3, "green", UiConfig.Icons.Star, "MAX LVL")
	local gearChip = chip(4, "gray", WindConfig.Art.GearIcon, "GEARS")
	local crateChip = chip(5, "orange", "", "CRATE") -- a caixa que este rebirth abre
	local slotChip = chip(6, "cyan", MonetizationConfig.Icons.SlotPlus, "SLOT")
	local reset = Style.heavy("Reset", "", 24)
	reset.TextColor3 = Color3.new(1, 1, 1)
	reset.Position = UDim2.fromOffset(18, 440)
	reset.Size = UDim2.fromOffset(W - 36, 28)
	reset.ZIndex = 21
	reset.Parent = window
	local confirmHit, confirmText = Style.artButton("Confirm", hudArt.Evolve, "REBIRTH!", UDim2.fromOffset(380, 64), 36)
	confirmHit.AnchorPoint = Vector2.new(0.5, 1)
	confirmHit.Position = UDim2.new(0.5, 0, 1, -16)
	confirmHit.ZIndex = 21
	confirmText.ZIndex = 23
	confirmText.Size = UDim2.new(1, 0, 1, -6)
	confirmHit.Parent = window
	Motion.accent(Style.rebirthDecor(confirmHit, 58), UiConfig.Motion.ArrowTurn)
	local gleam = Motion.gleam(confirmText)

	-- Gears que este rebirth vai dar (mesma conta do servidor, TornadoService.rebirth); XP segue subindo com a janela aberta
	local function gearsGain(): number
		local level, xp, rebirths = progress()
		local _, coachingGears = Onboarding.rebirthReward(
			rebirths,
			rebirths + 1,
			OnboardingConfig.FirstRebirthScrap,
			OnboardingConfig.FirstRebirthGears
		)
		local multiplier = (localPlayer:GetAttribute("PerkGears") :: number?) or 1
		return coachingGears
			or Wind.gearsForRebirth(WindConfig :: any, rebirths + 1, xp / Tornado.xpToNext(cfg, level)) * multiplier
	end
	-- Textos e altura da janela conforme as linhas que valem
	local function layout()
		local _, _, r = progress()
		local fromMax, toMax = Tornado.tierLevel(cfg, r), Tornado.tierLevel(cfg, r + 1)
		local unlocked: string? = nil
		for _, f in cfg.Forms do
			if f.From > fromMax and f.From <= toMax then
				unlocked = f.Name
			end
		end
		local gain = gearsGain()
		hero.Image = (if unlocked then UiConfig.FormIcons[unlocked] else nil) or UiConfig.Icons.Rebirth
		local names = {}
		if unlocked then
			table.insert(names, string.upper(unlocked))
		end
		prize.Text = if #names > 0 then `NEW: {table.concat(names, " + ")}!` else `REBIRTH {r + 1}`
		xpChip.Value.Text = `{Tornado.xpBonusText(cfg, r + 1)}x`
		damageChip.Value.Text = string.format("%.1fx", 1 + cfg.Rebirth.DamageBonus * (r + 1))
		levelChip.Value.Text = if r + 1 >= Tornado.maxRebirths(cfg) then "NO LIMIT" else tostring(toMax)
		gearChip.Value.Text = `+{gain}`
		gearChip.Frame.Visible = gain > 0
		local crate: Wind.Crate? = nil
		for i, item in WindConfig.Crates do
			if i > 1 and item.Rebirth == r + 1 then -- a 1ª abre no nível 5
				crate = item :: any
			end
		end
		crateChip.Icon.Image = if crate then crate.Icon else ""
		crateChip.Value.Text = if Wind.rebirthCrate(WindConfig :: any, r + 1) then "1 FREE" else "NEW"
		crateChip.Frame.Visible = crate ~= nil
		slotChip.Value.Text = "+1"
		slotChip.Frame.Visible = r + 1 == WindConfig.SecondSlotRebirth
		reset.Text = `YOU START AT LVL {Tornado.returnLevel(cfg, r + 1)}`
		local altura = H
		local area = gui.AbsoluteSize
		local full = math.min(1, (area.X - 16) / W, (area.Y - 16) / altura)
		panel.Fit(math.min(full, math.max(area.X * menu.Span / W, UiConfig.WindowFloor)))
		window.Size = UDim2.fromOffset(W, altura)
	end

	local function openWindow()
		local level, xp, rebirths = progress()
		if not Tornado.canRebirth(cfg, level, xp, rebirths) then
			return
		end
		layout()
		panel.Show()
		gleam()
	end
	closeHit.Activated:Connect(panel.Hide)
	RebirthGuide.rebirth = function(): (string?, GuiObject?)
		local first = panel.IsOpen() and window.Visible and localPlayer:GetAttribute("Rebirths") == 0
		return if first then "RebirthConfirm" else nil, confirmHit
	end

	local asking = false
	local function ask(name: string)
		if asking then
			return
		end
		asking = true
		local ok, accepted = pcall(function()
			return Remotes.func(name):InvokeServer()
		end)
		asking = false
		if not ok or not accepted then
			Feedback.play("Denied", { NoNumber = true })
		end
	end
	confirmHit.Activated:Connect(function()
		if not panel.IsOpen() then
			return
		end
		window.Visible = false
		ask(Remotes.Names.Functions.Rebirth)
	end)

	-- Janela OBJECTS/CRATES aberta (fica fora do Menu): a evolução espera
	local function windowOpen(): boolean
		local objectsGui = localPlayer.PlayerGui:FindFirstChild("WindObjects")
		local objects = objectsGui and objectsGui:FindFirstChild("Objects")
		return objects ~= nil and objects:IsA("GuiObject") and objects.Visible
	end

	-- Botão logo abaixo da barra: EVOLVE (sobe os níveis pagos) ou, no máximo, REBIRTH! (abre a janela). Tecla R.
	local function act()
		local level, xp, rebirths = progress()
		if Tornado.canEvolve(cfg, level, xp, rebirths) then
			ask(Remotes.Names.Functions.Evolve)
		elseif Tornado.canRebirth(cfg, level, xp, rebirths) then
			if panel.IsOpen() then
				window.Visible = false
				ask(Remotes.Names.Functions.Rebirth)
			else
				openWindow()
			end
		end -- sem XP: a tecla R não faz nada, nem som
	end
	actionHit.Activated:Connect(act)
	if touchPad then
		touchPad.Activated:Connect(act)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and Options.matches("Rebirth", input) then
			task.spawn(act)
		end
	end)

	-- AUTO EVOLVE (Settings): barra cheia por AutoSeconds com a tela livre = o mesmo pedido do botão. O rebirth nunca é sozinho.
	task.spawn(function()
		local full = 0
		while gui.Parent do
			local step = task.wait(0.1)
			local level, xp, rebirths = progress()
			local fast = localPlayer:GetAttribute("FastEvolve") == true
			if
				not Options.get().AutoEvolve
				or not Tornado.canEvolve(cfg, level, xp, rebirths)
				or ((localPlayer:GetAttribute("Hp") :: number?) or 1) <= 0
			then
				full = 0
			elseif
				localPlayer:GetAttribute("LevelUpHold") ~= true
				and Menu.current() == nil
				and not GuiService.MenuIsOpen
				and not window.Visible
				and not windowOpen()
			then
				full += step
				local first = Tutorial.firstEvolve(level, rebirths, localPlayer:GetAttribute("TutorialActive") == true)
				local wait = if first then TutorialConfig.FirstEvolveSeconds else evolveFx.AutoSeconds
				if (fast or full >= wait) and not asking then
					full = 0
					ask(Remotes.Names.Functions.Evolve)
				end
			end
		end
	end)

	local function refresh()
		local level, xp, rebirths = progress()
		local need = Tornado.xpToNext(cfg, level)
		local form = cfg.Forms[Tornado.form(cfg, level)].Name
		local ratio = math.clamp(xp / need, 0, 1)
		currentPortrait(form)
		-- direita: próxima forma colorida + nível; a do PRÓXIMO rebirth também fica colorida (é o prêmio dele);
		-- só a que depende de mais de um rebirth vira silhueta + quantos rebirths
		local upcoming = cfg.Forms[Tornado.form(cfg, level) + 1]
		local needed = if upcoming then Tornado.rebirthsFor(cfg, upcoming.From) else 0
		updateSkip(level, xp, rebirths, window.Visible)
		local cap = Tornado.maxLevel(cfg, rebirths)
		local evolve = Tornado.canEvolve(cfg, level, xp, rebirths)
		local rebirth = Tornado.canRebirth(cfg, level, xp, rebirths)
		-- último nível antes do rebirth: a barra ganha aro dourado, diz REBIRTH e o prêmio é o medalhão da direita
		local final = level >= cap and rebirths < Tornado.maxRebirths(cfg)
		nextPortrait(upcoming and upcoming.Name, needed > rebirths + 1, if final then UiConfig.Icons.Rebirth else nil)
		-- No teto absoluto continua contando XP; não há próxima meta nem outro rebirth.
		if level >= cap and rebirths >= Tornado.maxRebirths(cfg) then
			local amount = string.format("%.3g", xp)
			if xp < 1e12 then
				local digits = string.reverse(string.format("%.0f", math.floor(xp)))
				local grouped = string.gsub(digits, "(%d%d%d)", "%1,")
				amount = string.gsub(string.reverse(grouped), "^,", "")
			end
			NativeText.set(label, "hud_xp_total", { value = amount }, `XP {amount}`)
		elseif rebirth then
			NativeText.plain(label, "REBIRTH READY!")
		elseif evolve then
			NativeText.plain(label, "XP FULL")
		elseif final then
			NativeText.plain(label, `REBIRTH  {short(xp)} / {short(need)}`)
		else
			local current, goal = short(xp), short(need)
			NativeText.set(label, "hud_xp_progress", { current = current, goal = goal }, `XP {current} / {goal}`)
		end
		formText.Text = string.upper(form)
		if rebirths >= Tornado.maxRebirths(cfg) then -- sem outro rebirth: não há teto para mostrar
			NativeText.set(levelText, "hud_level", { level = level }, `LVL {level}`)
		else
			NativeText.plain(levelText, `{level}/{cap}`)
		end
		-- selo "XP Nx" = o mesmo total que o servidor aplica na destruição (TornadoService): rebirth x compras x amigos
		-- x objetos x orb x evento ADMIN. A janela de REBIRTH mostra só o rebirth.
		local function num(name: string): number
			return (localPlayer:GetAttribute(name) :: number?) or 1
		end
		local event = 1
		if ((ReplicatedStorage:GetAttribute("AdminXpUntil") :: number?) or 0) > Workspace:GetServerTimeNow() then
			for _, def in MonetizationConfig.Admin do
				if def.Key == "AdminXp" then
					event = def.Mult :: number
				end
			end
		end
		local mult = Tornado.xpMult(
			cfg,
			rebirths,
			(localPlayer:GetAttribute("WindXp") :: number?) or 0,
			num("PerkXp"),
			num("FriendXp"),
			num("BuffXp"),
			event
		)
		bonusText.Text = if mult >= 10
			then `{math.floor(mult + 0.5)}x XP`
			else `{(string.gsub(string.format("%.1f", mult), "%.0$", ""))}x XP`
		rim.Visible = final
		shownRatio = ratio
		xpBar.Set(ratio)
		tintBar(ProgressBar.color(if evolve or rebirth then "XpReady" else "Xp"))
		actionHit.Visible = (evolve or rebirth) and not window.Visible
		if compact then
			actionText.Text = if evolve then "EVOLVE" else "REBIRTH"
			if actionIcon and actionIcon.Visible == evolve then
				actionIcon.Visible = not evolve
				fitAction()
			end
		else
			actionText.Text = if evolve then "EVOLVE!" else "REBIRTH!"
			actionText.TextSize = math.min(actionHit.Size.Y.Offset * 0.68, (if evolve then 52 else 46) * hud.EvolveGrow)
		end
		arrows.Visible = not evolve and not compact
		if not rebirth then
			window.Visible = false
		end
		if window.Visible then -- fechada: openWindow monta na hora
			layout()
		end
	end
	window:GetPropertyChangedSignal("Visible"):Connect(refresh)
	task.spawn(function()
		while gui.Parent do
			task.wait(5)
			refresh() -- o evento ADMIN acaba sem avisar
		end
	end)
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(refresh)
	for _, name in { "BuffXp", "PerkXp", "FriendXp", "WindXp" } do
		localPlayer:GetAttributeChangedSignal(name):Connect(refresh)
	end
	ReplicatedStorage:GetAttributeChangedSignal("AdminXpUntil"):Connect(refresh)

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
	Tornadoes.watchBots(function(bot)
		onCharacter(bot, bot :: any)
	end)
	local function redraw()
		for player, v in visuals do
			if v.Level > 0 then
				resize(v, v.Level, v.Rebirths, player:GetAttribute(TornadoSkinConfig.Attribute))
			end
		end
	end
	local wasLow = QualityTier.current().Name == "Low"
	QualityTier.onChanged(function(tier)
		local low = tier.Name == "Low"
		if low ~= wasLow then
			wasLow = low
			for _, v in visuals do
				if v.RequestedVariant and v.RequestedVariant:match("_GalaxyDragonV3$") then
					v.SkinAssetRevision = nil -- refaz a skin com o material do novo nível gráfico
				end
			end
		end
		redraw()
	end)
	local effects = Options.get().Effects
	Options.onChanged(function()
		if Options.get().Effects ~= effects then
			effects = Options.get().Effects
			redraw()
		end
	end)
	Remotes.event(Remotes.Names.Events.KillFeed).OnClientEvent:Connect(onKill)
	task.spawn(watchCity)
	RunService.RenderStepped:Connect(update)
	task.spawn(buildHud)
end

return TornadoClient
