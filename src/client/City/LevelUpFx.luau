--!strict
-- Efeitos de subir de nível (Config/LevelUpFxConfig). TornadoClient manda e cuida do tamanho e do brilho do modelo.
--   start: partículas puxadas para o tornado e, no seu, som que sobe de tom.
--   burst: onda no chão, poeira e estouro na cor da forma; no seu, som, tremor, zoom e "LEVEL UP!".
-- Um efeito por tornado (TornadoClient não começa outro antes de este acabar). Tudo num passo só, ligado apenas enquanto há efeito.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ElementFxConfig = require(Shared.Config.ElementFxConfig)
local Config = require(Shared.Config.LevelUpFxConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local Tornado = require(Shared.Logic.Tornado)

local Feedback = require(script.Parent.Parent.Feedback)
local Options = require(script.Parent.Parent.Options)
local Style = require(script.Parent.Parent.Ui.Style)

local LevelUpFx = {}

local textCfg = Config.Text
local STEP = "LevelUpFx"
local ARCS = 4 -- fitas por onda (um quarto de volta cada)
local CURVE = 4 / 3 * math.tan(math.pi / 8)

type Arc = { Beam: Beam, A0: Attachment, A1: Attachment, Wave: number, Turn: number }
export type Fx = {
	Root: BasePart,
	Own: boolean,
	Quality: number, -- 0 = sem partículas
	Body: Part, -- acompanha o tornado
	Ground: Part, -- fica onde o tornado cresceu
	Pull: ParticleEmitter,
	Burst: ParticleEmitter,
	Dust: ParticleEmitter,
	Arcs: { Arc },
	Charge: Sound?,
	Radius: number,
	Height: number,
	Strength: Config.Strength,
	Age: number, -- segundos desde o burst (negativo = ainda contraindo)
	Gui: ScreenGui?,
	Label: Frame?,
}

local active: { [Fx]: boolean } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function host(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Parent = parent
	return part
end

local function emitter(parent: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rotation = NumberRange.new(0, 360)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.6, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = parent
	return e
end

local function amount(fx: Fx, n: number): number
	return if fx.Quality <= 0 then 0 else math.max(1, math.round(n * fx.Quality))
end

local function destroy(fx: Fx)
	active[fx] = nil
	if fx.Charge then
		fx.Charge:Destroy()
	end
	if fx.Gui then
		fx.Gui:Destroy()
	end
	fx.Body:Destroy()
	fx.Ground:Destroy()
	if next(active) == nil then
		RunService:UnbindFromRenderStep(STEP)
	end
end

local function moveWaves(fx: Fx)
	for _, arc in fx.Arcs do
		local t = (fx.Age - (arc.Wave - 1) * Config.WaveGap) / Config.Grow
		arc.Beam.Enabled = t > 0 and t < 1
		if arc.Beam.Enabled then
			local radius = fx.Radius * (0.4 + (fx.Strength.Reach - 0.4) * (1 - (1 - t) ^ 2))
			for i, at in { arc.A0, arc.A1 } do
				local a = arc.Turn + (i - 1) * math.pi / 2
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				-- a largura da fita segue o Y do ponto: quase deitada, com a frente um pouco erguida
				local wide = (out + Vector3.yAxis * 0.35).Unit
				at.CFrame = CFrame.fromMatrix(out * radius, Vector3.new(-out.Z, 0, out.X), wide)
			end
			arc.Beam.CurveSize0 = radius * CURVE
			arc.Beam.CurveSize1 = radius * CURVE
			local width = fx.Radius * Config.WaveWidth * (1 - t)
			arc.Beam.Width0, arc.Beam.Width1 = width, width
		end
	end
end

-- "LEVEL UP!" segue o topo do tornado, sem entrar embaixo da barra de XP, do EVOLVE ou do banner do tutorial.
local function moveText(fx: Fx, camera: Camera)
	local gui, box = fx.Gui, fx.Label
	if gui == nil or box == nil then
		return
	end
	local playerGui = gui.Parent :: Instance
	local top = 0
	local hud = playerGui:FindFirstChild("TornadoHud")
	local bar = hud and hud:FindFirstChild("XpBar")
	local tutorial = playerGui:FindFirstChild("TutorialBanner")
	local guide = playerGui:FindFirstChild("OrbStrip")
	for _, item in
		{
			guide and guide:FindFirstChild("Strip") or false,
			bar or false,
			bar and bar:FindFirstChild("Evolve") or false,
			tutorial and tutorial:FindFirstChildOfClass("Frame") or false,
		} :: { any }
	do
		if item and item:IsA("GuiObject") and item.Visible then
			top = math.max(top, item.AbsolutePosition.Y + item.AbsoluteSize.Y)
		end
	end
	if hud and hud:IsA("ScreenGui") then
		gui.Enabled = hud.Enabled -- janela aberta esconde o HUD: esconde junto
	end
	local area = gui.AbsoluteSize
	local point = camera:WorldToScreenPoint(fx.Root.Position + Vector3.yAxis * fx.Height)
	local half = box.AbsoluteSize.X / 2
	local x = if point.Z > 0 and area.X > half * 2 then math.clamp(point.X, half, area.X - half) else area.X / 2
	local y = if point.Z > 0 then point.Y - box.Size.Y.Offset else 0
	box.Position = UDim2.fromOffset(x, math.max(math.min(y, area.Y * textCfg.Lowest), top + textCfg.Gap))
end

local function step(dt: number)
	local camera = Workspace.CurrentCamera
	for fx in active do
		if fx.Root.Parent == nil and fx.Age >= 0 or fx.Body.Parent == nil then
			destroy(fx)
			continue
		end
		fx.Body.CFrame = fx.Root.CFrame * CFrame.new(0, fx.Height / 2, 0)
		if fx.Age < 0 then
			continue
		end
		fx.Age += dt
		moveWaves(fx)
		if fx.Own and camera then
			local zoom = LevelUp.punch(fx.Age / Config.Grow, Config.Attack) * fx.Strength.Zoom
			-- só na câmera normal: ela se recoloca todo frame; numa câmera parada o zoom se acumularia
			if
				zoom > 0
				and camera.CameraType == Enum.CameraType.Custom
				and Options.get().Shake
				and not GuiService.ReducedMotionEnabled
			then
				local distance = (camera.CFrame.Position - camera.Focus.Position).Magnitude
				camera.CFrame *= CFrame.new(0, 0, -distance * zoom)
			end
			moveText(fx, camera)
		end
		if fx.Age >= textCfg.Seconds then -- a duração do texto cobre as ondas e as partículas
			destroy(fx)
		end
	end
end

-- Duas linhas que saltam, ficam e somem sozinhas.
local function showText(fx: Fx, big: boolean, sub: string, subColor: Color3)
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local camera = Workspace.CurrentCamera
	if playerGui == nil or camera == nil then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "LevelUpText"
	gui.ResetOnSpawn = false
	local view = camera.ViewportSize
	local size = math.min(view.Y * textCfg.HeightShare, view.X * textCfg.WidthShare, textCfg.Max)
		* (if big then textCfg.Form else 1)
	local subSize = size * textCfg.Sub
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Size = UDim2.fromOffset(math.min(size * 7, view.X * 0.96), size + subSize)
	box.Parent = gui
	local pop = Instance.new("UIScale")
	pop.Parent = box
	local fade = TweenInfo.new(
		textCfg.Fade,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In,
		0,
		false,
		textCfg.Seconds - textCfg.Fade
	)
	local function line(text: string, y: number, h: number, color: Color3)
		local label = Style.heavy("Text", text, h)
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, h)
		label.TextScaled = true
		label.TextColor3 = color
		label.Parent = box
		TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
		end
	end
	line("LEVEL UP!", 0, size, rgb(textCfg.Color))
	line(sub, size, subSize, subColor)
	fx.Gui, fx.Label = gui, box
	gui.Parent = playerGui
	if not GuiService.ReducedMotionEnabled then
		pop.Scale = 0.2
		TweenService:Create(pop, TweenInfo.new(textCfg.Pop, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

-- formName: a forma para onde vai. r, h: raio e altura de agora. seconds: contração. visible = false: sem nada no
-- mundo (câmera dentro do tornado, ou longe).
function LevelUpFx.start(
	root: BasePart,
	own: boolean,
	formName: string,
	r: number,
	h: number,
	seconds: number,
	big: boolean,
	visible: boolean
): Fx
	local strength = if big then Config.Form else Config.Level
	local look = Config.Forms[formName]
	local body, ground = host("LevelUpBody", root), host("LevelUpGround", root)
	body.Size = Vector3.new(r * 3.2, h * 0.9, r * 3.2)
	local dustAt = Instance.new("Attachment")
	dustAt.Parent = ground
	local fx: Fx = {
		Root = root,
		Own = own,
		Quality = if visible then Options.fxScale() * (if own then 1 else Config.Others) else 0,
		Body = body,
		Ground = ground,
		Pull = emitter(body),
		Burst = emitter(body),
		Dust = emitter(dustAt),
		Arcs = {},
		Charge = nil,
		Radius = r,
		Height = h,
		Strength = strength,
		Age = -1,
		Gui = nil,
		Label = nil,
	}
	-- tudo que nasce na casca de uma esfera achatada e entra no tornado
	local pull = fx.Pull
	local life = math.min(seconds * 0.7, 0.4)
	pull.Texture = ElementFxConfig.Textures.Sparkle
	pull.Color = ColorSequence.new(rgb(look.Color), rgb(look.Tip))
	pull.LightEmission = 0.6
	pull.LockedToPart = true
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	pull.Lifetime = NumberRange.new(life)
	pull.Speed = NumberRange.new(r * 1.4 / life)
	pull.Size = NumberSequence.new(r * 0.16, r * 0.05)
	pull.Rate = amount(fx, strength.Pull) / math.max(seconds - life, 0.1)
	pull.Enabled = fx.Quality > 0
	task.delay(seconds - life, function() -- a última já chegou quando ele cresce
		pull.Enabled = false
	end)
	if own then
		local charge = Feedback.play("EvolveCharge", { NoNumber = true })
		fx.Charge = charge
		if charge then
			local rise = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(charge, rise, { PlaybackSpeed = Config.ChargePitch }):Play()
		end
	end
	if next(active) == nil then
		-- depois da câmera do Roblox e do tremor do Feedback
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, step)
	end
	active[fx] = true
	return fx
end

-- O tornado acabou de crescer: r, h, nível e forma novos. big = virou outra forma.
function LevelUpFx.burst(fx: Fx, r: number, h: number, level: number, form: Tornado.Form, big: boolean)
	local strength = if big then Config.Form else Config.Level
	local look = Config.Forms[form.Name]
	local color, tip = rgb(look.Color), rgb(look.Tip)
	for other in active do
		if other ~= fx and other.Root == fx.Root then
			destroy(other) -- resto do texto da subida anterior
		end
	end
	fx.Radius, fx.Height, fx.Strength, fx.Age = r, h, strength, 0
	fx.Pull.Enabled = false
	fx.Body.Size = Vector3.new(r, h * 0.7, r)
	fx.Ground.CFrame = CFrame.new(fx.Root.Position + Vector3.yAxis * r * 0.12)

	if fx.Quality > 0 then
		local burst = fx.Burst
		burst.Texture = (ElementFxConfig.Textures :: { [string]: string })[look.Texture]
		burst.Color = ColorSequence.new(tip, color)
		burst.LightEmission = look.Glow
		burst.Shape = Enum.ParticleEmitterShape.Sphere
		burst.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		burst.Lifetime = NumberRange.new(0.45, 0.8)
		burst.Speed = NumberRange.new(r * 1.8, r * 3.2)
		burst.Drag = 3
		burst.RotSpeed = NumberRange.new(-180, 180)
		burst.Acceleration = Vector3.yAxis * look.Rise * r
		burst.Size = NumberSequence.new(r * 0.4, r * 0.1)
		burst:Emit(amount(fx, strength.Burst))

		local dust = fx.Dust
		dust.Texture = ElementFxConfig.Textures.Smoke
		dust.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5))
		dust.EmissionDirection = Enum.NormalId.Front
		dust.SpreadAngle = Vector2.new(0, 180) -- leque deitado no chão
		dust.Lifetime = NumberRange.new(0.4, 0.65)
		dust.Speed = NumberRange.new(r * strength.Reach * 2.2, r * strength.Reach * 2.8)
		dust.Drag = 3
		dust.Size = NumberSequence.new(r * 0.3, r * 0.9)
		dust:Emit(amount(fx, strength.Dust))

		for wave = 1, strength.Waves do
			for i = 1, ARCS do
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Parent, a1.Parent = fx.Ground, fx.Ground
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = a0, a1
				beam.FaceCamera = false -- presa ao chão: anel liso, sem pontas nas emendas
				beam.Segments = 10
				beam.Color = ColorSequence.new(if wave == 1 then Color3.new(1, 1, 1) else color)
				beam.LightEmission = 0.4
				beam.LightInfluence = 0
				beam.Transparency = NumberSequence.new(0.25)
				beam.Enabled = false
				beam.Parent = fx.Ground
				table.insert(fx.Arcs, { Beam = beam, A0 = a0, A1 = a1, Wave = wave, Turn = i * math.pi / 2 })
			end
		end
	end

	if fx.Own then
		if fx.Charge then
			fx.Charge:Destroy()
			fx.Charge = nil
		end
		-- tornado maior treme mais (raiz: no fim fica ~3x, não 9x)
		local grown = math.sqrt(r / Tornado.radius(TornadoConfig :: Tornado.Config, 1))
		Feedback.play("Evolve", { NoNumber = true, Strength = grown * strength.Shake })
		if big then
			Feedback.play("FormChange", { NoNumber = true })
			Feedback.play("Crash", { NoNumber = true }) -- estrondo grave por baixo
		end
		showText(
			fx,
			big,
			if big then string.upper(form.Name) else `LV {level}`,
			if big then tip else Color3.new(1, 1, 1)
		)
	end
end

-- Interrompe antes do estouro (morreu, rebirth). Depois do estouro o efeito acaba sozinho.
function LevelUpFx.cancel(fx: Fx)
	if fx.Age < 0 then
		destroy(fx)
	end
end

return LevelUpFx
