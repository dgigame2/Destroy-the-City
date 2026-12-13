--!strict
-- Funil do Crosswind Collapse (Twin Vortex): UM dos dois tornados do modelo Twin_Vortex, isolado (só as peças dele),
-- com giro e vento (TornadoVfx) como no tornado do jogador. Um por zona (SkillLooks.builders.Crosswind).
-- Só aparência, sem colisão. Sem o modelo no place, new devolve nil e o SkillLooks usa o funil antigo de discos.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.CrosswindFxConfig)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local Options = require(script.Parent.Parent.Options)
local TornadoVfx = require(script.Parent.TornadoVfx)
local VisualModels = require(script.Parent.VisualModels)

local CrosswindFx = {}

export type Funnel = {
	Root: BasePart,
	Model: Model,
	Vfx: TornadoVfx.Vfx,
	Axis: Vector2, -- eixo do funil no modelo (unidades do modelo, x e z)
	Angle: number,
	Last: number,
	Seen: number, -- visibilidade aplicada por último (0..1)
	Unit: number, -- escala aplicada ao vento por último
	Base: { [BasePart]: number }, -- transparência original de cada peça
}

-- Def do modelo só com as peças deste funil e o Profile de UM funil (o do modelo soma os dois: raio - distância do eixo)
local function funnelDef(whole: SpinModelConfig.Model, pieces: { string }): (SpinModelConfig.Model, Vector2)
	local mine: { [string]: SpinModelConfig.Piece } = {}
	for _, name in pieces do
		mine[name] = whole.Pieces[name]
	end
	local origin = mine[pieces[1]].Origin
	local axis = math.abs(origin[1])
	local profile = {}
	for _, p in whole.Profile do
		table.insert(profile, { p[1], math.max(p[2] - axis, Config.MinRadius) })
	end
	return {
		Light = whole.Light,
		Tint = whole.Tint,
		DustColor = whole.DustColor,
		Height = whole.Height,
		Profile = profile,
		Pieces = mine,
	},
		Vector2.new(origin[1], origin[3])
end

local function quality(): number
	return Options.fxScale() * Config.Particles
end

-- index: zona (1 = funil A, 2 = funil B)
function CrosswindFx.new(parent: Instance, index: number): Funnel?
	local whole = SpinModelConfig.Models[Config.Model]
	local pick = Config.Funnels[(index - 1) % #Config.Funnels + 1]
	local model = VisualModels.clone(Config.Model)
	if whole == nil or model == nil then
		if model then
			model:Destroy()
		end
		return nil
	end
	local def, axis = funnelDef(whole, pick.Pieces)
	local root = Instance.new("Part")
	root.Name = "CrosswindFunnel"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Transparency = 1
	root.Size = Vector3.one
	root.Parent = parent
	local base: { [BasePart]: number } = {}
	for _, child in model:GetChildren() do
		if def.Pieces[child.Name] == nil then
			child:Destroy() -- peças do outro funil (e Debris)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			base[d] = d.Transparency
		end
	end
	model.Parent = root
	return {
		Root = root,
		Model = model,
		Vfx = TornadoVfx.new(root, def, false),
		Axis = axis,
		Angle = math.random() * math.pi * 2,
		Last = os.clock(),
		Seen = -1,
		Unit = 0,
		Base = base,
	}
end

-- 0 = invisível, 1 = cheio, conforme a fração (0..1) da duração da skill
function CrosswindFx.visible(progress: number): number
	local inn = math.clamp(progress / Config.FadeIn, 0, 1)
	local out = math.clamp((1 - progress) / Config.FadeOut, 0, 1)
	return math.min(inn, out)
end

-- chamado todo frame. at: chão no centro da zona. radius: raio da zona. progress: fração da duração
function CrosswindFx.update(f: Funnel, at: Vector3, radius: number, progress: number)
	local now = os.clock()
	local dt = math.min(now - f.Last, 0.1)
	f.Last = now
	local reduced = GuiService.ReducedMotionEnabled
	local seen = if reduced then 1 else CrosswindFx.visible(progress)
	local spin = if reduced then Config.ReducedSpin else 1
	f.Angle = (f.Angle + dt * Config.Spin * spin * math.pi * 2) % (math.pi * 4)
	local grow = if reduced then 1 else Config.GrowFrom + (1 - Config.GrowFrom) * seen
	-- unidade = studs por unidade do modelo (altura do funil = raio x Height)
	local unit = math.max(radius * Config.Height * grow / f.Vfx.Def.Height, 0.01)
	f.Model:ScaleTo(unit)
	if math.abs(unit - f.Unit) > f.Unit * 0.02 then
		f.Unit = unit
		TornadoVfx.resize(f.Vfx, unit, quality())
	end
	if math.abs(seen - f.Seen) > 0.01 then
		f.Seen = seen
		for part, orig in f.Base do
			part.Transparency = 1 - (1 - orig) * seen
		end
	end
	f.Root.CFrame = CFrame.new(at) -- as fitas de vento ficam presas na raiz
	-- as peças ficam deslocadas do eixo do funil (Origin): recua a base para o eixo cair em `at`
	local base = CFrame.new(at) * CFrame.new(-f.Axis.X * unit, 0, -f.Axis.Y * unit)
	TornadoVfx.update(f.Vfx, f.Model, base, f.Angle, dt, 0, 0, Options.fxScale() < Config.WindMinScale or seen <= 0)
end

function CrosswindFx.destroy(f: Funnel)
	TornadoVfx.destroy(f.Vfx)
	f.Root:Destroy()
end

return CrosswindFx
