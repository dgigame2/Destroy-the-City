--!strict
-- Redemoinho da orb PAGA: fitas de vento da cor dela sobem girando em volta, com brilho no chão e faíscas.
-- Tudo mora numa peça invisível ("Swirl") filha do núcleo: some junto com a orb. Medidas em OrbConfig.Visual.Rare.Swirl
-- (frações do diâmetro da orb). Quem anima é o loop do OrbClient, por OrbSwirl.step.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OrbConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.OrbConfig)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local C = OrbConfig.Visual.Rare.Swirl
local WHITE = Color3.new(1, 1, 1)
local BEND = 4 / 3 * math.tan(C.Arc / 4) -- alça da curva que acompanha um arco de círculo

type Ribbon = { Tail: Attachment, Head: Attachment, Beam: Beam }
export type Swirl = {
	Part: BasePart,
	Diameter: number,
	Ribbons: { Ribbon },
}

local OrbSwirl = {}

local function glow(part: BasePart, color: Color3, diameter: number)
	local center = Instance.new("Attachment")
	local e = Instance.new("ParticleEmitter")
	e.Name = "Floor"
	e.Texture = OrbConfig.Visual.Halo.Texture
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.4
	e.LightInfluence = 0
	e.LockedToPart = true
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular -- deitado no chão
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.zero
	e.Speed = NumberRange.new(0.01)
	e.Lifetime = NumberRange.new(2)
	e.Rate = 1
	e.Size = NumberSequence.new(diameter * C.Floor)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = center
	center.Parent = part
end

local function sparks(part: BasePart, color: Color3, diameter: number, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Sparks"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(WHITE, color)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(12, 12)
	e.Speed = NumberRange.new(diameter * 0.5, diameter * 0.8)
	e.Lifetime = NumberRange.new(1.2, 1.9)
	e.RotSpeed = NumberRange.new(-180, 180)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, diameter * C.Spark),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Rate = rate
	e.Parent = part
end

-- floor = ponto do chão embaixo da orb
function OrbSwirl.new(core: BasePart, floor: Vector3, color: Color3, diameter: number): Swirl
	local tier = QualityTier.current().Name
	local part = Instance.new("Part")
	part.Name = "Swirl"
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Size = Vector3.new(diameter * C.RadiusLow * 2, 0.2, diameter * C.RadiusLow * 2)
	part.CFrame = CFrame.new(floor + Vector3.new(0, 0.3, 0))
	glow(part, color, diameter)

	local ribbons: { Ribbon } = {}
	-- movimento reduzido: só o brilho no chão
	if not GuiService.ReducedMotionEnabled then
		local rate = ((C.Sparks :: any)[tier] or 0) * Options.get().Effects / 100
		if rate > 0 then
			sparks(part, color, diameter, rate)
		end
		local colors = { color, color:Lerp(WHITE, 0.45), color, WHITE }
		for i = 1, (C.Ribbons :: any)[tier] or C.Ribbons.Low do
			local tail, head = Instance.new("Attachment"), Instance.new("Attachment")
			tail.Parent, head.Parent = part, part
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = tail, head
			beam.Color = ColorSequence.new(colors[(i - 1) % #colors + 1])
			beam.LightEmission = 0.1
			beam.LightInfluence = 0
			beam.FaceCamera = true
			beam.Segments = 12
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.4, 0.1),
				NumberSequenceKeypoint.new(0.9, 0),
				NumberSequenceKeypoint.new(1, 1),
			})
			beam.Parent = part
			table.insert(ribbons, { Tail = tail, Head = head, Beam = beam })
		end
	end
	local swirl = { Part = part, Diameter = diameter, Ribbons = ribbons }
	OrbSwirl.step(swirl, os.clock())
	part.Parent = core
	return swirl
end

-- ponto da volta, com o eixo X na direção do giro (é por ele que o Beam faz a curva)
local function place(at: Attachment, angle: number, r: number, y: number)
	local c, s = math.cos(angle), math.sin(angle)
	at.CFrame = CFrame.fromMatrix(Vector3.new(c * r, y, s * r), Vector3.new(-s, 0, c), Vector3.yAxis)
end

-- Cada fita sobe do chão ao topo e recomeça; nas pontas a largura é zero, então a volta não aparece.
function OrbSwirl.step(swirl: Swirl, t: number)
	local d, count = swirl.Diameter, #swirl.Ribbons
	for i, ribbon in swirl.Ribbons do
		local k = (t * C.Rise + i / count) % 1
		local angle = t * C.Spin + i * 2.4
		local r = d * (C.RadiusLow + (C.RadiusHigh - C.RadiusLow) * k)
		local beam = ribbon.Beam
		place(ribbon.Tail, angle, r, d * C.Height * k)
		place(ribbon.Head, angle + C.Arc, r, d * (C.Height * k + C.Slope))
		beam.CurveSize0 = r * BEND
		beam.CurveSize1 = r * BEND
		beam.Width0 = d * C.Width * math.sin(k * math.pi) * 0.4
		beam.Width1 = d * C.Width * math.sin(k * math.pi)
	end
end

return OrbSwirl
