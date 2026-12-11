--!strict
-- Visual da Inferno Spiral (skill do Firenado; números em Config/InfernoMiniFxConfig): um mini Firenado IGUAL
-- ao do jogador (mesmo modelo, giro e vento) em 85% do tamanho, seguindo a zona de dano. Sem o GroundFx no pé
-- (as placas dele ficavam no chão). Rastro: só riscos de cinza e brasas com as cores do chão do Firenado
-- (Config/GroundFxConfig), que somem sozinhos.
-- Só aparência, sem física. Sem o modelo no place, new devolve nil e SkillFx usa o visual antigo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.InfernoMiniFxConfig)
local GroundFxConfig = require(Shared.Config.GroundFxConfig)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local GroundMath = require(Shared.Logic.GroundFx)
local Options = require(script.Parent.Parent.Options)
local SkillLooks = require(script.Parent.SkillLooks)
local TornadoVfx = require(script.Parent.TornadoVfx)
local VisualModels = require(script.Parent.VisualModels)

local InfernoMiniFx = {}

export type State = {
	Folder: Folder,
	Root: BasePart,
	Model: Model,
	Vfx: TornadoVfx.Vfx,
	Contact: number, -- raio de contato do chão (studs), mesma conta do GroundFx
	Final: number,
	Spin: number,
	Angle: number,
	Last: number,
	NextDrop: number,
}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function quality(): number
	return Options.fxScale() * Config.Mini.Particles
end

-- radius: raio do tornado do jogador (o mesmo que o servidor manda no SkillFx)
function InfernoMiniFx.new(parent: Instance, radius: number): State?
	local name = Config.Mini.Model
	local model = VisualModels.clone(name)
	local spin = SpinModelConfig.Models[name]
	local form = nil
	for _, f in TornadoConfig.Forms do
		if f.Name == name then
			form = f
		end
	end
	if model == nil or spin == nil or form == nil then
		if model then
			model:Destroy()
		end
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "InfernoMini"
	folder.Parent = parent
	local root = Instance.new("Part")
	root.Name = "MiniFirenado"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Transparency = 1
	root.Size = Vector3.one
	root.Parent = folder
	model.Parent = root
	-- mesma conta do tornado do jogador (altura = raio x Height da forma), em Mini.Size
	model:ScaleTo(model:GetScale() * (Config.Mini.Size * radius * form.Height) / model:GetExtentsSize().Y)
	local final = model:GetScale()
	local vfx = TornadoVfx.new(root, spin, false)
	local look = GroundFxConfig.Forms[name]
	local contact =
		GroundMath.contactRadius(spin.Profile, final, GroundFxConfig.Common.ProfileAt, if look then look.Scale else 1)
	model:ScaleTo(final * Config.Mini.StartScale)
	TornadoVfx.resize(vfx, model:GetScale(), quality())
	return {
		Folder = folder,
		Root = root,
		Model = model,
		Vfx = vfx,
		Contact = contact,
		Final = final,
		Spin = form.Spin,
		Angle = 0,
		Last = os.clock(),
		NextDrop = 0,
	}
end

local function fadeAway(p: BasePart, seconds: number, goal: { [string]: any })
	goal.Transparency = 1
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), goal):Play()
	Debris:AddItem(p, seconds + 0.1)
end

local function piece(parent: Instance, size: Vector3, color: Color3, material: Enum.Material, transparency: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Parent = parent
	return p
end

-- rastro: um punhado de riscos de cinza deitados e brasas subindo, no chão onde o mini está
local function drop(state: State, parent: Instance, at: CFrame, contact: number)
	local cfg = Config.Trail
	local look = GroundFxConfig.Forms[Config.Mini.Model]
	local q = quality()
	local thick = GroundFxConfig.Common.Thickness
	for _ = 1, math.max(1, math.floor(cfg.Ash * q + 0.5)) do
		local a, d = math.random() * math.pi * 2, math.random() * contact * cfg.Spread
		local len = contact * cfg.AshLength * (0.6 + math.random() * 0.6)
		local ash = piece(
			parent,
			Vector3.new(contact * look.Streak.Width * 1.2, thick, len),
			rgb(look.Streak.Color),
			Enum.Material.SmoothPlastic,
			0.25
		)
		ash.CFrame = at
			* CFrame.new(math.cos(a) * d, thick / 2 + 0.02, math.sin(a) * d)
			* CFrame.Angles(0, math.random() * math.pi * 2, 0)
		fadeAway(ash, cfg.Seconds, {})
	end
	local embers = math.floor(cfg.Embers * q + math.random())
	local size = math.max(contact * look.Rise.Size * 1.6, 0.2)
	for _ = 1, embers do
		local a, d = math.random() * math.pi * 2, math.random() * contact * cfg.Spread
		local ember = piece(
			parent,
			Vector3.one * size,
			rgb(look.Rise.Color),
			(Enum.Material :: any)[look.Rise.Material] or Enum.Material.Neon,
			0.15
		)
		local from = at * CFrame.new(math.cos(a) * d, thick + size, math.sin(a) * d)
		ember.CFrame = from * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
		fadeAway(ember, cfg.EmberSeconds, {
			CFrame = from * CFrame.new(0, contact * cfg.EmberRise, 0) * CFrame.Angles(math.random() * 6, 0, 0),
			Size = Vector3.one * size * 0.3,
		})
	end
	state.NextDrop = os.clock() + cfg.Every
end

-- chamado todo frame. at: chão no centro da zona. trailParent: onde fica o rastro (sobrevive ao fim da skill)
function InfernoMiniFx.update(state: State, at: Vector3, t: number, trailParent: Instance)
	local now = os.clock()
	local dt = math.min(now - state.Last, 0.1)
	state.Last = now
	state.Angle = (state.Angle + dt * state.Spin * math.pi * 2) % (math.pi * 4)
	local mini = Config.Mini
	if t < mini.Grow + 0.1 then
		local grow = math.clamp(t / mini.Grow, 0, 1)
		local size = state.Final * (mini.StartScale + (1 - mini.StartScale) * grow * (2 - grow))
		state.Model:ScaleTo(size)
		TornadoVfx.resize(state.Vfx, size, quality())
	end
	local base = CFrame.new(at)
	state.Root.CFrame = base -- as fitas de vento ficam presas na raiz
	TornadoVfx.update(state.Vfx, state.Model, base, state.Angle, dt, 0, 0, false)
	-- a explosão do fim (SkillLooks.burst "Inferno") estoura onde o mini está
	SkillLooks.Head, SkillLooks.HeadT = at, now
	if now >= state.NextDrop then
		drop(state, trailParent, base, state.Contact)
	end
end

function InfernoMiniFx.destroy(state: State)
	TornadoVfx.destroy(state.Vfx)
	state.Folder:Destroy()
end

return InfernoMiniFx
