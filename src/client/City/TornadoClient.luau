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
local ShopFxConfig = require(Shared.Config.ShopFxConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local Wind = require(Shared.Logic.Wind)
local Prices = require(Shared.Logic.Prices)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local OfferPalette = require(Shared.Config.OfferPalette)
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
local OfferMedallion = require(script.Parent.Parent.Ui.OfferMedallion)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Menu = require(script.Parent.Parent.Ui.Menu)
local NativeText = require(script.Parent.Parent.Ui.NativeText)
local Feedback = require(script.Parent.Parent.Feedback)
local QualityTier = require(script.Parent.QualityTier)
local LevelUpFx = require(script.Parent.LevelUpFx)
local LevelUpFxConfig = require(Shared.Config.LevelUpFxConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local LevelUpScreen = require(script.Parent.LevelUpScreen)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local Options = require(script.Parent.Parent.Options)

local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local DashLook = require(Shared.Config.WindBurstLookConfig).DustDash
local TornadoVfx = require(script.Parent.TornadoVfx)
local GroundFx = require(script.Parent.GroundFx)
local VisualModels = require(script.Parent.VisualModels)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local TornadoSkinConfig = require(Shared.Config.TornadoSkinConfig)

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
	Loading: boolean, -- save ainda não chegou: o 1º nível não é subida
	Orbits: { Orbit },
	Dust: ParticleEmitter,
	Debris: ParticleEmitter,
	Cloud: ParticleEmitter,
	CloudAt: Attachment,
	Angle: number,
	DashLean: Vector3,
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
		Loading = true,
		Orbits = orbits,
		Dust = dust,
		Debris = debris,
		Cloud = cloud,
		CloudAt = cloudAt,
		-- fwjelaa-ignore: paid-random-no-policy (sorteio só visual; a compra aqui é o SKIP LVL, sem sorteio)
		Angle = math.random() * math.pi * 2,
		DashLean = Vector3.zero,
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
	v.EvolveChange = Tornado.evolveSeconds(cfg, v.Level, level) * evolveFx.ChangeAt
	v.EvolveAge, v.EvolveSeconds = 0, v.EvolveChange + LevelUpFxConfig.Grow
	gust(v, true, v.EvolveChange)
	if v.Own and v.EvolveBig then
		warmForm(v, form, level, skin, v.EvolveSeconds)
	end
	local color = LevelUpFxConfig.Forms[form.Name].Color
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
		local saved = player:GetAttribute("TornadoLevel") :: number?
		local level = saved or 1
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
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
		if v.Model then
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
					GroundFx.update(v.Ground, v.Root.CFrame, dt, speed.X, speed.Z, v.CameraClose, player.Character)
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

-- ===== barra de XP =====

-- Círculo do tornado atual (esquerda) e da próxima forma (direita); medidas do mockup.
-- celular: painel de XP mais fino (menos alto, mesma largura); PC igual ao mockup
local THIN = UserInputService.TouchEnabled
local PANEL_H = if THIN then 152 else hud.H
local PORTRAIT = if THIN then 152 else 188
local E = if THIN then 0 else hud.PcXpExtra -- PC: painel mais largo (só na horizontal; a altura não muda)
local XW = hud.W + E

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
	if side == 0 then
		HudFx.sheen(ring, -1, 6)
		HudFx.enter(view)
		HudFx.idle(view)
	end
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
			scale.Scale = Style.compact(tall, hud.TopMinScale)
			uncut = tall / scale.Scale
			holder.Position = UDim2.new(0.5, 0, 0, UiConfig.LowPoly.PortraitTop)
			return
		end
		local wanted = math.min(full * (if THIN then hud.XpScale else hud.PcXpScale), gui.AbsoluteSize.X * 0.49 / XW)
		if THIN then -- celular: menor, mas nunca abaixo do piso legível (tela curta já está no piso)
			wanted = math.max(wanted * hud.TouchXpK, math.min(wanted, hud.TopMinScale))
		end
		-- SEMPRE em cima, na faixa da barra do Roblox (pedido do usuário: no meio da tela ocupa demais).
		-- Centro da tela inteira; tela estreita: encolhe até caber entre os botões do Roblox (piso TopMinScale,
		-- texto ainda legível) e, se nem assim couber, anda para a direita dos botões.
		local free = GuiService.TopbarInset
		local left = gui.AbsolutePosition.X
		local screenCenter = (Workspace.CurrentCamera :: Camera).ViewportSize.X / 2
		local room = if THIN
			then (free.Width - UiConfig.Gap * 2) / 2
			else math.min(screenCenter - free.Min.X, free.Max.X - screenCenter) - UiConfig.Gap
		local s = if free.Width > 0
			then math.clamp(room / (XW / 2), math.min(hud.TopMinScale, wanted), wanted)
			else wanted
		local half = XW / 2 * s + UiConfig.Gap
		local x = if free.Width > 0
			then math.min(
				left + gui.AbsoluteSize.X - half,
				if THIN then free.Min.X + half else math.max(screenCenter, free.Min.X + half) -- celular: colado nos botões do Roblox
			)
			else screenCenter
		local old = s
		s = Style.compact(s, hud.TopMinScale)
		uncut = old / s
		scale.Scale = s
		holder.Position = UDim2.fromOffset(x - left, hud.Top * s - UiConfig.TopbarInset)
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
	infoRow.Padding = UDim.new(0, 20)
	infoRow.Parent = info
	local function infoText(name: string, order: number, color: Color3): TextLabel
		local size = if THIN then 34 else 40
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
	HudFx.sheen(actionHit, 18, 7)
	-- celular: vira um ÍCONE pequeno colado embaixo do retrato do tornado (lado esquerdo do painel), com o nome
	-- embaixo e pulso quando disponível; área de toque >= UiConfig.MinTouch. PC: a barra larga de antes.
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
		local pulse = Instance.new("UIScale")
		pulse.Parent = icon
		local actionPulse = TweenService:Create(
			pulse,
			TweenInfo.new(UiConfig.Motion.PulseTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = UiConfig.Motion.PulseScale }
		)
		local function updatePulse()
			if actionHit.Visible and gui.Enabled and not GuiService.ReducedMotionEnabled then
				actionPulse:Play()
			else
				actionPulse:Cancel()
				pulse.Scale = 1
			end
		end
		actionHit:GetPropertyChangedSignal("Visible"):Connect(updatePulse)
		gui:GetPropertyChangedSignal("Enabled"):Connect(updatePulse)
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(updatePulse)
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
			-- retangular achatado: largura de antes, altura desenhada ~Flat px; ícone à esquerda, nome à direita
			local base = math.max(hud.EvolveTouch.H, (UiConfig.MinTouch + 2) / scale.Scale)
			local width = base * UiConfig.Shrink.General * hud.EvolveTouch.Aspect
			local height = hud.EvolveTouch.Flat * UiConfig.Shrink.General / scale.Scale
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
		local height = 50 * key.Scale + 2 * key.Margin
		local width = 412 * k * f * key.Wide
		fitPad(width, height)
		actionHit.Size = UDim2.fromOffset(width, height)
		actionHit.Position = UDim2.fromOffset(XW / 2, PANEL_H + 10 + height / 2)
		actionText.TextSize = math.floor(height * 0.68)
	end
	scale:GetPropertyChangedSignal("Scale"):Connect(fitAction)
	fitAction()
	local arrows = Style.rebirthDecor(actionHit, 74)
	if keyboard and not compact then
		local cap = Style.art("KeyR", "", UDim2.fromOffset(54, 50), 7)
		Hud.paint(cap, "key", 10, 6)
		cap.AnchorPoint = Vector2.new(0, 0.5)
		cap.Position = UDim2.new(0, hud.PcEvolveKey.Margin, 0.5, 0) -- mesmo respiro à esquerda, em cima e embaixo
		local capScale = Instance.new("UIScale") -- cresce/encolhe em volta da âncora (borda esquerda, meio)
		capScale.Scale = hud.PcEvolveKey.Scale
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
	local function pickSkip(level: number)
		skipProduct = nil
		local key = Prices.skipKey(MonetizationConfig.SkipTiers :: any, level)
		for _, product in ProductConfig do
			if product.Key == key then
				skipProduct = product
				break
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
	local function gridScale(grid: Instance): number
		local fit = grid:FindFirstChildOfClass("UIScale")
		return if fit then fit.Scale else 1
	end
	local function placeSkip()
		local origin = gui.AbsolutePosition
		local panelScale = holder.AbsoluteSize.X / XW
		local right = holder.AbsolutePosition.X - UiConfig.Gap -- borda esquerda do retrato atual (x 0 do painel)
		local left, top = origin.X + 12, origin.Y + 12
		local objects = gui.Parent and gui.Parent:FindFirstChild("WindObjects")
		local wallet = objects and objects:FindFirstChild("Currencies") :: Frame?
		-- tamanho antigo do painel (sem o corte geral): o SKIP aplica só o corte dele, sem encolher duas vezes
		local baseWant = panelScale * uncut * 1.5
		if UserInputService.TouchEnabled then
			local k = UiLayout.shrink(
				math.max(hud.SkipMinTouch / SKIP, math.min(0.64, baseWant)),
				UiConfig.Shrink.Shop,
				UiConfig.MinHudTouch / SKIP
			)
			skipScale.Scale = k

			local w, h = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
			local portraitMode = w < h
			local controls = gui.Parent and gui.Parent:FindFirstChild("MenuButtons")
			local slot = controls and controls:FindFirstChild("RewardsSlot", true)
			local cut = if slot and slot:IsA("GuiObject")
				then slot.AbsolutePosition.Y - origin.Y + slot.AbsoluteSize.Y
				else h * 0.3
			local grid = controls and controls:FindFirstChild("Grid")
			-- fileira única (celular curto): SHOP e REWARDS na mesma altura; o SKIP segue a posição de antes
			local shopHit = grid and grid:FindFirstChild("SHOP")
			local oneRow = shopHit ~= nil
				and slot ~= nil
				and slot:IsA("GuiObject")
				and shopHit:IsA("GuiObject")
				and math.abs(shopHit.AbsolutePosition.Y - slot.AbsolutePosition.Y) < 2
			if not portraitMode and wallet and grid and not oneRow then
				-- deitado: logo abaixo da carteira (que fica embaixo da barra do Roblox), à direita da coluna do menu
				local rightEdge = wallet.AbsolutePosition.X
				for _, child in grid:GetChildren() do
					if child:IsA("GuiObject") and child.Visible then
						rightEdge = math.max(rightEdge, child.AbsolutePosition.X + child.AbsoluteSize.X)
					end
				end
				skipBox.Position = UDim2.fromOffset(
					rightEdge + UiConfig.Gap + (SKIP + 12) * k / 2 - origin.X,
					wallet.AbsolutePosition.Y + wallet.AbsoluteSize.Y + UiConfig.Gap - origin.Y
				)
				return
			end
			skipBox.Position = UDim2.fromOffset(
				if portraitMode then w * 0.2 else w * 0.44,
				math.max(cut + 12, holder.AbsolutePosition.Y - origin.Y + holder.AbsoluteSize.Y + 68)
			)
			return
		end
		local box, height = SKIP + 12, SKIP + 48
		local desktopGrow = 1.42
		local room = (right - left) / box
		local bottom = origin.Y + gui.AbsoluteSize.Y - UiConfig.Gap
		local menus = gui.Parent and gui.Parent:FindFirstChild("MenuButtons")
		if wallet then
			local besideLeft = wallet.AbsolutePosition.X + wallet.AbsoluteSize.X + UiConfig.Gap
			local besideK = (right - besideLeft) / box
			-- vão embaixo da carteira, acima do botão OBJECTS (celular curto: ao lado não sobra espaço)
			local belowTop = wallet.AbsolutePosition.Y + wallet.AbsoluteSize.Y + UiConfig.Gap
			local floorY = math.huge
			-- fwjelaa-ignore: findfirstchild-chain (menus testado com `and`, grid testado no if)
			local grid = menus and menus:FindFirstChild("Grid") :: GuiObject?
			if menus and menus:IsA("ScreenGui") and grid then
				floorY = grid.AbsolutePosition.Y -- a grade sobe no celular curto (UiLayout.menuGrid)
					- (48 + UiConfig.LowPoly.MenuTop) * gridScale(grid) -- + selo NEW
					- UiConfig.Gap
			end
			-- (a caixa começa 30*k abaixo do topo e tem SKIP + 18: total SKIP + 48)
			-- ao lado da carteira só para na grade (2 colunas, 222 px de design) se ficar na frente dela
			if grid and besideLeft < grid.AbsolutePosition.X + 2 * UiConfig.LowPoly.GridStep * gridScale(grid) then
				besideK = math.min(besideK, (floorY - wallet.AbsolutePosition.Y) / (SKIP + 48))
			end
			local belowK = math.min((right - left) / box, (floorY - belowTop) / (SKIP + 48))
			if belowK > besideK then
				top, besideK = belowTop, belowK
			else
				left = besideLeft
				top = wallet.AbsolutePosition.Y
			end
			room = besideK
			if belowK == besideK or besideK < (right - left) / box then
				bottom = math.min(bottom, floorY)
			end
		end
		-- STARTER follows the original fit, not this larger desktop presentation.
		local reference = math.max(0.1, math.min(baseWant * UiConfig.Shrink.Shop, room))
		if skipBox:GetAttribute("StarterReferenceScale") ~= reference then
			skipBox:SetAttribute("StarterReferenceScale", reference)
		end
		local k = math.max(0.1, math.min(baseWant * desktopGrow * UiConfig.Shrink.Shop, room))
		local function center(lo: number, hi: number, factor: number): number
			local half = box * factor / 2
			return math.clamp(lo + (hi - lo) * 0.7, lo + half, math.max(hi - half, lo + half))
		end
		local x = center(left, right, k)
		local freeSkin = menus and menus:FindFirstChild("FreeSkin")
		if freeSkin and freeSkin:IsA("GuiObject") and freeSkin.Visible then
			local p, size = freeSkin.AbsolutePosition, freeSkin.AbsoluteSize
			local gap, half = UiConfig.Gap, box * k / 2
			if
				size.X > 0
				and size.Y > 0
				and x + half > p.X - gap
				and x - half < p.X + size.X + gap
				and top + height * k > p.Y - gap
				and top + 30 * k < p.Y + size.Y + gap
			then
				local after = math.max(left, p.X + size.X + gap)
				local before = math.min(right, p.X - gap)
				local rightK = (right - after) / box
				local leftK = (before - left) / box
				local underY = p.Y + size.Y + gap
				local underK = math.min((right - left) / box, (bottom - underY) / height)
				if underK > rightK and underK > leftK then
					top, k = underY, math.max(0.1, math.min(k, underK))
					x = center(left, right, k)
				elseif rightK >= leftK then
					k = math.max(0.1, math.min(k, rightK))
					x = center(after, right, k)
				else
					k = math.max(0.1, math.min(k, leftK))
					x = center(left, before, k)
				end
			end
		end
		skipScale.Scale = k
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
		local menuGui = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MenuButtons", 30)
		local grid = menuGui and menuGui:WaitForChild("Grid", 30)
		local slot = grid and grid:WaitForChild("RewardsSlot", 30)
		if slot and slot:IsA("GuiObject") then -- a coluna do menu muda de lugar/tamanho: o SKIP segue
			slot:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeSkip)
			slot:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSkip)
		end
		local watchSkin
		watchSkin = function(button: Instance)
			if button.Name == "FreeSkin" and button:IsA("GuiObject") then
				button:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeSkip)
				button:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSkip)
				button:GetPropertyChangedSignal("Visible"):Connect(placeSkip)
				placeSkip()
			end
		end
		if menuGui and not UserInputService.TouchEnabled then
			menuGui.ChildAdded:Connect(watchSkin)
			local free = menuGui:FindFirstChild("FreeSkin")
			if free then
				watchSkin(free)
			end
		end
		placeSkip()
	end)
	placeSkip()
	local skipHit = Hud.button(skipBox, "skipMedal", 6, 6, SKIP, -1, function()
		if skipProduct and skipProduct.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, skipProduct.ProductId)
		else
			InterfaceController.toast("COMING SOON")
		end
	end)
	skipHit.Name = "SkipEvolve"
	skipHit.ZIndex = 6
	skipHit.Visible = false
	OfferMedallion.mount(skipHit, skipBox, gui, SKIP, OfferPalette.Skip.Medal)
	local defaultSkipIcon = UiConfig.FormIcons.Tornado
	local skipIcon = Menu.icon(skipHit, defaultSkipIcon, SKIP / 2, 69, 76)
	skipIcon.Name = "NextForm"
	skipIcon.ZIndex = 8
	local headline = Hud.block(skipHit, "OfferHeadline", "skipTitle", 7, 0, 126, 34, 12, 9)
	local title = Menu.label(headline, 63, 15, "SKIP LVL", 24, nil, Color3.fromHex(OfferPalette.Skip.TitleInk))
	Menu.fitText(title, 124)
	title.Size = UDim2.fromOffset(title.Size.X.Offset, 27)
	title.TextScaled = true
	title.ZIndex = 10
	local pricePill = Menu.frame(skipHit, 16, 104, 108, 32)
	pricePill.Name = "Price"
	pricePill.ZIndex = 9
	local priceTint = Hud.paint(pricePill, "offerBlocked", -1, 9)
	local priceAvailableColor, pricePreviewColor = Hud.colors("robux"), priceTint.Color
	local priced = false
	local skipPrice = Menu.label(pricePill, 54, 14, "SOON", 25)
	local skipPriceOutline = skipPrice:FindFirstChildOfClass("UIStroke")
	local skipPriceOutlineDefault = if skipPriceOutline then skipPriceOutline.Transparency else 0
	Menu.fitText(skipPrice, 106)
	skipPrice.Size = UDim2.fromOffset(skipPrice.Size.X.Offset, 27)
	skipPrice.TextScaled = true
	skipPrice.ZIndex = 10
	OfferMedallion.move(skipIcon, title, pricePill)
	placeSkip()
	local function updateSkip(level: number, xp: number, rebirths: number, covered: boolean)
		pickSkip(level)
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
		local show = not covered and level >= hud.SkipMinLevel and Tornado.skipOffered(cfg, level, xp, rebirths)
		if show then
			if level >= Tornado.maxLevel(cfg, rebirths) then -- aqui a compra enche a barra e libera o REBIRTH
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
	local hero = Style.art("Hero", "", UDim2.fromOffset(170, 170), 22)
	hero.AnchorPoint = Vector2.new(0.5, 0)
	hero.Position = UDim2.new(0.5, 0, 0, 80)
	hero.ScaleType = Enum.ScaleType.Fit
	hero.Parent = window
	local prize = Style.heavy("Prize", "", 30)
	prize.TextColor3 = Color3.fromRGB(255, 228, 90)
	prize.Position = UDim2.fromOffset(18, 254)
	prize.Size = UDim2.fromOffset(W - 36, 36)
	prize.ZIndex = 22
	prize.Parent = window
	local strip = Instance.new("Frame")
	strip.Name = "Gains"
	strip.BackgroundTransparency = 1
	strip.Position = UDim2.fromOffset(14, 298)
	strip.Size = UDim2.fromOffset(W - 28, 128)
	strip.ZIndex = 21
	strip.Parent = window
	local order = Instance.new("UIListLayout")
	order.FillDirection = Enum.FillDirection.Horizontal
	order.HorizontalAlignment = Enum.HorizontalAlignment.Center
	order.SortOrder = Enum.SortOrder.LayoutOrder
	order.Padding = UDim.new(0, 6)
	order.Parent = strip
	local function chip(index: number, theme: string, image: string)
		local frame = Style.block("Gain" .. index, theme, UDim2.fromOffset(98, 128), 21, 14) -- 98: cabem as 5 fichas na linha
		frame.LayoutOrder = index
		frame.Parent = strip
		local icon = Style.art("Icon", image, UDim2.fromOffset(72, 72), 22)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 8)
		icon.Parent = frame
		local value = Style.heavy("Value", "", 28)
		value.Position = UDim2.fromOffset(3, 82)
		value.Size = UDim2.new(1, -6, 0, 38)
		value.TextScaled = true
		value.ZIndex = 23
		value.Parent = frame
		return { Frame = frame, Value = value }
	end
	local xpChip = chip(1, "cyan", UiConfig.Icons.XpBoost)
	local damageChip = chip(2, "red", UiConfig.HudArt.SkillIcon)
	local levelChip = chip(3, "green", UiConfig.Icons.Star)
	local gearChip = chip(4, "gray", WindConfig.Art.GearIcon)
	local scrapChip = chip(5, "orange", WindConfig.Art.ScrapIcon)
	local reset = Style.heavy("Reset", "BACK TO LEVEL 1", 20)
	reset.TextColor3 = Color3.fromRGB(200, 200, 215)
	reset.Position = UDim2.fromOffset(18, 438)
	reset.Size = UDim2.fromOffset(W - 36, 24)
	reset.ZIndex = 21
	reset.Parent = window
	local confirmHit, confirmText = Style.artButton("Confirm", hudArt.Evolve, "REBIRTH!", UDim2.fromOffset(380, 72), 36)
	confirmHit.AnchorPoint = Vector2.new(0.5, 1)
	confirmHit.Position = UDim2.new(0.5, 0, 1, -16)
	confirmHit.ZIndex = 21
	confirmText.ZIndex = 23
	confirmText.Size = UDim2.new(1, 0, 1, -6)
	confirmHit.Parent = window
	Motion.accent(Style.rebirthDecor(confirmHit, 58), UiConfig.Motion.ArrowTurn)
	local gleam = Motion.gleam(confirmText)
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
		local _, coachingGears = Onboarding.rebirthReward(
			rebirths,
			rebirths + 1,
			OnboardingConfig.FirstRebirthScrap,
			OnboardingConfig.SecondRebirthGears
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
		local opensObjects = r + 1 == WindConfig.UnlockRebirths
		hero.Image = (if unlocked then UiConfig.FormIcons[unlocked] else nil) or UiConfig.Icons.Rebirth
		local names = {}
		if unlocked then
			table.insert(names, string.upper(unlocked))
		end
		if opensObjects then
			table.insert(names, "OBJECTS")
		end
		prize.Text = if #names > 0 then `NEW: {table.concat(names, " + ")}!` else `REBIRTH {r + 1}`
		xpChip.Value.Text = `{Tornado.xpBonusText(cfg, r + 1)}x`
		damageChip.Value.Text = string.format("%.1fx", 1 + cfg.Rebirth.DamageBonus * (r + 1))
		levelChip.Value.Text = if r + 1 >= Tornado.maxRebirths(cfg) then "NO LIMIT" else `LV {toMax}`
		gearChip.Value.Text = `+{gain}`
		gearChip.Frame.Visible = gain > 0
		-- o Scrap que o servidor vai dar neste rebirth (mesma conta)
		local scrap =
			Onboarding.rebirthReward(r, r + 1, OnboardingConfig.FirstRebirthScrap, OnboardingConfig.SecondRebirthGears)
		scrapChip.Value.Text = `+{scrap}`
		scrapChip.Frame.Visible = scrap > 0
		local altura = H
		local area = gui.AbsoluteSize
		local full = math.min(1, (area.X - 16) / W, (area.Y - 16) / altura)
		panel.Fit(Style.compact(full, UiConfig.WindowFloor))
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
			num("GroupXp"),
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
			actionText.TextSize = math.min(actionHit.Size.Y.Offset * 0.68, if evolve then 52 else 46)
		end
		arrows.Visible = not evolve and not compact
		if not rebirth then
			window.Visible = false
		end
		layout()
	end
	window:GetPropertyChangedSignal("Visible"):Connect(refresh)
	task.spawn(function()
		while gui.Parent do
			task.wait(5)
			refresh() -- o evento ADMIN acaba sem avisar
		end
	end)
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(refresh)
	for _, name in { "BuffXp", "PerkXp", "FriendXp", "GroupXp", "WindXp" } do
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
			HudFx.react(xpBar.Root)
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
		for player, v in visuals do
			if v.Level > 0 then
				resize(v, v.Level, v.Rebirths, player:GetAttribute(TornadoSkinConfig.Attribute))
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
