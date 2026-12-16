--!strict
-- Cor/brilho da tela enquanto há Black Hole por perto. Cria ColorCorrection e Bloom PRÓPRIOS (nunca altera os de
-- Lighting nem Lighting.Ambient) e os apaga quando não há nenhuma fonte: não deixa nada para trás. Cada buraco é
-- uma fonte (set por chave); os pesos se juntam com 1 - produto(1 - w), então dois buracos não somam luz demais.
-- Fonte que para de ser atualizada some sozinha (jogador morreu/saiu no meio da skill).

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.BlackHoleFxConfig)
local BlackHole = require(Shared.Logic.BlackHole)
local QualityTier = require(script.Parent.QualityTier)

local Grade = {}

type Source = { Weight: number, Flash: number, Seen: number, Fade: number }

local sources: { [any]: Source } = {}
local cc: ColorCorrectionEffect? = nil
local bloom: BloomEffect? = nil
local conn: RBXScriptConnection? = nil

local function teardown()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if cc then
		cc:Destroy()
		cc = nil
	end
	if bloom then
		bloom:Destroy()
		bloom = nil
	end
end

local function apply()
	local weights, flash = {}, 0
	for _, s in sources do
		table.insert(weights, s.Weight * s.Fade)
		flash = math.max(flash, s.Flash * s.Fade)
	end
	local w = BlackHole.combine(weights)
	local g = Config.Grade
	if cc then
		cc.Brightness = g.Brightness * w + g.FlashBrightness * flash * w
		cc.Contrast = g.Contrast * w
		cc.Saturation = g.Saturation * w
		cc.TintColor = Color3.new(1, 1, 1):Lerp(g.Tint, w)
	end
	if bloom then
		bloom.Intensity = g.BloomIntensity * w
	end
end

local function step(dt: number)
	local now = os.clock()
	local g = Config.Grade
	for key, s in sources do
		local alive = now - s.Seen < g.Stale
		s.Fade = math.clamp(s.Fade + (if alive then dt else -dt) / g.FadeSeconds, 0, 1)
		if not alive and s.Fade <= 0 then
			sources[key] = nil
		end
	end
	if next(sources) == nil then
		teardown()
		return
	end
	apply()
end

local function ensure()
	if cc == nil then
		local effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "BlackHoleGrade"
		effect.Parent = Lighting
		cc = effect
	end
	if bloom == nil and QualityTier.current().Bloom then
		local effect = Instance.new("BloomEffect")
		effect.Name = "BlackHoleBloom"
		effect.Intensity = 0
		effect.Size = Config.Grade.BloomSize
		effect.Threshold = Config.Grade.BloomThreshold
		effect.Parent = Lighting
		bloom = effect
	end
	if conn == nil then
		conn = RunService.RenderStepped:Connect(step)
	end
end

-- weight 0..1 (energia x distância da câmera); flash 0..1 (clarão da implosão). Chame a cada frame enquanto o buraco existe.
function Grade.set(key: any, weight: number, flash: number)
	local s = sources[key]
	if s == nil then
		s = { Weight = 0, Flash = 0, Seen = 0, Fade = 0 }
		sources[key] = s
	end
	s.Weight, s.Flash, s.Seen = weight, flash, os.clock()
	ensure()
end

-- buraco acabou: sai com fade; se for o último, os efeitos são apagados
function Grade.release(key: any)
	local s = sources[key]
	if s then
		s.Seen = 0
	end
end

return Grade
