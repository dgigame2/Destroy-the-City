--!strict
-- Coral de malha do Coral Crush (skill do Reefbreaker; números em Config/CoralMeshFxConfig): brota do chão por
-- fases (rochas, coral central, corais laterais, discos, detalhes), cada peça crescendo a partir da base, e nos
-- últimos instantes afunda e encolhe. Só aparência, sem física. Sem as malhas no place, new devolve nil e o
-- SkillFx usa o coral de Parts (ReefCoralFx).

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.CoralMeshFxConfig)
local CoralMesh = require(Shared.Logic.CoralMesh)
local Options = require(script.Parent.Parent.Options)
local ReefCoralFx = require(script.Parent.ReefCoralFx)
local FloorConfig = require(Shared.Config.ReefCoralFxConfig).Floor

local CoralMeshFx = {}

type Piece = { Part: MeshPart, Base: Vector3, Name: string }

export type State = {
	Folder: Folder,
	Pieces: { Piece },
	Floor: ReefCoralFx.Floor,
}

local function source(name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = assets and assets:FindFirstChild(Config.Prefix .. name)
	if found and found:IsA("MeshPart") then
		return found
	end
	return nil
end

function CoralMeshFx.new(parent: Instance): State?
	for name, cfg in Config.Pieces do
		if not cfg.Optional and source(name) == nil then
			return nil
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "CoralMesh"
	local low = Options.fxScale() < Config.LowFx
	local pieces: { Piece } = {}
	for name, cfg in Config.Pieces do
		local src = source(name)
		if src == nil or (low and cfg.Optional) then
			continue
		end
		local part = src:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = false
		part.Material = Enum.Material[Config.Material]
		part.TextureID = Config.Texture
		part.Color = Color3.new(1, 1, 1)
		part.Transparency = 1
		part.Parent = folder
		table.insert(pieces, { Part = part, Base = src.Size, Name = name })
	end
	folder.Parent = parent
	return { Folder = folder, Pieces = pieces, Floor = ReefCoralFx.newFloor(folder, low) }
end

-- center: chão no meio da zona; radius: raio atual da zona; t/duration: tempo da skill; (dx, dz): direção do Q
function CoralMeshFx.update(
	state: State,
	center: Vector3,
	radius: number,
	t: number,
	duration: number,
	dx: number,
	dz: number
)
	local aim = Vector3.new(dx, 0, dz)
	-- -Z local = direção do Q, então a frente (+Z) olha para quem soltou (igual ao ReefCoralFx)
	local frame = if aim.Magnitude > 0.01 then CFrame.lookAt(center, center + aim) else CFrame.new(center)
	frame *= CFrame.Angles(0, math.rad(Config.Yaw), 0)
	ReefCoralFx.updateFloor(state.Floor, frame, radius, t, duration)
	local reduced = GuiService.ReducedMotionEnabled
	local fit = CoralMesh.fit(radius, Config.ModelRadius)
	local sink = if reduced then 0 else CoralMesh.closing(t, duration, Config.SinkSeconds)
	for _, piece in state.Pieces do
		local cfg = Config.Pieces[piece.Name]
		local last = piece.Name == "Galhos_Central"
		local depth = if last then Config.LastBranchSink else Config.SinkDepth
		local base = frame * CFrame.new(0, (Config.Height - depth * sink) * fit, 0)
		if last then
			base *= CFrame.Angles(0, 0, math.rad(Config.LastBranchTilt) * sink)
		end
		local shrink = if last then Config.LastBranchShrink else Config.Shrink
		local f = CoralMesh.scale(
			t - FloorConfig.Delay,
			duration - FloorConfig.Delay,
			cfg,
			Config.Overshoot,
			Config.SinkSeconds,
			shrink,
			reduced
		)
		local s = fit * f
		if s <= 0.001 then
			piece.Part.Transparency = 1
			continue
		end
		piece.Part.Transparency = 0
		piece.Part.Size = piece.Base * s
		-- a malha foi recentrada na própria caixa: desloca o centro para crescer a partir da base
		piece.Part.CFrame = base * CFrame.new(cfg.Offset[1] * s, cfg.Offset[2] * s, cfg.Offset[3] * s)
	end
end

function CoralMeshFx.destroy(state: State)
	local folder = state.Folder
	ReefCoralFx.releaseFloor(state.Floor)
	for _, piece in state.Pieces do
		local part = piece.Part
		if piece.Name == "Galhos_Central" and part.Transparency < 1 then
			TweenService:Create(part, TweenInfo.new(Config.LastBranchFade), { Transparency = 1 }):Play()
		else
			part:Destroy()
		end
	end
	Debris:AddItem(folder, Config.LastBranchFade)
end

return CoralMeshFx
