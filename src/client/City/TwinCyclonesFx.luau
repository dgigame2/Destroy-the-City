--!strict
-- Visual extra dos Twin Cyclones (por cima das zonas de SkillFx): dois mini tornados IGUAIS ao do jogador
-- (mesmo modelo, giro e vento) em metade do tamanho, saindo do tornado, trilha da órbita no chão e um estouro
-- de vento num dos gêmeos. Só aparência, sem física.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.TwinCyclonesFxConfig)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local TornadoVfx = require(script.Parent.TornadoVfx)
local VisualModels = require(script.Parent.VisualModels)

local TwinCyclonesFx = {}

local AMBER = Color3.fromRGB(230, 126, 34)

type Mini = { Root: BasePart, Model: Model, Vfx: TornadoVfx.Vfx, Angle: number, Final: number, Spin: number }

export type State = {
	Folder: Folder,
	Path: BasePart?,
	PathAspect: number,
	Minis: { Mini },
	Last: number,
	Done: { [number]: boolean }, -- estouros que já aconteceram
}

local function fit(source: Instance?, transparency: number, parent: Instance): BasePart?
	if source == nil or not source:IsA("BasePart") then
		return nil
	end
	local p = source:Clone()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = transparency
	p.Parent = parent
	return p
end

local function newMini(folder: Folder, form: any, radius: number): Mini?
	local model = VisualModels.clone(Config.Mini.Model)
	local spin = if model then SpinModelConfig.Models[model.Name] else nil
	if model == nil or spin == nil then
		return nil
	end
	local root = Instance.new("Part")
	root.Name = "MiniTornado"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Transparency = 1
	root.Size = Vector3.one
	root.Parent = folder
	model.Parent = root
	-- mesma conta do tornado do jogador (altura = raio x Height da forma), só que na metade
	model:ScaleTo(model:GetScale() * (Config.Mini.Size * radius * form.Height) / model:GetExtentsSize().Y)
	local vfx = TornadoVfx.new(root, spin, false)
	local final = model:GetScale()
	TornadoVfx.resize(
		vfx,
		final,
		QualityTier.current().Particles * (Options.get().Effects / 100) * Config.Mini.Particles
	)
	return {
		Root = root,
		Model = model,
		Vfx = vfx,
		Angle = math.random() * math.pi * 2,
		Final = final,
		Spin = form.Spin,
	}
end

function TwinCyclonesFx.new(parent: Instance, radius: number): State
	local folder = Instance.new("Folder")
	folder.Name = "TwinCyclones"
	folder.Parent = parent
	local state: State = { Folder = folder, Path = nil, PathAspect = 1, Minis = {}, Last = os.clock(), Done = {} }
	local model = VisualModels.clone(Config.Path.Model)
	if model then
		local path = fit(model:FindFirstChild(Config.Path.Piece), 1, folder)
		if path then
			state.Path = path
			state.PathAspect = path.Size.Z / path.Size.X
		end
		model:Destroy()
	end
	local form = nil
	for _, f in TornadoConfig.Forms do
		if f.Name == Config.Mini.Model then
			form = f
		end
	end
	if form then
		for _ = 1, 2 do
			local mini = newMini(folder, form, radius)
			if mini then
				table.insert(state.Minis, mini)
			end
		end
	end
	return state
end

-- 0 = acabou de sair do tornado, 1 = já na órbita
function TwinCyclonesFx.detach(t: number): number
	local p = math.clamp(t / Config.Detach, 0, 1)
	return p * (2 - p)
end

function TwinCyclonesFx.scale(detach: number): number
	return Config.DetachScale + (1 - Config.DetachScale) * detach
end

local function burst(state: State, zone: { X: number, Z: number, R: number }, ground: number, center: Vector3)
	local cfg = Config.Burst
	local at = Vector3.new(zone.X, ground, zone.Z)
	local model = VisualModels.clone("Twin_Cyclones_Impact")
	if model then
		VisualModels.fitWidth(model, zone.R * cfg.Width)
		model:PivotTo(CFrame.new(at))
		model.Parent = state.Folder
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				local tween = TweenService:Create(p, TweenInfo.new(cfg.Seconds), { Transparency = 1 })
				tween:Play()
			end
		end
		game:GetService("Debris"):AddItem(model, cfg.Seconds + 0.1)
	end
	-- tábuas laranja voando para fora e empurradas para longe do tornado
	local away = (at - center) * Vector3.new(1, 0, 1)
	local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
	for i = 1, cfg.Boards do
		local board = Instance.new("Part")
		board.Anchored = true
		board.CanCollide = false
		board.CanQuery = false
		board.CanTouch = false
		board.CastShadow = false
		board.Material = Enum.Material.WoodPlanks
		board.Color = AMBER
		board.Size = Vector3.new(0.9, 0.12, 0.28) * zone.R * (0.35 + math.random() * 0.25)
		local a = i / cfg.Boards * math.pi * 2 + math.random()
		local out = (Vector3.new(math.cos(a), 0, math.sin(a)) + dir * 0.8) * zone.R * cfg.Fly * 0.5
		local start = at + Vector3.new(0, zone.R * 0.3, 0)
		board.CFrame = CFrame.new(start) * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
		board.Parent = state.Folder
		local goal = {
			CFrame = CFrame.new(start + out + Vector3.new(0, zone.R * 0.5, 0))
				* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
			Transparency = 1,
		}
		local tween = TweenService:Create(board, TweenInfo.new(cfg.Seconds * 1.6, Enum.EasingStyle.Quad), goal)
		tween.Completed:Once(function()
			board:Destroy()
		end)
		tween:Play()
	end
end

-- chamado todo frame. zones = zonas atuais (Skills.zones), center = onde está o dono, ground = altura do chão
function TwinCyclonesFx.update(
	state: State,
	zones: { { X: number, Z: number, R: number } },
	center: Vector3,
	ground: number,
	t: number,
	duration: number
)
	local cfg = Config
	local first = zones[1]
	if first == nil then
		return
	end
	local orbit = math.sqrt((first.X - center.X) ^ 2 + (first.Z - center.Z) ^ 2)
	local angle = math.atan2(first.Z - center.Z, first.X - center.X)
	local span = math.max(orbit * 2 * cfg.Path.Width, 1)
	local detach = TwinCyclonesFx.detach(t)

	local path = state.Path
	if path then
		local seen = math.min(t / cfg.Path.FadeIn, (duration - t) / cfg.Path.FadeOut, 1)
		path.Size = Vector3.new(span, cfg.Path.Height, span * state.PathAspect)
		path.CFrame = CFrame.new(center.X, ground + cfg.Path.Height / 2 + 0.1, center.Z)
			* CFrame.Angles(0, -angle + t * cfg.Path.Spin, 0)
		path.Transparency = 1 - (1 - cfg.Path.Transparency) * math.clamp(seen, 0, 1)
	end

	local now = os.clock()
	local dt = math.min(now - state.Last, 0.1)
	state.Last = now
	local particles = QualityTier.current().Particles * (Options.get().Effects / 100) * cfg.Mini.Particles
	for k, mini in state.Minis do
		local zone = zones[k]
		if zone then
			local at =
				Vector3.new(center.X + (zone.X - center.X) * detach, ground, center.Z + (zone.Z - center.Z) * detach)
			mini.Angle = (mini.Angle + dt * mini.Spin * math.pi * 2) % (math.pi * 4)
			if t < cfg.Detach + 0.1 then
				-- nasce pequeno e cresce até a metade do tornado enquanto sai de dentro dele
				local size = mini.Final * TwinCyclonesFx.scale(detach)
				mini.Model:ScaleTo(size)
				TornadoVfx.resize(mini.Vfx, size, particles)
			end
			TornadoVfx.update(mini.Vfx, mini.Model, CFrame.new(at), mini.Angle, dt, 0, 0, false)
		end
	end

	for i, fraction in cfg.Burst.At do
		if not state.Done[i] and t >= duration * fraction then
			state.Done[i] = true
			local zone = zones[(i - 1) % #zones + 1]
			local at = Vector3.new(center.X + (zone.X - center.X) * detach, 0, center.Z + (zone.Z - center.Z) * detach)
			burst(state, { X = at.X, Z = at.Z, R = zone.R }, ground, center)
		end
	end
end

function TwinCyclonesFx.destroy(state: State)
	for _, mini in state.Minis do
		TornadoVfx.destroy(mini.Vfx)
	end
	state.Folder:Destroy()
end

return TwinCyclonesFx
