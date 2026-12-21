--!strict

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

assert(RunService:IsClient(), "AshfallGrade deve ser usado apenas no cliente")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AmbientConfig = require(Shared.Config.AmbientConfig)
local Config = require(Shared.Config.AshfallFxConfig).Grade
local QualityTier = require(script.Parent.QualityTier)
local Options = require(script.Parent.Parent.Options)

local AshfallGrade = {}

local RESTORE_STEP = "AshfallGradeRestoreCamera"
local RENDER_STEP = "AshfallGradeRender"
local CAMERA_PRIORITY = Enum.RenderPriority.Camera.Value

local WHITE = Color3.new(1, 1, 1)

type Sample = {
	weight: number,
	updatedAt: number,
}

type Scalar = {
	base: number,
	written: number?,
	weight: number,
}

type AtmosphereState = {
	instance: Atmosphere,
	density: Scalar,
	haze: Scalar,
	startDistance: Scalar?,
}

local samples: { [any]: Sample } = {}
local strength = 0
local bound = false

local atmosphereState: AtmosphereState? = nil
local correction: ColorCorrectionEffect? = nil
local blur: BlurEffect? = nil

local wind: Sound? = nil
local regionEQ: EqualizerSoundEffect? = nil
local bedEQ: EqualizerSoundEffect? = nil

local shakeCamera: Camera? = nil
local shakeBase = CFrame.identity
local shakeWritten = CFrame.identity

local function readOptions(): (boolean, boolean, boolean)
	return Options.fxScale() > 0, QualityTier.current().Name == "Low", GuiService.ReducedMotionEnabled
end

local function newScalar(): Scalar
	return {
		base = 0,
		written = nil,
		weight = -1,
	}
end

local function nextValue(field: Scalar, current: number, target: number, weight: number): number?
	if weight <= 0 then
		if field.written ~= nil and current == field.written and current ~= field.base then
			return field.base
		end

		return nil
	end

	-- Cada propriedade acompanha sua própria base, inclusive durante a transição.
	if current ~= field.written then
		field.base = current
	elseif field.weight == weight then
		return nil
	end

	field.weight = weight
	return field.base + (target - field.base) * weight
end

local function applyStartDistance(atmosphere: Atmosphere, field: Scalar, weight: number)
	-- A disponibilidade desta propriedade depende da versão do cliente.
	local object = atmosphere :: any
	local current: number = object.StartDistance
	local safeStart = math.max(Config.StartDistance, if current == field.written then field.base else current)
	local value = nextValue(field, current, safeStart, weight)

	if value ~= nil then
		object.StartDistance = value
		field.written = object.StartDistance
	end
end

local function applyAtmosphere(state: AtmosphereState, weight: number)
	local atmosphere = state.instance

	local density = nextValue(state.density, atmosphere.Density, Config.Density, weight)
	if density ~= nil then
		atmosphere.Density = density
		state.density.written = atmosphere.Density
	end

	local haze = nextValue(state.haze, atmosphere.Haze, Config.Haze, weight)
	if haze ~= nil then
		atmosphere.Haze = haze
		state.haze.written = atmosphere.Haze
	end

	local distance = state.startDistance
	if distance ~= nil then
		local supported = pcall(applyStartDistance, atmosphere, distance, weight)
		if not supported then
			state.startDistance = nil
		end
	end
end

local function updateAtmosphere(weight: number)
	local current = if weight > 0 then Lighting:FindFirstChildOfClass("Atmosphere") else nil
	local state = atmosphereState

	if state ~= nil and state.instance ~= current then
		-- O mapa pode trocar ou desparentear a Atmosphere durante o efeito.
		applyAtmosphere(state, 0)
		atmosphereState = nil
		state = nil
	end

	if current == nil then
		return
	end

	if state == nil then
		state = {
			instance = current,
			density = newScalar(),
			haze = newScalar(),
			startDistance = newScalar(),
		}
		atmosphereState = state
	end

	applyAtmosphere(state, weight)
end

local function updateCorrection(weight: number)
	local effect = correction

	if effect ~= nil and (weight <= 0 or effect.Parent ~= Lighting) then
		effect:Destroy()
		correction = nil
		effect = nil
	end

	if weight <= 0 then
		return
	end

	if effect == nil then
		effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "AshfallGrade"
		effect.Brightness = 0
		correction = effect
	end

	effect.Contrast = Config.Contrast * weight
	effect.Saturation = Config.Saturation * weight
	effect.TintColor = WHITE:Lerp(Config.Tint, weight)

	if effect.Parent == nil then
		effect.Parent = Lighting
	end
end

local function updateBlur(weight: number)
	local effect = blur

	if effect ~= nil and (weight <= 0 or effect.Parent ~= Lighting) then
		effect:Destroy()
		blur = nil
		effect = nil
	end

	if weight <= 0 then
		return
	end

	if effect == nil then
		effect = Instance.new("BlurEffect")
		effect.Name = "AshfallBlur"
		blur = effect
	end

	effect.Size = Config.Blur * weight

	if effect.Parent == nil then
		effect.Parent = Lighting
	end
end

local function updateWind(weight: number)
	local sound = wind

	if sound ~= nil and (weight <= 0 or sound.Parent ~= SoundService) then
		sound:Destroy()
		wind = nil
		sound = nil
	end

	if weight <= 0 then
		return
	end

	local volume = Config.WindVolume * Options.volume("Wind") * weight

	if sound == nil then
		sound = Instance.new("Sound")
		sound.Name = "AshfallWind"
		sound.SoundId = AmbientConfig.Wind.Asset
		sound.Looped = true
		sound.PlaybackSpeed = Config.WindSpeed
		sound.Volume = volume
		sound.Parent = SoundService

		wind = sound
		sound:Play()
	else
		sound.Volume = volume
	end
end

local function updateEqualizer(
	name: "AmbientRegion" | "AmbientBed",
	owned: EqualizerSoundEffect?,
	weight: number
): EqualizerSoundEffect?
	local source = if weight > 0 then SoundService:FindFirstChild(name) else nil

	if source == nil or not source:IsA("Sound") then
		if owned ~= nil then
			owned:Destroy()
		end

		return nil
	end

	if owned ~= nil and owned.Parent ~= source then
		owned:Destroy()
		owned = nil
	end

	local effect = owned

	if effect == nil then
		effect = Instance.new("EqualizerSoundEffect")
		effect.Name = "AshfallEQ"
		effect.LowGain = 0
	end

	effect.HighGain = Config.HighGain * weight
	effect.MidGain = Config.MidGain * weight

	if effect.Parent == nil then
		effect.Parent = source
	end

	return effect
end

local function restoreShake()
	local camera = shakeCamera
	shakeCamera = nil

	-- Uma escrita posterior pertence ao controlador que a realizou.
	if camera ~= nil and camera.CFrame == shakeWritten then
		camera.CFrame = shakeBase
	end
end

local function applyShake(camera: Camera, now: number, weight: number)
	if weight <= 0 or not Options.get().Shake or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end

	local player = Players.LocalPlayer
	if player ~= nil and player.CameraMode == Enum.CameraMode.LockFirstPerson then
		return
	end

	local base = camera.CFrame
	if (camera.Focus.Position - base.Position).Magnitude <= Config.FirstPersonDistance then
		return
	end

	local time = now * Config.ShakeFrequency
	local amplitude = Config.ShakeAngle * weight

	local pitch = math.noise(time, 13.7, 2.1) * amplitude
	local yaw = math.noise(31.4, time, 7.8) * amplitude * 0.75
	local roll = math.noise(5.3, 19.6, time) * amplitude * 0.45

	shakeBase = base
	camera.CFrame = base * CFrame.Angles(pitch, yaw, roll)
	shakeWritten = camera.CFrame
	shakeCamera = camera
end

local function maximumWeight(now: number): number
	local maximum = 0

	for key, sample in samples do
		if now - sample.updatedAt >= Config.StaleSeconds then
			samples[key] = nil
		elseif sample.weight > maximum then
			maximum = sample.weight
		end
	end

	return maximum
end

local function dispose()
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(RESTORE_STEP)
		RunService:UnbindFromRenderStep(RENDER_STEP)
	end

	restoreShake()
	shakeBase = CFrame.identity
	shakeWritten = CFrame.identity

	strength = 0
	table.clear(samples)

	updateAtmosphere(0)
	updateCorrection(0)
	updateBlur(0)
	updateWind(0)

	regionEQ = updateEqualizer("AmbientRegion", regionEQ, 0)
	bedEQ = updateEqualizer("AmbientBed", bedEQ, 0)
end

local function render(dt: number)
	-- Também cobre o primeiro quadro após uma vinculação tardia.
	restoreShake()

	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local enabled, low, reducedMotion = readOptions()

	local target = maximumWeight(now)
	if camera == nil or camera.CameraType == Enum.CameraType.Scriptable or not enabled then
		target = 0
	end

	local rate = if target > strength then Config.FadeIn else Config.FadeOut
	local alpha = 1 - math.exp(-rate * math.max(dt, 0))

	strength += (target - strength) * alpha

	if math.abs(target - strength) <= Config.Snap then
		strength = target
	end

	if strength <= 0 then
		if target <= 0 then
			dispose()
		end

		return
	end

	updateAtmosphere(strength)
	updateCorrection(strength)
	updateBlur(if low or reducedMotion then 0 else strength)
	local audioWeight = if Options.volume("Wind") > 0 then strength else 0
	updateWind(audioWeight)

	regionEQ = updateEqualizer("AmbientRegion", regionEQ, audioWeight)
	bedEQ = updateEqualizer("AmbientBed", bedEQ, audioWeight)

	if camera ~= nil and not reducedMotion then
		applyShake(camera, now, strength)
	end
end

local function bind()
	if bound then
		return
	end

	bound = true

	-- Retira o deslocamento anterior antes da câmera e do FeedbackShake.
	RunService:BindToRenderStep(RESTORE_STEP, CAMERA_PRIORITY - 2, restoreShake)
	RunService:BindToRenderStep(RENDER_STEP, CAMERA_PRIORITY + 2, render)
end

function AshfallGrade.set(key: any, weight: number)
	if key == nil or key ~= key then
		return
	end

	if type(weight) ~= "number" or weight ~= weight or weight <= 0 or weight == math.huge then
		samples[key] = nil
		return
	end

	if not bound then
		local enabled = readOptions()
		if not enabled or Workspace.CurrentCamera == nil then
			return
		end
	end

	local bounded = math.clamp(weight, 0, 1)
	local now = os.clock()
	local sample = samples[key]

	if sample ~= nil then
		sample.weight = bounded
		sample.updatedAt = now
	else
		samples[key] = {
			weight = bounded,
			updatedAt = now,
		}
	end

	bind()
end

function AshfallGrade.release(key: any)
	if key == nil or key ~= key then
		return
	end

	samples[key] = nil
end

return AshfallGrade
