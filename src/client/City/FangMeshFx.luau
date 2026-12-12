--!strict
-- Presa de obsidiana de malha do Fang Storm (números em Config/FangMeshFxConfig): corpo com a paleta, arestas Neon
-- roxas, rachaduras e estilhaços que balançam atrás. Só aparência, sem física. Sem Corpo e Arestas no place, new
-- devolve nil e o SkillLooks (builders.Fang) usa a presa antiga.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.FangMeshFxConfig)
local FangMesh = require(Shared.Logic.FangMesh)
local Options = require(script.Parent.Parent.Options)

local FangMeshFx = {}

type Piece = { Part: MeshPart, Base: Vector3, Name: string }

export type State = {
	Folder: Folder,
	Pieces: { Piece },
	Low: boolean,
}

local function source(name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = assets and assets:FindFirstChild(Config.Prefix .. name)
	if found and found:IsA("MeshPart") then
		return found
	end
	return nil
end

function FangMeshFx.new(parent: Instance): State?
	for name, cfg in Config.Pieces do
		if not cfg.Optional and source(name) == nil then
			return nil
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "FangMesh"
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
		part.Material = Enum.Material[cfg.Material]
		part.TextureID = if cfg.Textured then Config.Texture else ""
		part.Color = Color3.fromRGB(cfg.Color[1], cfg.Color[2], cfg.Color[3])
		part.Transparency = cfg.Transparency
		part.Parent = folder
		table.insert(pieces, { Part = part, Base = src.Size, Name = name })
	end
	folder.Parent = parent
	return { Folder = folder, Pieces = pieces, Low = low }
end

-- look: CFrame na ponta da presa, -Z = frente da órbita; len: comprimento da presa (studs); t/index: tempo e nº da presa
function FangMeshFx.update(state: State, look: CFrame, len: number, t: number, index: number)
	local k = FangMesh.scale(len, Config.ModelLength)
	local reduced = GuiService.ReducedMotionEnabled
	local sx, sy, sz = FangMesh.axisScale(k, Config.Squash)
	-- centro do corpo meio comprimento atrás da ponta; Yaw leva a ponta da malha (-X) para a frente
	local base = look * CFrame.new(0, 0, len * 0.5) * CFrame.Angles(0, math.rad(Config.Yaw + Config.FlipYaw), 0)
	-- Roll deita a lâmina em volta do comprimento (X da malha): curva e largura no plano horizontal, espessura na vertical
	local roll = CFrame.Angles(math.rad(Config.Roll), 0, 0)
	for _, piece in state.Pieces do
		local cfg = Config.Pieces[piece.Name]
		local o = cfg.Offset
		local cf = base
		if cfg.Bob > 0 then
			-- balanço na vertical do mundo (antes do Roll)
			cf *= CFrame.new(0, FangMesh.bob(t, index, cfg.Bob, cfg.BobSpeed, reduced) * k, 0)
		end
		cf *= roll * CFrame.new(o[1] * sx, o[2] * sy, o[3] * sz)
		if cfg.Bob > 0 then
			cf *= CFrame.Angles(FangMesh.spin(t, index, cfg.Spin, reduced), 0, 0)
		end
		piece.Part.Size = Vector3.new(piece.Base.X * sx, piece.Base.Y * sy, piece.Base.Z * sz)
		piece.Part.CFrame = cf
	end
end

function FangMeshFx.destroy(state: State)
	state.Folder:Destroy()
end

return FangMeshFx
