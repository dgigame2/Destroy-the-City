--!strict
-- Visual da Vortex Slam: sucção em espiral e, no fim, uma rajada de ar em anel
-- e destroços. Só peças simples, sem física. Chamado por SkillFx.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.VortexSlamFxConfig)
local PullCycle = require(Shared.Logic.PullCycle)
local QualityConfig = require(Shared.Config.QualityConfig)
local QualityTier = require(script.Parent.QualityTier)
local VisualModels = require(script.Parent.VisualModels)

local VortexSlamFx = {}

local SLATE = Color3.fromRGB(74, 85, 104)
local AMBER = Color3.fromRGB(180, 83, 9)

local function detail(n: number): number
	local low = QualityTier.current() == QualityConfig.Tiers.Low
	return math.max(math.floor(n * (if low then Config.LowDetail else 1)), 3)
end

local function make(parent: Instance, class: string, size: Vector3, color: Color3, material: Enum.Material?): BasePart
	local p = Instance.new(class) :: BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function polar(c: Vector3, a: number, d: number, y: number): Vector3
	return c + Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
end

local function newFolder(parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = "VortexSlam"
	f.Parent = parent
	return f
end

local function debrisPart(folder: Instance, board: boolean, k: number): BasePart
	if board then
		return make(folder, "Part", Vector3.new(6.5, 0.6, 1.7) * k, AMBER, Enum.Material.WoodPlanks)
	end
	local s = (0.8 + math.random() * 1.2) * k
	return make(folder, "Part", Vector3.new(s, s * 0.8, s * 1.1), SLATE)
end

---------------------------------------------------------------------- sucção

export type Suction = {
	Folder: Folder,
	Rings: { { Part: BasePart, Aspect: number, Width: number, Phase: number, Height: number, Transparency: number } },
	Debris: { { Part: BasePart, Angle: number, Offset: number } },
}

function VortexSlamFx.newSuction(parent: Instance): Suction
	local cfg = Config.Suction
	local folder = newFolder(parent)
	-- rastros no chão: peças do próprio funil achatadas (mesma cor e mesmas faces do tornado)
	local rings = {}
	local model = VisualModels.clone(cfg.Model)
	if model then
		for i, spec in cfg.Rings do
			local source = model:FindFirstChild(spec.Piece)
			if source and source:IsA("BasePart") then
				local part = source:Clone()
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				part.Transparency = spec.Transparency
				part.Parent = folder
				table.insert(rings, {
					Part = part,
					Aspect = source.Size.Z / source.Size.X,
					Width = spec.Width,
					Phase = spec.Phase,
					Transparency = spec.Transparency,
					Height = 0.3 + i * 0.1, -- alturas diferentes para não piscar
				})
			end
		end
		model:Destroy()
	end
	local debris = {}
	local boards = detail(cfg.Boards)
	for i = 1, boards + detail(cfg.Rocks) do
		local board = i <= boards
		table.insert(debris, { Part = debrisPart(folder, board, 1), Angle = i * 2.4, Offset = math.random() })
	end
	return { Folder = folder, Rings = rings, Debris = debris }
end

function VortexSlamFx.updateSuction(s: Suction, center: Vector3, radius: number, t: number)
	local cfg = Config.Suction
	local k = radius / cfg.BaseRadius
	for i, ring in s.Rings do
		-- nasce na borda e é engolido pelo centro, girando mais enquanto entra
		local along, seen = PullCycle.at(t, cfg.Pass, i / #s.Rings, cfg.FadeIn, cfg.FadeOut)
		local width = radius * ring.Width * (1 - cfg.Squeeze * along)
		ring.Part.Size = Vector3.new(width, 0.4, width * ring.Aspect)
		ring.Part.CFrame = CFrame.new(center + Vector3.new(0, ring.Height, 0))
			* CFrame.Angles(0, ring.Phase - t * cfg.Spin - along * cfg.Turn, 0)
		ring.Part.Transparency = 1 - (1 - ring.Transparency) * seen
	end
	for _, d in s.Debris do
		local along, seen = PullCycle.at(t, cfg.Pass, d.Offset, cfg.FadeIn, cfg.FadeOut) -- 0 = borda, 1 = centro
		local a = d.Angle + along * cfg.Turn
		d.Part.CFrame = CFrame.new(polar(center, a, radius * (1 - 0.8 * along), 1.4 + along * along * 3 * k))
			* CFrame.Angles(0, -a + along * 3, along * 0.4)
		d.Part.Transparency = 1 - seen
	end
end

---------------------------------------------------------------------- batida e impacto

type Piece = { Part: BasePart, Angle: number, Reach: number, Lift: number, Size: number }

function VortexSlamFx.slam(parent: Instance, center: Vector3, radius: number)
	local cfg = Config.Slam
	local k = radius / cfg.BaseRadius
	local folder = newFolder(parent)

	-- rajada: um único anel liso (assets/blender/build_gust.py), com a mesma paleta do funil
	local gust: MeshPart? = nil
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local mesh = assets and assets:FindFirstChild(cfg.Gust.Mesh)
	local model = VisualModels.clone(Config.Suction.Model)
	if mesh and mesh:IsA("MeshPart") and model then
		local source = model:FindFirstChild("Wind")
		if source and source:IsA("MeshPart") then
			local part = mesh:Clone()
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			part.Color = Color3.new(1, 1, 1)
			part.TextureID = source.TextureID
			part.Size = Vector3.zero -- cresce no primeiro frame
			part.Parent = folder
			gust = part
		end
	end
	if model then
		model:Destroy()
	end

	local debris: { Piece } = {}
	local boards = detail(cfg.Boards)
	for i = 1, boards + detail(cfg.Rocks) do
		table.insert(debris, {
			Part = debrisPart(folder, i <= boards, k),
			Angle = i * 2.4,
			Reach = radius * (0.85 + math.random() * 0.4),
			Lift = (3 + math.random() * 9) * k,
			Size = 0,
		})
	end

	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t >= cfg.DebrisFade[2] or folder.Parent == nil then
			connection:Disconnect()
			folder:Destroy()
			return
		end
		-- a rajada anda até sumir: desacelera um pouco, mas chega na borda ainda em movimento
		local travel = math.min(t / cfg.Gust.Fade[2], 1)
		local open = travel * (1.5 - 0.5 * travel)
		local debrisFade = math.clamp((t - cfg.DebrisFade[1]) / (cfg.DebrisFade[2] - cfg.DebrisFade[1]), 0, 1)
		local gustFade = math.clamp((t - cfg.Gust.Fade[1]) / (cfg.Gust.Fade[2] - cfg.Gust.Fade[1]), 0, 1)
		if gust then
			local width = math.max(radius * cfg.Gust.Reach * open * cfg.Gust.Width, 1)
			local height = width * cfg.Gust.Height
			gust.Size = Vector3.new(width, height, width)
			gust.CFrame = CFrame.new(center + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, -t * cfg.Gust.Spin, 0)
			gust.Transparency = gustFade
		end
		local fly = math.min(t / (cfg.Expand * 2.2), 1)
		for _, p in debris do
			local height = 0.6 + p.Lift * 4 * fly * (1 - fly)
			p.Part.CFrame = CFrame.new(polar(center, p.Angle, p.Reach * fly, height))
				* CFrame.Angles(0, p.Angle + fly * 5, math.sin(fly * math.pi) * 1.5)
			p.Part.Transparency = debrisFade
		end
	end)
	folder.Destroying:Once(function()
		connection:Disconnect()
	end)
	-- garantia: some mesmo se o cliente parar de desenhar
	task.delay(cfg.DebrisFade[2] + 1, function()
		if folder.Parent ~= nil and folder.Parent:IsDescendantOf(Workspace) then
			folder:Destroy()
		end
	end)
end

return VortexSlamFx
