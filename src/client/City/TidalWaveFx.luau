--!strict
-- Onda do Tidal Surge (malha v3, uma peça): nasce pequena, cresce, avança com a zona de dano e some. Boca/túnel para a frente.
-- Só aparência, sem física (Anchored, sem colisão/query/toque). Chamado por SkillFx.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.TidalWaveFxConfig)
local TidalWave = require(Shared.Logic.TidalWave)

local TidalWaveFx = {}

export type Wave = { Part: MeshPart, Base: Vector3 }

-- nil se a malha ainda não está no place (aí o SkillFx usa o visual antigo)
function TidalWaveFx.new(parent: Instance): Wave?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local source = assets and assets:FindFirstChild(Config.Mesh)
	if source == nil or not source:IsA("MeshPart") then
		return nil
	end
	local part = source:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	if Config.Texture ~= "" then
		part.TextureID = Config.Texture
	end
	part.Parent = parent
	return { Part = part, Base = source.Size }
end

-- center: chão no meio da zona. dx, dz: direção em que a onda anda (a boca do túnel, -Z da malha, aponta para lá).
function TidalWaveFx.update(
	wave: Wave,
	center: Vector3,
	dx: number,
	dz: number,
	radius: number,
	t: number,
	duration: number
)
	local reduced = GuiService.ReducedMotionEnabled
	local grow = TidalWave.scale(
		t,
		duration,
		Config.RiseSeconds,
		Config.SinkSeconds,
		if reduced then 1 else Config.StartScale,
		Config.EndScale
	)
	local size = wave.Base * (radius * Config.SpanRadii / wave.Base.X * grow)
	local out = math.clamp((duration - t) / Config.SinkSeconds, 0, 1)
	local bob = if reduced then 0 else math.sin(t * 5) * Config.Bob * size.Y
	local y = size.Y / 2 + bob - (1 - out) * Config.SinkDepth * size.Y
	wave.Part.Size = size
	wave.Part.CFrame = CFrame.new(center + Vector3.new(0, y, 0)) * CFrame.Angles(0, TidalWave.yaw(dx, dz), 0)
end

function TidalWaveFx.destroy(wave: Wave)
	wave.Part:Destroy()
end

return TidalWaveFx
